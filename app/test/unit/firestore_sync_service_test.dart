import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:bul_getir/data/local/app_database.dart';
import 'package:bul_getir/data/local/item_dao.dart';
import 'package:bul_getir/data/local/local_photo_store.dart';
import 'package:bul_getir/data/models/item.dart';
import 'package:bul_getir/data/remote/photo_service.dart';
import 'package:bul_getir/data/sync/firestore_sync_service.dart';
import 'package:bul_getir/data/sync/item_remote.dart';
import 'package:bul_getir/data/sync/network_monitor.dart';
import 'package:bul_getir/data/sync/sync_policy.dart';
import 'package:bul_getir/data/sync/sync_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Bellekte çalışan sahte Firestore `items` koleksiyonu.
class FakeRemote implements ItemRemote {
  final Map<String, Item> docs = {};
  final StreamController<List<Item>> _changes = StreamController.broadcast();

  /// Sunucu saati: her yazmada ilerler (`FieldValue.serverTimestamp()` gibi).
  DateTime clock = DateTime(2026, 12, 14, 12);
  int puts = 0;
  int _concurrent = 0;
  int maxConcurrent = 0;
  Completer<void>? putGate;
  Object? failNextPut;
  DateTime? watchedSince;

  DateTime _tick() => clock = clock.add(const Duration(seconds: 1));

  @override
  Future<Item?> get(String id) async => docs[id];

  @override
  Future<void> put(Item item) async {
    _concurrent++;
    maxConcurrent = max(maxConcurrent, _concurrent);
    try {
      final gate = putGate;
      if (gate != null) await gate.future;
      final fail = failNextPut;
      if (fail != null) {
        failNextPut = null;
        throw fail;
      }
      docs[item.id] = item.copyWith(updatedAt: _tick(), syncStatus: SyncStatus.synced);
      puts++;
    } finally {
      _concurrent--;
    }
  }

  @override
  Future<void> markDeleted(String id) async {
    docs[id] = docs[id]!.copyWith(isDeleted: true, updatedAt: _tick());
  }

  @override
  Future<List<Item>> fetchRecent({required int limit}) async {
    final list = docs.values.toList()..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list.take(limit).toList();
  }

  @override
  Stream<List<Item>> watchChanges(DateTime since) {
    watchedSince = since;
    return _changes.stream;
  }

  bool get hasListener => _changes.hasListener;

  /// Başka bir cihazdan gelen değişiklik.
  void emit(List<Item> items) {
    for (final i in items) {
      docs[i.id] = i;
    }
    _changes.add(items);
  }

  void emitError(Object e) => _changes.addError(e);
}

class FakePhotos implements PhotoService {
  final List<String> uploads = [];
  final List<String> deleted = [];

  @override
  Future<String> upload({required Uint8List bytes, required String itemId}) async {
    uploads.add(itemId);
    return 'https://storage.test/items/$itemId.jpg?token=${uploads.length}';
  }

  @override
  Future<Uint8List?> loadInline(String ref) async => null;

  @override
  Future<void> delete(String? ref) async {
    if (ref != null) deleted.add(ref);
  }
}

class FakeNetwork implements NetworkMonitor {
  FakeNetwork({this.online = true});
  bool online;
  final StreamController<bool> _changes = StreamController.broadcast();

  @override
  Future<bool> isOnline() async => online;

  @override
  Stream<bool> get onChanged => _changes.stream;

  void set(bool value) {
    online = value;
    _changes.add(value);
  }
}

final _base = DateTime(2026, 12, 10, 9);

Item _item(String id,
        {String title = 'Kulaklık',
        String owner = 'u1',
        SyncStatus sync = SyncStatus.pending,
        bool deleted = false,
        String? photoUrl,
        String? localPhoto,
        DateTime? updatedAt}) =>
    Item(
      id: id,
      type: ItemType.lost,
      title: title,
      category: 'electronics',
      eventDate: _base,
      ownerId: owner,
      ownerName: 'Ayşe',
      createdAt: _base,
      updatedAt: updatedAt ?? _base,
      syncStatus: sync,
      isDeleted: deleted,
      photoUrl: photoUrl,
      localPhotoPath: localPhoto,
    );

