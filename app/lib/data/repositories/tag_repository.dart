import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import '../local/app_database.dart';
import '../local/tag_dao.dart';
import '../models/app_notification.dart';
import '../models/item.dart' show SyncStatus;
import '../models/qr_tag.dart';
import 'auth_controller.dart';
import 'chat_repository.dart';
import 'notification_repository.dart';

/// Kullanıcıya gösterilebilir QR etiket hatası.
class TagFailure implements Exception {
  const TagFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

/// QR etiketler: kullanıcı eşyalarına yapıştırdığı QR kodlarını oluşturur.
/// Etiketi okutan kişi sahibine bildirim gönderir ve sohbet başlatır.
///
/// Firestore: `tags/{id}`; SQLite: `tags`.
///
/// Çevrimdışı öncelikli: oluşturma/düzenleme/silme önce SQLite'a
/// `sync_status = pending` olarak yazılır, ardından Firestore'a gönderilir ve
/// `synced` işaretlenir. Silme, sunucuya `deleted: true` yazıldıktan sonra
/// yerel kaydı tamamen kaldırır. İnternet yokken QR kodu yine de çalışır
/// (içerik yalnızca etiket id'sidir); kayıt bağlantı gelince gönderilir.
class TagRepository {
  TagRepository({
    required FirebaseFirestore firestore,
    required AppDatabase db,
    required AuthController auth,
    required ChatRepository chat,
    required NotificationRepository notifications,
  }) : _firestore = firestore,
       _dao = TagDao(db),
       _auth = auth,
       _chat = chat,
       _notifications = notifications;

  final FirebaseFirestore _firestore;
  final TagDao _dao;
  final AuthController _auth;
  final ChatRepository _chat;
  final NotificationRepository _notifications;

  static const _timeout = Duration(seconds: 12);
  static const int labelMin = 2;
  static const int labelMax = 40;
  static const int noteMax = 140;

  String? _uid;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _remoteSub;
  StreamSubscription<List<ConnectivityResult>>? _netSub;
  bool _flushing = false;
  bool _flushAgain = false;

  TagDao get dao => _dao;

  CollectionReference<Map<String, dynamic>> get _tags => _firestore.collection('tags');

  // ------------------------------------------------------------- Oturum

  /// Oturum açılınca kullanıcının etiketlerini Firestore'dan SQLite'a çeker
  /// (gerçek zamanlı), bekleyenleri gönderir.
  Future<void> start(String uid) async {
    await stop();
    _uid = uid;
    _remoteSub = _tags.where('ownerId', isEqualTo: uid).snapshots().listen((snap) async {
      if (_uid != uid) return;
      final tags = <QrTag>[];
      for (final doc in snap.docs) {
        try {
          tags.add(QrTag.fromFirestore({...doc.data(), 'id': doc.id}));
        } catch (e) {
          debugPrint('Etiket okunamadı (${doc.id}): $e');
        }
      }
      await _dao.upsertFromServer(tags);
      // Sunucudan yanıt geldiyse bağlantı var: bekleyenleri gönder.
      if (!snap.metadata.isFromCache) unawaited(_flush());
    }, onError: (Object e) => debugPrint('Etiket dinleyicisi: $e'));
    try {
      _netSub = Connectivity().onConnectivityChanged.listen((r) {
        if (r.any((c) => c != ConnectivityResult.none)) unawaited(_flush());
      });
    } catch (e) {
      debugPrint('Bağlantı dinlenemedi: $e');
    }
    unawaited(_flush());
  }

  Future<void> stop() async {
    _uid = null;
    await _remoteSub?.cancel();
    await _netSub?.cancel();
    _remoteSub = null;
    _netSub = null;
  }

  // ------------------------------------------------------------- Okuma

  Stream<List<QrTag>> watchMyTags() => _dao.watchByOwner(_auth.uid);

  /// Yerel etiketi izler; silinirse `null` yayınlar.
  Stream<QrTag?> watchLocal(String id) => _dao.watchById(id);

  Future<QrTag?> getLocal(String id) => _dao.getById(id);

  /// Okutulan etiketi getirir (başkasına ait olabilir). Kendi etiketiyse
  /// yerel kayıt döner. Etiket yoksa, silinmişse veya (başkasınınsa) devre
  /// dışıysa `null`. Bağlantı hatasında [TagFailure] fırlatır.
  Future<QrTag?> fetchTag(String id) async {
    final me = _auth.uid;
    final local = await _dao.getById(id);
    if (local != null && local.ownerId == me) return local.isDeleted ? null : local;

    final DocumentSnapshot<Map<String, dynamic>> snap;
    try {
      snap = await _tags.doc(id).get().timeout(_timeout);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied' || e.code == 'not-found') return null;
      throw TagFailure(_networkMessage(e.code));
    } on TimeoutException {
      throw const TagFailure('Sunucuya ulaşılamadı. İnternet bağlantınızı kontrol edip tekrar deneyin.');
    }
    final data = snap.data();
    if (!snap.exists || data == null) return null;
    final tag = QrTag.fromFirestore({...data, 'id': snap.id});
    if (tag.isDeleted) return null;
    if (tag.ownerId == me && me.isNotEmpty) {
      await _dao.upsertFromServer([tag]);
      return tag;
    }
    return tag.isActive ? tag : null;
  }

  // ------------------------------------------------------------- Yazma

  /// Yeni etiket id'si: 12 karakter, karışması kolay harfler (0/o, 1/l/i)
  /// olmadan küçük harf + rakam. Kısa olduğu için QR kodu sade kalır ve
  /// gerekirse elle yazılabilir (31^12 ≈ 7,8·10^17 olasılık).
  static String newTagId([Random? random]) {
    const alphabet = '23456789abcdefghjkmnpqrstuvwxyz';
    final r = random ?? Random.secure();
    return List.generate(12, (_) => alphabet[r.nextInt(alphabet.length)]).join();
  }

