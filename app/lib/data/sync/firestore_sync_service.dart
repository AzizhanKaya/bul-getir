import 'dart:async';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../local/app_database.dart';
import '../local/item_dao.dart';
import '../local/local_photo_store.dart';
import '../models/item.dart';
import '../remote/photo_service.dart';
import 'item_remote.dart';
import 'network_monitor.dart';
import 'sync_policy.dart';
import 'sync_service.dart';

/// SQLite ⇄ Cloud Firestore eşitleme motoru (çevrimdışı öncelikli).
///
/// **Gönderim (push):** Arayüz ilanı SQLite'a `pending` olarak yazar ve
/// [requestSync] çağırır. Motor bekleyen kayıtları sırayla işler:
/// 1. Sunucudaki hâli okunur ([decidePush] ile çakışma kararı verilir).
/// 2. Silinen ilan → `deleted: true` işareti yazılır, uzak fotoğraf silinir,
///    yerel kayıt ve dosya kaldırılır.
/// 3. Diğerleri → fotoğraf yüklenmemişse önce yüklenir, ilan belgesi yazılır,
///    kayıt `synced` işaretlenir ve [pushedItems] akışına eklenir.
/// Hata olursa kayıt `error` olur ve bir sonraki fırsatta (bağlantı gelince,
/// uygulama açılınca, [requestSync] ile veya artan aralıklı yeniden denemeyle)
/// tekrar gönderilir. Aynı anda yalnızca bir gönderim turu çalışır; bu sırada
/// gelen istekler birleştirilir.
///
/// **Çekim (pull):** İlk açılışta son [fullFetchLimit] ilan çekilir, sonra
/// `updatedAt > sonÇekim` sorgusu gerçek zamanlı dinlenir. Son çekim zamanı
/// SQLite `settings` tablosunda (`sync.items.lastPull`) saklanır; böylece
/// uygulama yeniden açıldığında yalnızca aradaki değişiklikler okunur.
/// `updatedAt` sunucu saatiyle yazıldığı için cihaz saati farkları sorun olmaz.
class FirestoreSyncService implements SyncService {
  FirestoreSyncService({
    required FirebaseFirestore firestore,
    required AppDatabase db,
    required ItemDao dao,
    required PhotoService photos,
    required LocalPhotoStore localPhotos,
  }) : this.withRemote(
          remote: FirestoreItemRemote(firestore),
          network: ConnectivityNetworkMonitor(),
          db: db,
          dao: dao,
          photos: photos,
          localPhotos: localPhotos,
        );

  /// Uzak kaynağı ve ağ durumunu dışarıdan alan kurucu (testler için).
  FirestoreSyncService.withRemote({
    required ItemRemote remote,
    required NetworkMonitor network,
    required AppDatabase db,
    required ItemDao dao,
    required PhotoService photos,
    required LocalPhotoStore localPhotos,
    this.timeouts = const SyncTimeouts(),
    // İlk denemeler kısa: açılışta Firestore istemcisi bağlantıyı birkaç
    // saniye içinde kurar; ilk çekme o arada başarısız olabilir.
    this.retryDelays = const [
      Duration(seconds: 2),
      Duration(seconds: 5),
      Duration(seconds: 15),
      Duration(seconds: 30),
      Duration(minutes: 1),
      Duration(minutes: 2),
      Duration(minutes: 5),
    ],
    this.fullFetchLimit = 300,
    this.fullRefreshAfter = const Duration(days: 14),
  })  : _remote = remote,
        _network = network,
        _db = db,
        _dao = dao,
        _photos = photos,
        _localPhotos = localPhotos;

  final ItemRemote _remote;
  final NetworkMonitor _network;
  final AppDatabase _db;
  final ItemDao _dao;
  final PhotoService _photos;
  final LocalPhotoStore _localPhotos;

  final SyncTimeouts timeouts;

  /// Geçici hatalardan sonra yeniden deneme aralıkları (son değer tekrarlanır).
  final List<Duration> retryDelays;

  /// Tam çekimde (ilk açılış, aşağı çek-yenile) alınan en fazla ilan sayısı.
  final int fullFetchLimit;

  /// Son çekimin üzerinden bu kadar geçtiyse artımlı yerine tam çekim yapılır.
  final Duration fullRefreshAfter;

  /// Son çekim zamanı (sunucu saati, mikrosaniye) için ayar anahtarı.
  static const String lastPullKey = 'sync.items.lastPull';