void main() {
  late AppDatabase db;
  late ItemDao dao;
  late Directory tmp;
  late LocalPhotoStore localPhotos;
  late FakeRemote remote;
  late FakePhotos photos;
  late FakeNetwork network;
  late FirestoreSyncService sync;
  late List<({Item item, bool isNew})> pushed;
  late StreamSubscription<({Item item, bool isNew})> pushedSub;

  setUpAll(sqfliteFfiInit);

  FirestoreSyncService build({SyncTimeouts timeouts = const SyncTimeouts(), List<Duration>? retry}) =>
      FirestoreSyncService.withRemote(
        remote: remote,
        network: network,
        db: db,
        dao: dao,
        photos: photos,
        localPhotos: localPhotos,
        timeouts: timeouts,
        retryDelays: retry ?? const [Duration(hours: 1)],
      );

  setUp(() async {
    db = await AppDatabase.open(path: inMemoryDatabasePath, factory: databaseFactoryFfi);
    dao = ItemDao(db);
    tmp = await Directory.systemTemp.createTemp('bulgetir_sync_');
    localPhotos = await LocalPhotoStore.create(rootOverride: tmp.path);
    remote = FakeRemote();
    photos = FakePhotos();
    network = FakeNetwork();
    sync = build();
    pushed = [];
    pushedSub = sync.pushedItems.listen(pushed.add);
  });

  tearDown(() async {
    await pushedSub.cancel();
    await sync.stop();
    await db.close();
    await tmp.delete(recursive: true);
  });

  Future<String> writeLocalPhoto(String name) async {
    final rel = p.join('photos', name);
    await File(p.join(tmp.path, rel)).writeAsBytes([0xFF, 0xD8, 0xFF, 1, 2, 3]);
    return rel;
  }

  test('yeni ilan gönderilir, synced olur ve isNew=true yayınlanır', () async {
    await dao.upsert(_item('a'));
    await sync.start('u1');
    await sync.whenIdle();

    expect(remote.docs['a']?.title, 'Kulaklık');
    expect((await dao.getById('a'))!.syncStatus, SyncStatus.synced);
    expect(pushed.single.isNew, isTrue);
    expect(pushed.single.item.id, 'a');
    expect(sync.state.value.phase, SyncPhase.idle);
    expect(sync.state.value.lastSyncedAt, isNotNull);

    // Düzenleme: aynı ilan ikinci kez gönderilince isNew=false.
    final local = (await dao.getById('a'))!;
    await dao.upsert(local.copyWith(
        title: 'Siyah kulaklık', syncStatus: SyncStatus.pending, updatedAt: local.updatedAt.add(const Duration(minutes: 1))));
    await sync.requestSync();
    await sync.whenIdle();
    expect(remote.docs['a']?.title, 'Siyah kulaklık');
    expect(pushed.last.isNew, isFalse);
    expect(pushed.length, 2);
  });

  test('dinleyici yokken gönderilen ilan ilk aboneye iletilir (eşleştirme kaçırmasın)', () async {
    await pushedSub.cancel();
    await dao.upsert(_item('a'));
    await sync.start('u1');
    await sync.whenIdle();
    expect(remote.puts, 1);

    final late = <({Item item, bool isNew})>[];
    pushedSub = sync.pushedItems.listen(late.add);
    await pumpEventQueue();
    expect(late.single.item.id, 'a');
    expect(late.single.isNew, isTrue);
  });

  test('fotoğraf önce yüklenir, adres hem sunucuya hem SQLite\'a yazılır', () async {
    final rel = await writeLocalPhoto('a_1.jpg');
    await dao.upsert(_item('a', localPhoto: rel));
    await sync.start('u1');
    await sync.whenIdle();

    expect(photos.uploads, ['a']);
    expect(remote.docs['a']?.photoUrl, startsWith('https://storage.test/items/a.jpg'));
    final local = (await dao.getById('a'))!;
    expect(local.photoUrl, remote.docs['a']?.photoUrl);
    expect(local.localPhotoPath, rel, reason: 'yerel dosya yolu korunur');
    expect(local.syncStatus, SyncStatus.synced);
  });

  test('ilan yazılamazsa yüklenen fotoğraf adresi saklanır, tekrar yüklenmez', () async {
    final rel = await writeLocalPhoto('a_1.jpg');
    await dao.upsert(_item('a', localPhoto: rel));
    remote.failNextPut = FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied');
    await sync.start('u1');
    await sync.whenIdle();

    var local = (await dao.getById('a'))!;
    expect(local.syncStatus, SyncStatus.error);
    expect(local.photoUrl, isNotNull);
    expect(sync.state.value.phase, SyncPhase.error);
    expect(sync.state.value.message, contains('reddetti'));

    await sync.requestSync();
    await sync.whenIdle();
    local = (await dao.getById('a'))!;
    expect(local.syncStatus, SyncStatus.synced);
    expect(photos.uploads, ['a'], reason: 'fotoğraf yalnızca bir kez yüklenir');
    expect(sync.state.value.phase, SyncPhase.idle);
    expect(pushed.single.isNew, isTrue);
  });

  test('silinen ilan: işaret yazılır, uzak ve yerel fotoğraf silinir, kayıt kalkar', () async {
    const url = 'https://storage.test/items/a.jpg?token=9';
    final rel = await writeLocalPhoto('a_1.jpg');
    remote.docs['a'] = _item('a', photoUrl: url, sync: SyncStatus.synced);
    await dao.upsert(_item('a', photoUrl: url, localPhoto: rel, deleted: true));

    await sync.start('u1');
    await sync.whenIdle();

    expect(remote.docs['a']!.isDeleted, isTrue);
    expect(photos.deleted, [url]);
    expect(await dao.getById('a'), isNull);
    expect(File(p.join(tmp.path, rel)).existsSync(), isFalse);
    expect(pushed, isEmpty);
  });

  test('sunucuya hiç gitmemiş ilan silinirse yalnızca yerelden kalkar', () async {
    await dao.upsert(_item('a', deleted: true));
    await sync.start('u1');
    await sync.whenIdle();
    expect(remote.docs, isEmpty);
    expect(remote.puts, 0);
    expect(await dao.getById('a'), isNull);
  });

  test('başka cihazdan silinen ilanın yerel değişikliği atılır', () async {
    remote.docs['a'] = _item('a', deleted: true, sync: SyncStatus.synced);
    await dao.upsert(_item('a', title: 'Yerel düzenleme'));
    await sync.start('u1');
    await sync.whenIdle();
    expect(remote.puts, 0);
    expect(remote.docs['a']!.isDeleted, isTrue);
    expect(await dao.getById('a'), isNull);
  });

  test('çevrimdışıyken gönderilmez; bağlantı gelince kendiliğinden gönderilir', () async {
    network.online = false;
    await dao.upsert(_item('a'));
    await sync.start('u1');
    await sync.whenIdle();
    expect(sync.state.value.phase, SyncPhase.offline);
    expect(sync.isOnline, isFalse);
    expect(remote.puts, 0);

    await sync.requestSync();
    expect(remote.puts, 0);

    network.set(true);
    await pumpEventQueue();
    await sync.whenIdle();
    expect(remote.puts, 1);
    expect((await dao.getById('a'))!.syncStatus, SyncStatus.synced);
    expect(sync.state.value.phase, SyncPhase.idle);
  });

  test('bağlantı koparsa durum offline olur', () async {
    await sync.start('u1');
    await sync.whenIdle();
    network.set(false);
    await pumpEventQueue();
    expect(sync.state.value.phase, SyncPhase.offline);
    expect(sync.state.value.isOffline, isTrue);
  });

  test('eşzamanlı istekler birleştirilir; aynı anda tek gönderim çalışır', () async {
    for (final id in ['a', 'b', 'c']) {
      await dao.upsert(_item(id));
    }
    remote.putGate = Completer();
    await sync.start('u1');
    await pumpEventQueue();
    final requests = [for (var i = 0; i < 5; i++) sync.requestSync()];
    expect(sync.state.value.phase, SyncPhase.syncing);
    remote.putGate!.complete();
    await Future.wait(requests);
    await sync.whenIdle();

    expect(remote.maxConcurrent, 1);
    expect(remote.puts, 3);
    expect(await dao.pending(), isEmpty);
  });

  test('gönderim sırasında düzenlenen ilan pending kalır ve yeniden gönderilir', () async {
    await dao.upsert(_item('a', title: 'v1'));
    remote.putGate = Completer();
    await sync.start('u1');
    await pumpEventQueue();

    await dao.upsert(_item('a', title: 'v2', updatedAt: _base.add(const Duration(minutes: 5))));
    remote.putGate!.complete();
    await sync.whenIdle();

    expect(remote.puts, 2);
    expect(remote.docs['a']!.title, 'v2');
    final local = (await dao.getById('a'))!;
    expect(local.title, 'v2');
    expect(local.syncStatus, SyncStatus.synced);
  });

  test('zaman aşımı: kayıt error olur, sonra yeniden denenir; ilan yine "yeni" sayılır', () async {
    sync = build(timeouts: const SyncTimeouts(write: Duration(milliseconds: 50)),
        retry: const [Duration(milliseconds: 100)]);
    pushedSub = sync.pushedItems.listen(pushed.add);
    await dao.upsert(_item('a'));
    remote.putGate = Completer();
    await sync.start('u1');
    await sync.whenIdle();

    expect((await dao.getById('a'))!.syncStatus, SyncStatus.error);
    expect(sync.state.value.phase, SyncPhase.error);
    expect(sync.state.value.message, contains('zamanında yanıt vermedi'));

    // Askıdaki yazma sonradan sunucuya ulaşır (Firestore SDK'sı gibi).
    remote.putGate!.complete();
    remote.putGate = null;
    await Future<void>.delayed(const Duration(milliseconds: 250));
    await sync.whenIdle();

    expect((await dao.getById('a'))!.syncStatus, SyncStatus.synced);
    expect(sync.state.value.phase, SyncPhase.idle);
    expect(pushed.single.isNew, isTrue);
  });

  test('ilk açılışta tam çekim yapılır, sonra son çekimden itibaren dinlenir', () async {
    remote.docs['x'] = _item('x', owner: 'u2', sync: SyncStatus.synced, updatedAt: DateTime(2026, 12, 12));
    remote.docs['y'] = _item('y', owner: 'u2', sync: SyncStatus.synced, updatedAt: DateTime(2026, 12, 13));
    await sync.start('u1');
    await sync.whenIdle();

    expect((await dao.getById('x'))?.syncStatus, SyncStatus.synced);
    expect(await dao.getById('y'), isNotNull);
    expect(remote.watchedSince, DateTime(2026, 12, 13));
    expect(await db.getSetting(FirestoreSyncService.lastPullKey), '${DateTime(2026, 12, 13).microsecondsSinceEpoch}');
  });

  test('sonraki açılışta tam çekim yerine artımlı dinleme kullanılır', () async {
    final last = DateTime.now().subtract(const Duration(hours: 2));
    await db.setSetting(FirestoreSyncService.lastPullKey, '${last.microsecondsSinceEpoch}');
    remote.docs['old'] = _item('old', owner: 'u2', sync: SyncStatus.synced, updatedAt: DateTime(2026, 1, 1));
    await sync.start('u1');
    await sync.whenIdle();
    expect(remote.watchedSince, last);
    expect(await dao.getById('old'), isNull, reason: 'tam çekim yapılmadı');
  });

  test('sunucu değişiklikleri SQLite\'a yazılır; silme işareti kaydı kaldırır', () async {
    await sync.start('u1');
    await sync.whenIdle();
    expect(remote.hasListener, isTrue);

    final t1 = DateTime(2026, 12, 14, 13);
    remote.emit([_item('b', owner: 'u2', title: 'Şemsiye', sync: SyncStatus.synced, updatedAt: t1)]);
    await sync.whenIdle();
    expect((await dao.getById('b'))?.title, 'Şemsiye');
    expect(await db.getSetting(FirestoreSyncService.lastPullKey), '${t1.microsecondsSinceEpoch}');

    final t2 = t1.add(const Duration(minutes: 1));
    remote.emit([_item('b', owner: 'u2', deleted: true, sync: SyncStatus.synced, updatedAt: t2)]);
    await sync.whenIdle();
    expect(await dao.getById('b'), isNull);
    expect(await db.getSetting(FirestoreSyncService.lastPullKey), '${t2.microsecondsSinceEpoch}');
  });

  test('fotoğraf başka cihazdan değişince eski yerel dosya silinir', () async {
    final rel = await writeLocalPhoto('a_1.jpg');
    await dao.upsert(_item('a', localPhoto: rel));
    await sync.start('u1');
    await sync.whenIdle();
    expect((await dao.getById('a'))!.localPhotoPath, rel);
    expect(localPhotos.exists(rel), isTrue);

    remote.emit([
      _item('a', sync: SyncStatus.synced, photoUrl: 'https://storage.test/items/a.jpg?token=9',
          updatedAt: DateTime(2026, 12, 14, 13)),
    ]);
    await sync.whenIdle();
    final local = (await dao.getById('a'))!;
    expect(local.photoUrl, 'https://storage.test/items/a.jpg?token=9');
    expect(local.localPhotoPath, isNull);
    expect(localPhotos.exists(rel), isFalse);
  });

  test('sunucudan gelen değişiklik yereldeki bekleyen düzenlemenin üzerine yazmaz', () async {
    network.online = false;
    await dao.upsert(_item('a', title: 'Yerel'));
    await sync.start('u1');
    // Çevrimdışı başladığı için dinleyici yok; bağlantı gelince başlar.
    remote.putGate = Completer();
    network.set(true);
    await pumpEventQueue();
    remote.emit([_item('a', title: 'Sunucu', sync: SyncStatus.synced, updatedAt: DateTime(2026, 12, 14))]);
    await pumpEventQueue();
    expect((await dao.getById('a'))!.title, 'Yerel');
    remote.putGate!.complete();
    await sync.whenIdle();
    expect(remote.docs['a']!.title, 'Yerel');
  });

  test('dinleyici hata verirse durum error olur ve yeniden başlatılır', () async {
    sync = build(retry: const [Duration(milliseconds: 50)]);
    await sync.start('u1');
    await sync.whenIdle();
    remote.emitError(FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'));
    await pumpEventQueue();
    expect(sync.state.value.phase, SyncPhase.error);
    expect(sync.state.value.message, contains('ulaşılamıyor'));

    await Future<void>.delayed(const Duration(milliseconds: 150));
    await sync.whenIdle();
    expect(remote.hasListener, isTrue);
    expect(sync.state.value.phase, SyncPhase.idle);
  });

  test('refresh bekleyenleri gönderir ve son ilanları yeniden çeker', () async {
    await sync.start('u1');
    await sync.whenIdle();
    await dao.upsert(_item('a'));
    remote.docs['z'] = _item('z', owner: 'u2', sync: SyncStatus.synced, updatedAt: DateTime(2026, 12, 1));
    await sync.refresh();
    await sync.whenIdle();
    expect(remote.docs['a'], isNotNull);
    expect(await dao.getById('z'), isNotNull);
  });

  test('fetchItem sunucudan getirir; silinmiş ilan için null', () async {
    await sync.start('u1');
    await sync.whenIdle();
    remote.docs['a'] = _item('a', sync: SyncStatus.synced);
    remote.docs['d'] = _item('d', deleted: true, sync: SyncStatus.synced);
    expect((await sync.fetchItem('a'))?.id, 'a');
    expect(await sync.fetchItem('d'), isNull);
    expect(await sync.fetchItem('yok'), isNull);
  });

  test('stop dinleyicileri kapatır; sonra gelen değişiklikler yazılmaz', () async {
    await sync.start('u1');
    await sync.whenIdle();
    await sync.stop();
    expect(remote.hasListener, isFalse);
    expect(sync.state.value.phase, SyncPhase.idle);
    await dao.upsert(_item('a'));
    await sync.requestSync();
    expect(remote.puts, 0);
  });

  test('başka kullanıcıya ait bekleyen kayıt gönderilmez', () async {
    await dao.upsert(_item('a', owner: 'baska'));
    await sync.start('u1');
    await sync.whenIdle();
    expect(remote.puts, 0);
  });
}