  Future<QrTag> create({required String label, String note = '', String category = 'other'}) async {
    final user = _auth.user;
    if (user == null) throw const TagFailure('Etiket oluşturmak için giriş yapmanız gerekiyor.');
    final tag = QrTag(
      id: newTagId(),
      ownerId: user.id,
      ownerName: user.name,
      label: label.trim(),
      note: note.trim(),
      category: category,
      createdAt: DateTime.now(),
      syncStatus: SyncStatus.pending,
    );
    await _dao.upsert(tag);
    unawaited(_flush());
    return tag;
  }

  Future<void> update(QrTag tag) async {
    final next = tag.copyWith(label: tag.label.trim(), note: tag.note.trim(), syncStatus: SyncStatus.pending);
    await _dao.upsert(next);
    unawaited(_flush());
  }

  /// Etiketi siler: önce yerelde `is_deleted` işaretlenir (listeden kalkar),
  /// sunucuya `deleted: true` yazılınca yerel kayıt tamamen kaldırılır.
  Future<void> delete(QrTag tag) async {
    final current = await _dao.getById(tag.id) ?? tag;
    await _dao.upsert(current.copyWith(isDeleted: true, syncStatus: SyncStatus.pending));
    unawaited(_flush());
  }

  /// Bekleyen değişiklikleri sırayla gönderir. Bağlantı yoksa ilk hatada
  /// durur; bir sonraki tetikleyicide (yazma, bağlantı, sunucu yanıtı) tekrar dener.
  Future<void> _flush() async {
    if (_flushing) {
      _flushAgain = true;
      return;
    }
    final uid = _uid;
    if (uid == null) return;
    _flushing = true;
    try {
      do {
        _flushAgain = false;
        final pending = await _dao.pending(ownerId: uid);
        for (final tag in pending) {
          if (_uid != uid) return;
          if (!await _push(tag)) return;
        }
      } while (_flushAgain && _uid == uid);
    } finally {
      _flushing = false;
    }
  }

  Future<bool> _push(QrTag tag) async {
    try {
      await _tags.doc(tag.id).set(tag.toFirestore()).timeout(_timeout);
    } catch (e) {
      debugPrint('Etiket gönderilemedi (${tag.id}): $e');
      return false;
    }
    if (tag.isDeleted) {
      await _dao.hardDelete(tag.id);
    } else if (!await _dao.markSynced(tag)) {
      // Gönderim sırasında yeniden düzenlendi; sonraki turda gönderilir.
      _flushAgain = true;
    }
    return true;
  }

  // ------------------------------------------------------- Okutma / bildirim

  /// Etiketi okutan kişi: sahibine "eşyanız bulunmuş olabilir" bildirimi gönderir ve
  /// sohbet açar. Sohbet id'sini döndürür.
  Future<String> reportFound(QrTag tag, {String message = ''}) async {
    final me = _auth.uid;
    if (me.isEmpty) throw const TagFailure('Sahibine haber vermek için giriş yapmanız gerekiyor.');
    if (tag.ownerId == me) {
      throw const TagFailure('Bu etiket size ait. Kendi etiketiniz için bildirim gönderemezsiniz.');
    }
    final text = message.trim();
    final cid = await _chat.openConversation(
      subjectId: tag.id,
      subjectType: 'tag',
      subjectTitle: tag.label,
      otherUserId: tag.ownerId,
      otherUserName: tag.ownerName,
    );
    if (text.isNotEmpty) await _chat.sendMessage(cid, text);
    try {
      await _notifications.sendToUser(
        tag.ownerId,
        scanNotification(
          tag: tag,
          finderId: me,
          conversationId: cid,
          now: DateTime.now(),
          withMessage: text.isNotEmpty,
        ),
      );
    } catch (e) {
      // Sohbet açıldı ve mesaj gitti; bildirim yazılamasa da akış sürer
      // (tekrar denemek aynı mesajı ikinci kez gönderirdi).
      debugPrint('Etiket bildirimi gönderilemedi: $e');
    }
    return cid;
  }

  /// Etiket sahibine gönderilen bildirim. Aynı kişi aynı etiketi aynı gün
  /// birden çok kez okutsa da tek bildirim oluşur (id günlük sabittir).
  static AppNotification scanNotification({
    required QrTag tag,
    required String finderId,
    required String conversationId,
    required DateTime now,
    bool withMessage = true,
  }) {
    String two(int v) => v.toString().padLeft(2, '0');
    final day = '${now.year}${two(now.month)}${two(now.day)}';
    return AppNotification(
      id: 'tag_${tag.id}_${finderId}_$day',
      kind: NotificationKind.tagScan,
      title: 'QR etiketiniz okutuldu',
      body: withMessage
          ? '"${tag.label}" eşyanız bulunmuş olabilir. Bulan kişi size mesaj gönderdi.'
          : '"${tag.label}" eşyanız bulunmuş olabilir. Bulan kişi sizinle sohbet başlattı.',
      tagId: tag.id,
      conversationId: conversationId,
      senderId: finderId,
      createdAt: now,
    );
  }

  static String _networkMessage(String code) => switch (code) {
    'unavailable' || 'deadline-exceeded' => 'Sunucuya ulaşılamadı. İnternet bağlantınızı kontrol edip tekrar deneyin.',
    _ => 'Etiket yüklenemedi ($code). Biraz sonra tekrar deneyin.',
  };
}