  final ValueNotifier<SyncState> _state = ValueNotifier(const SyncState());
  late final StreamController<({Item item, bool isNew})> _pushed =
      StreamController.broadcast(onListen: _flushUnclaimed);

  /// Dinleyici yokken gönderilen ilanlar. Oturum açılışında çevrimdışı
  /// oluşturulan ilanlar, eşleştirme servisi akışa abone olmadan önce
  /// gönderilebilir; bu olaylar kaybolmasın diye ilk aboneye iletilir.
  final List<({Item item, bool isNew})> _unclaimed = [];
  static const int _maxUnclaimed = 50;

  String? _uid;

  /// Her `start`/`stop` çağrısında artar; eski oturumun işleri sonuçlarını yazmaz.
  int _session = 0;
  bool _online = false;

  StreamSubscription<bool>? _networkSub;
  StreamSubscription<List<Item>>? _pullSub;
  Future<void>? _pullStart;
  int _pullStartSession = -1;
  Future<void> _applyChain = Future.value();

  Future<void>? _pushRun;
  bool _pushAgain = false;

  int _activeOps = 0;
  String? _pushError;
  String? _pullError;
  DateTime? _lastSyncedAt;
  DateTime? _lastPull;

  Timer? _retryTimer;
  int _retryAttempt = 0;

  /// Sunucuda henüz bulunmadığı görülen ilanlar. Zaman aşımına uğrayan bir
  /// yazma sonradan sunucuya ulaşsa bile ilan "yeni" sayılmaya devam eder;
  /// böylece eşleştirme bildirimi kaybolmaz.
  final Set<String> _knownNew = {};

  // ----------------------------------------------------------- SyncService

  @override
  ValueListenable<SyncState> get state => _state;

  @override
  bool get isOnline => _online;

  @override
  Stream<({Item item, bool isNew})> get pushedItems => _pushed.stream;

  @override
  Future<void> start(String uid) async {
    if (_uid == uid) return;
    if (_uid != null) await stop();
    _uid = uid;
    final session = ++_session;
    final online = await _network.isOnline();
    if (session != _session) return;
    _online = online;
    _networkSub = _network.onChanged.listen(
      _onNetworkChanged,
      onError: (Object e) => debugPrint('Bağlantı durumu izlenemiyor: $e'),
    );
    _publish();
    if (_online) _kick();
  }

  @override
  Future<void> stop() async {
    _session++;
    _uid = null;
    _pushAgain = false;
    _retryTimer?.cancel();
    _retryTimer = null;
    _retryAttempt = 0;
    final subs = [_networkSub, _pullSub];
    _networkSub = null;
    _pullSub = null;
    _pushError = null;
    _pullError = null;
    _lastSyncedAt = null;
    _lastPull = null;
    _knownNew.clear();
    _unclaimed.clear();
    _state.value = const SyncState();
    for (final s in subs) {
      await s?.cancel();
    }
  }

  @override
  Future<void> requestSync() {
    if (_uid == null) return Future.value();
    final running = _pushRun;
    if (running != null) {
      // Tur sürüyor: bittiğinde bir tur daha çalışır (istekler birleştirilir).
      _pushAgain = true;
      return running;
    }
    final run = _pushLoop().whenComplete(() => _pushRun = null);
    _pushRun = run;
    return run;
  }

  @override
  Future<void> refresh() async {
    if (_uid == null) return;
    if (!_online) {
      // Bağlantı olayı kaçırılmış olabilir; bir kez daha kontrol et.
      _online = await _network.isOnline();
      _publish();
      if (!_online) return;
    }
    final session = _session;
    await requestSync();
    if (session != _session) return;
    await _fullFetch(session);
    unawaited(_ensurePull());
  }

  @override
  Future<Item?> fetchItem(String id) async {
    if (!_online) return null;
    try {
      final item = await _remote.get(id).timeout(timeouts.read);
      return (item == null || item.isDeleted) ? null : item;
    } catch (e) {
      debugPrint('İlan sunucudan getirilemedi ($id): $e');
      return null;
    }
  }

  /// Bekleyen tüm işler (gönderim, çekim başlatma, gelen değişiklikleri
  /// yazma) bitene kadar bekler. Testler içindir.
  @visibleForTesting
  Future<void> whenIdle() async {
    for (var i = 0; i < 100; i++) {
      final push = _pushRun;
      final pull = _pullStart;
      final apply = _applyChain;
      await Future.wait([?push, ?pull, apply]);
      await Future<void>.delayed(Duration.zero);
      if (_pushRun == null && _pullStart == null && identical(apply, _applyChain)) return;
    }
  }

  // ------------------------------------------------------------ Bağlantı

  void _onNetworkChanged(bool online) {
    if (_uid == null) return;
    final wasOnline = _online;
    _online = online;
    _publish();
    if (online && !wasOnline) {
      _retryAttempt = 0;
      _kick();
    }
  }

  /// Bekleyenleri gönderir ve sunucu dinleyicisini (yoksa) başlatır.
  void _kick() {
    unawaited(requestSync());
    unawaited(_ensurePull());
  }

  void _scheduleRetry() {
    if (_uid == null || (_retryTimer?.isActive ?? false) || retryDelays.isEmpty) return;
    final delay = retryDelays[math.min(_retryAttempt, retryDelays.length - 1)];
    _retryAttempt++;
    final session = _session;
    _retryTimer = Timer(delay, () {
      _retryTimer = null;
      if (session == _session && _online) _kick();
    });
  }

  // --------------------------------------------------------------- Durum

  void _beginOp() {
    _activeOps++;
    _publish();
  }

  void _endOp() {
    _activeOps = math.max(0, _activeOps - 1);
    _publish();
  }

  void _publish() {
    if (_uid == null) return;
    final SyncPhase phase;
    String? message;
    if (!_online) {
      phase = SyncPhase.offline;
      message = 'İnternet bağlantısı yok. Değişiklikler bağlantı gelince gönderilecek.';
    } else if (_activeOps > 0) {
      phase = SyncPhase.syncing;
    } else if (_pushError != null || _pullError != null) {
      phase = SyncPhase.error;
      message = _pushError ?? _pullError;
    } else {
      phase = SyncPhase.idle;
    }
    final next = SyncState(phase: phase, lastSyncedAt: _lastSyncedAt, message: message);
    final cur = _state.value;
    if (cur.phase != next.phase || cur.lastSyncedAt != next.lastSyncedAt || cur.message != next.message) {
      _state.value = next;
    }
  }

  void _markSuccess() {
    _lastSyncedAt = DateTime.now();
    _retryAttempt = 0;
  }

  // ------------------------------------------------------------ Gönderim

  /// Gönderim turlarını sırayla çalıştırır. Oturum değişse bile yeni oturumun
  /// isteği (`_pushAgain`) bu döngüde karşılanır; her tur güncel oturumla çalışır.
  Future<void> _pushLoop() async {
    try {
      do {
        _pushAgain = false;
        await _pushOnce(_session);
      } while (_pushAgain && _uid != null && _online);
    } catch (e, st) {
      debugPrint('Eşitleme turu beklenmedik şekilde durdu: $e\n$st');
    }
  }

  Future<void> _pushOnce(int session) async {
    if (!_online) {
      _publish();
      return;
    }
    final uid = _uid;
    final pending = await _dao.pending();
    if (session != _session || uid == null) return;
    final mine = pending.where((i) => i.ownerId.isEmpty || i.ownerId == uid).toList();
    if (mine.isEmpty) {
      _pushError = null;
      _publish();
      return;
    }

    _beginOp();
    var failed = 0;
    Item? firstFailed;
    Object? firstError;
    var transient = false;
    var interrupted = false;
    try {
      for (final item in mine) {
        if (session != _session || !_online) {
          interrupted = true;
          break;
        }
        try {
          await _pushItem(item.ownerId.isEmpty ? item.copyWith(ownerId: uid) : item, session);
        } catch (e, st) {
          failed++;
          firstFailed ??= item;
          firstError ??= e;
          debugPrint('İlan gönderilemedi (${item.id}): $e\n$st');
          if (session == _session) await _dao.setSyncStatus(item.id, SyncStatus.error);
          if (isTransientError(e)) {
            // Ağ sorunu: kalanlar da başarısız olur, turu kes.
            transient = true;
            break;
          }
        }
      }
    } finally {
      _endOp();
    }
    if (session != _session) return;
    if (failed > 0) {
      _pushError = pushFailureMessage(failed: failed, firstTitle: firstFailed!.title, firstError: firstError!);
      if (transient) _scheduleRetry();
    } else if (!interrupted) {
      _pushError = null;
      _markSuccess();
    }
    _publish();
  }

  Future<void> _pushItem(Item item, int session) async {
    final remote = await _remote.get(item.id).timeout(timeouts.read);
    if (remote == null && !item.isDeleted) _knownNew.add(item.id);
    if (session != _session) return;

    switch (decidePush(item, remote)) {
      case PushAction.deleteLocalOnly:
        _knownNew.remove(item.id);
        await _deleteRemotePhotos({item.photoUrl});
        await _removeLocal(item);
      case PushAction.deleteRemote:
        _knownNew.remove(item.id);
        await _remote.markDeleted(item.id).timeout(timeouts.write);
        await _deleteRemotePhotos({item.photoUrl, remote?.photoUrl});
        await _removeLocal(item);
      case PushAction.discardLocal:
        _knownNew.remove(item.id);
        debugPrint('İlan başka bir cihazdan silinmiş, yerel değişiklik atıldı (${item.id})');
        await _removeLocal(item);
      case PushAction.upsert:
        await _upsert(item, remote, session);
    }
  }

  Future<void> _upsert(Item item, Item? remote, int session) async {
    var photoUrl = item.photoUrl;
    if (needsPhotoUpload(item, localFileExists: _localPhotos.exists(item.localPhotoPath))) {
      final bytes = await _localPhotos.resolve(item.localPhotoPath!).readAsBytes();
      try {
        photoUrl = await _photos.upload(bytes: bytes, itemId: item.id).timeout(timeouts.upload);
        // İlan yazılamazsa bir sonraki denemede fotoğraf yeniden yüklenmesin.
        await _rememberPhotoUrl(item, photoUrl);
      } on FormatException catch (e) {
        debugPrint('Fotoğraf işlenemedi, ilan fotoğrafsız gönderiliyor (${item.id}): $e');
        photoUrl = null;
      }
    }
    if (session != _session) return;

    final outgoing = photoUrl == null ? item.copyWith(clearPhoto: true) : item.copyWith(photoUrl: photoUrl);
    await _remote.put(outgoing).timeout(timeouts.write);

    final stale = orphanedRemotePhoto(oldRef: remote?.photoUrl, newRef: photoUrl);
    if (stale != null) unawaited(_deleteRemotePhotos({stale}));

    final marked = await _markSynced(item, photoUrl);
    // Gönderim sırasında ilan yeniden düzenlendiyse kayıt `pending` kalır ve
    // tur tekrarlanır.
    if (!marked) _pushAgain = true;
    final isNew = _knownNew.remove(item.id);
    _emitPushed((
      item: outgoing.copyWith(localPhotoPath: item.localPhotoPath, syncStatus: SyncStatus.synced),
      isNew: isNew,
    ));
  }

  void _emitPushed(({Item item, bool isNew}) event) {
    if (_pushed.hasListener) {
      _pushed.add(event);
      return;
    }
    _unclaimed.add(event);
    if (_unclaimed.length > _maxUnclaimed) _unclaimed.removeAt(0);
  }

  void _flushUnclaimed() {
    final events = List.of(_unclaimed);
    _unclaimed.clear();
    events.forEach(_pushed.add);
  }

  /// Kaydı yalnızca gönderilen sürüm hâlâ güncelse `synced` yapar.
  Future<bool> _markSynced(Item pushed, String? photoUrl) async {
    final count = await _db.db.update(
      Tables.items,
      {'sync_status': SyncStatus.synced.value, 'photo_url': photoUrl},
      where: 'id = ? AND updated_at = ?',
      whereArgs: [pushed.id, pushed.updatedAt.millisecondsSinceEpoch],
    );
    if (count > 0) {
      _db.notify({Tables.items});
      return true;
    }
    // Yeni sürüm aynı fotoğrafı kullanıyorsa yüklenen adres korunur.
    await _rememberPhotoUrl(pushed, photoUrl);
    return false;
  }

  Future<void> _rememberPhotoUrl(Item item, String? photoUrl) async {
    if (photoUrl == null || item.localPhotoPath == null) return;
    final count = await _db.db.update(
      Tables.items,
      {'photo_url': photoUrl},
      where: "id = ? AND local_photo_path = ? AND (photo_url IS NULL OR photo_url = '')",
      whereArgs: [item.id, item.localPhotoPath],
    );
    if (count > 0) _db.notify({Tables.items});
  }

  Future<void> _removeLocal(Item item) async {
    await _dao.hardDelete(item.id);
    try {
      await _localPhotos.delete(item.localPhotoPath);
      final ref = item.photoUrl;
      if (ref != null && ref.isNotEmpty) {
        final cached = _localPhotos.cacheFileFor(ref);
        if (await cached.exists()) await cached.delete();
      }
    } catch (e) {
      debugPrint('Yerel fotoğraf silinemedi (${item.id}): $e');
    }
  }

  /// Sunucu sürümüyle geçersiz kalan yerel fotoğraf dosyaları.
  Future<void> _deleteLocalPhotos(List<String> paths) async {
    for (final path in paths) {
      try {
        await _localPhotos.delete(path);
      } catch (e) {
        debugPrint('Eski yerel fotoğraf silinemedi ($path): $e');
      }
    }
  }

  Future<void> _deleteRemotePhotos(Set<String?> refs) async {
    for (final ref in refs) {
      if (ref == null || ref.isEmpty) continue;
      try {
        await _photos.delete(ref).timeout(timeouts.photoDelete);
      } catch (e) {
        debugPrint('Uzak fotoğraf silinemedi ($ref): $e');
      }
    }
  }

  // --------------------------------------------------------------- Çekim

  /// Gerçek zamanlı dinleyiciyi (yoksa) başlatır.
  Future<void> _ensurePull() {
    if (_uid == null || !_online || _pullSub != null) return Future.value();
    final starting = _pullStart;
    if (starting != null) {
      // Önceki oturumdan kalan başlatma bitince bu oturum için yeniden dene.
      return _pullStartSession == _session ? starting : starting.then((_) => _ensurePull());
    }
    _pullStartSession = _session;
    final run = _startPull(_session);
    _pullStart = run;
    unawaited(run.whenComplete(() {
      if (identical(_pullStart, run)) _pullStart = null;
    }));
    return run;
  }

  Future<void> _startPull(int session) async {
    try {
      var since = await _loadLastPull();
      if (since == null || DateTime.now().difference(since) > fullRefreshAfter) {
        if (!await _fullFetch(session)) return;
        since = await _loadLastPull();
      }
      if (session != _session || _pullSub != null) return;
      final from = since ?? DateTime.fromMillisecondsSinceEpoch(0);
      _pullSub = _remote.watchChanges(from).listen(
        (items) => _enqueueApply(items, session),
        onError: (Object e) => _onPullError(e, session),
        cancelOnError: true,
      );
    } catch (e, st) {
      debugPrint('Sunucu dinleyicisi başlatılamadı: $e\n$st');
      if (session == _session) {
        _pullError = syncErrorMessage(e);
        _publish();
        _scheduleRetry();
      }
    }
  }

  void _onPullError(Object e, int session) {
    debugPrint('Sunucu dinleyicisi hata verdi: $e');
    if (session != _session) return;
    _pullSub = null;
    _pullError = syncErrorMessage(e);
    _publish();
    _scheduleRetry();
  }

  void _enqueueApply(List<Item> items, int session) {
    _applyChain = _applyChain.then((_) => _applyRemote(items, session)).catchError((Object e, StackTrace st) {
      debugPrint('Sunucu değişiklikleri yazılamadı: $e\n$st');
    });
  }

  Future<void> _applyRemote(List<Item> items, int session) async {
    if (session != _session) return;
    if (items.isNotEmpty) {
      final applied = await _dao.upsertFromServer(items);
      await _deleteLocalPhotos(applied.stalePhotoPaths);
      final latest = latestUpdate(items);
      if (latest != null) await _saveLastPull(latest);
    }
    if (session != _session) return;
    _pullError = null;
    _markSuccess();
    _publish();
  }

  /// Son [fullFetchLimit] ilanı çeker. Başarılıysa `true`.
  Future<bool> _fullFetch(int session) async {
    _beginOp();
    try {
      final items = await _remote.fetchRecent(limit: fullFetchLimit).timeout(timeouts.fetch);
      if (session != _session) return false;
      final applied = await _dao.upsertFromServer(items);
      await _deleteLocalPhotos(applied.stalePhotoPaths);
      final latest = latestUpdate(items);
      if (latest != null) await _saveLastPull(latest);
      _pullError = null;
      _markSuccess();
      return true;
    } catch (e) {
      debugPrint('İlanlar sunucudan çekilemedi: $e');
      if (session == _session) {
        _pullError = syncErrorMessage(e);
        _scheduleRetry();
      }
      return false;
    } finally {
      _endOp();
    }
  }

  Future<DateTime?> _loadLastPull() async {
    if (_lastPull != null) return _lastPull;
    final micros = int.tryParse(await _db.getSetting(lastPullKey) ?? '');
    return _lastPull = micros == null ? null : DateTime.fromMicrosecondsSinceEpoch(micros);
  }

  Future<void> _saveLastPull(DateTime value) async {
    final current = await _loadLastPull();
    if (current != null && !value.isAfter(current)) return;
    _lastPull = value;
    await _db.setSetting(lastPullKey, '${value.microsecondsSinceEpoch}');
  }
}
