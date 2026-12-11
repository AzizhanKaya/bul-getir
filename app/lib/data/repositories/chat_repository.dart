import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../local/app_database.dart';
import '../local/chat_dao.dart';
import '../models/app_notification.dart';
import '../models/chat_message.dart';
import '../models/conversation.dart';
import '../models/item.dart' show SyncStatus;
import 'auth_controller.dart';
import 'notification_repository.dart';

/// Kullanıcıya gösterilebilir sohbet hatası.
class ChatFailure implements Exception {
  const ChatFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Uygulama içi mesajlaşma (Firestore gerçek zamanlı + SQLite önbellek).
///
/// Firestore: `conversations/{id}` (katılımcılar, son mesaj, okunmamış sayıları)
/// ve `conversations/{id}/messages/{msgId}`.
/// SQLite: `conversations` ve `messages` (son mesajlar, çevrimdışı görüntüleme).
///
/// Gönderim: mesaj önce SQLite'a `pending` olarak yazılır (ekranda hemen
/// görünür), ardından tek bir toplu yazma ile mesaj belgesi eklenir ve sohbet
/// belgesi güncellenir. Yazma başarısız olursa mesaj `error` olur ve
/// "Tekrar dene" ile ya da bir sonraki oturum açılışında yeniden gönderilir.
class ChatRepository {
  ChatRepository({
    required FirebaseFirestore firestore,
    required AppDatabase db,
    required AuthController auth,
    required NotificationRepository notifications,
  })  : _firestore = firestore,
        _db = db,
        _auth = auth,
        _notifications = notifications;

  final FirebaseFirestore _firestore;
  final AppDatabase _db;
  final AuthController _auth;
  final NotificationRepository _notifications;

  late final ChatDao _dao = ChatDao(_db);
  static const _uuid = Uuid();

  /// Bir mesajın en fazla uzunluğu.
  static const int maxLength = 2000;

  /// Sohbet ekranında sunucudan dinlenen en yeni mesaj sayısı.
  static const int _remoteWindow = 200;
  static const Duration _remoteTimeout = Duration(seconds: 15);

  /// Şu an ekranda açık olan sohbet (bu sohbet için bildirim gösterilmez).
  String? activeConversationId;

  /// Oturum açan kullanıcının id'si (ekranlar "benim mesajım" ayrımı için kullanır).
  String get currentUserId => _auth.uid;

  int _generation = 0;
  bool _primed = false;

  /// Sohbet anlık görüntüleri sırayla işlenir (bildirim kararı tutarlı olsun).
  Future<void> _queue = Future<void>.value();
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _conversationsSub;

  /// Sohbet başına bilinen son mesaj zamanı (bildirim kararı için).
  final Map<String, int> _lastSeen = {};

  /// Sunucuya yazılmakta olan mesajlar (aynı mesaj iki kez gönderilmesin).
  final Set<String> _inFlight = {};
  bool _retrying = false;

  CollectionReference<Map<String, dynamic>> get _conversations => _firestore.collection('conversations');

  CollectionReference<Map<String, dynamic>> _messagesOf(String conversationId) =>
      _conversations.doc(conversationId).collection('messages');

  // ------------------------------------------------------------- Oturum

  /// Oturum açılınca: kullanıcının sohbetlerini dinler, SQLite'a yazar,
  /// karşı taraftan gelen yeni mesajlar için bildirim üretir.
  Future<void> start(String uid) async {
    await stop();
    final gen = ++_generation;
    _conversationsSub = _conversations
        .where('participants', arrayContains: uid)
        .orderBy('lastMessageAt', descending: true)
        .limit(100)
        .snapshots()
        .listen(
            (snap) => _queue = _queue
                .then((_) => _onConversations(snap, uid, gen))
                .catchError((Object e) => debugPrint('Sohbetler işlenemedi: $e')),
            onError: (Object e) => debugPrint('Sohbetler dinlenemedi: $e'));
    unawaited(_retryPending(includeFailed: true));
  }

  Future<void> stop() async {
    _generation++;
    await _conversationsSub?.cancel();
    _conversationsSub = null;
    _primed = false;
    _lastSeen.clear();
    activeConversationId = null;
  }

  Future<void> _onConversations(QuerySnapshot<Map<String, dynamic>> snap, String uid, int gen) async {
    if (gen != _generation) return;
    if (!_primed && snap.metadata.isFromCache && snap.docs.isEmpty) return;

    final changed = <Conversation>[];
    for (final change in snap.docChanges) {
      if (change.type == DocumentChangeType.removed) continue;
      final data = change.doc.data();
      if (data == null) continue;
      try {
        changed.add(Conversation.fromFirestore({...data, 'id': data['id'] ?? change.doc.id}));
      } catch (e) {
        debugPrint('Geçersiz sohbet belgesi ${change.doc.id}: $e');
      }
    }

    // Taban: bellekteki son görülen zaman, yoksa SQLite'taki kayıt.
    for (final c in changed) {
      if (_lastSeen.containsKey(c.id)) continue;
      final local = await _dao.getConversation(c.id, uid);
      final at = local?.lastMessageAt?.millisecondsSinceEpoch;
      if (at != null) _lastSeen[c.id] = at;
    }
    if (gen != _generation) return;

    final toNotify = conversationsToNotify(
      changed: changed,
      lastSeen: _lastSeen,
      me: uid,
      activeConversationId: activeConversationId,
      primed: _primed,
    );
    for (final c in changed) {
      final at = c.lastMessageAt?.millisecondsSinceEpoch;
      if (at != null && at > (_lastSeen[c.id] ?? 0)) _lastSeen[c.id] = at;
    }
    _primed = true;

    await _dao.upsertConversations(changed, uid);
    if (gen != _generation) return;

    final active = activeConversationId;
    if (active != null && changed.any((c) => c.id == active && c.unreadFor(uid) > 0)) {
      unawaited(markRead(active));
    }
    if (_notifications.messageNotificationsEnabled) {
      for (final c in toNotify) {
        await _notifications.addLocal(messageNotificationFor(c));
      }
    }
    // Sunucudan yanıt geldiyse bağlantı var: bekleyen mesajları gönder.
    if (!snap.metadata.isFromCache) unawaited(_retryPending(includeFailed: false));
  }

  /// Yeni mesaj bildirimi gösterilecek sohbetler: son mesaj zamanı ilerlemiş,
  /// son mesajı karşı taraf yazmış ve şu an açık olmayan sohbetler. İlk
  /// anlık görüntü ([primed] `false`) geçmiştir, bildirim üretmez.
  @visibleForTesting
  static List<Conversation> conversationsToNotify({
    required List<Conversation> changed,
    required Map<String, int> lastSeen,
    required String me,
    required String? activeConversationId,
    required bool primed,
  }) {
    if (!primed) return const [];
    return changed.where((c) {
      final at = c.lastMessageAt?.millisecondsSinceEpoch;
      if (at == null) return false;
      final sender = c.lastSenderId;
      if (sender == null || sender == me) return false;
      if (c.id == activeConversationId) return false;
      final prev = lastSeen[c.id];
      return prev == null || at > prev;
    }).toList();
  }

  /// Yeni mesaj için bildirim merkezi kaydı.
  static AppNotification messageNotificationFor(Conversation c) {
    final at = c.lastMessageAt ?? DateTime.now();
    final sender = c.lastSenderId;
    final name = sender != null ? c.participantNames[sender] : null;
    final text = c.lastMessage.trim();
    return AppNotification(
      id: 'msg_${c.id}_${at.millisecondsSinceEpoch}',
      kind: NotificationKind.message,
      title: (name != null && name.trim().isNotEmpty) ? name.trim() : 'Yeni mesaj',
      body: text.length > 160 ? '${text.substring(0, 157)}…' : text,
      createdAt: at,
      conversationId: c.id,
      senderId: sender,
    );
  }

  // ----------------------------------------------------------- Okuma

  /// SQLite'taki sohbet listesi (son mesaja göre azalan).
  Stream<List<Conversation>> watchConversations() => _dao.watchConversations(_auth.uid);

  /// Tek bir sohbetin SQLite kaydı (sohbet ekranı başlığı için).
  Stream<Conversation?> watchConversation(String id) => _dao.watchConversation(id, _auth.uid);

  /// Toplam okunmamış mesaj sayısı (rozet için).
  Stream<int> watchUnreadTotal() => _dao.watchUnreadTotal();

  /// Önce SQLite'a bakar; yoksa (ör. bildirimden açıldıysa) sunucudan
  /// getirip önbelleğe alır.
  Future<Conversation?> getConversation(String id) async {
    final me = _auth.uid;
    final local = await _dao.getConversation(id, me);
    if (local != null || me.isEmpty) return local;
    try {
      final snap = await _conversations.doc(id).get().timeout(_remoteTimeout);
      final data = snap.data();
      if (data == null) return null;
      final c = Conversation.fromFirestore({...data, 'id': data['id'] ?? id});
      if (!c.participants.contains(me)) return null;
      await _dao.upsertConversation(c, me);
      return c;
    } catch (e) {
      debugPrint('Sohbet getirilemedi: $e');
      return null;
    }
  }

  /// Bir sohbetin mesajları (eskiden yeniye). Önce SQLite önbelleği,
  /// ardından Firestore gerçek zamanlı güncellemeleri yayınlanır.
  /// Sunucudan gelen mesajlar SQLite'a yazılır; henüz gönderilmemiş yerel
  /// mesajlar listede kalır.
  ///
  /// Firestore dinleyicisi hata verince kapanır (ör. yeni sohbetin belgesi
  /// sunucuya henüz ulaşmadıysa `permission-denied`); bu durumda artan
  /// beklemeyle ([remoteRetryDelay]) yeniden dinlenir.
  Stream<List<ChatMessage>> watchMessages(String conversationId) {
    StreamSubscription<List<ChatMessage>>? local;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? remote;
    Timer? retry;
    var attempt = 0;
    var active = false;
    late final StreamController<List<ChatMessage>> controller;

    void listenRemote() {
      if (!active) return;
      remote = _messagesOf(conversationId)
          .orderBy('createdAt')
          .limitToLast(_remoteWindow)
          .snapshots()
          .listen((snap) {
        if (!snap.metadata.isFromCache) attempt = 0;
        _onMessages(conversationId, snap);
      }, onError: (Object e) {
        debugPrint('Mesajlar dinlenemedi: $e');
        remote = null;
        if (!active) return;
        retry?.cancel();
        retry = Timer(remoteRetryDelay(attempt++), listenRemote);
      }, cancelOnError: true);
    }

    controller = StreamController<List<ChatMessage>>(
      onListen: () {
        active = true;
        local = _dao.watchMessages(conversationId).listen(controller.add, onError: controller.addError);
        listenRemote();
      },
      onCancel: () async {
        active = false;
        retry?.cancel();
        await local?.cancel();
        await remote?.cancel();
      },
    );
    return controller.stream;
  }

  /// Hata veren mesaj dinleyicisinin yeniden açılmadan önceki bekleme süresi:
  /// 1, 2, 4, 8, 16 sn, sonra 30 sn.
  @visibleForTesting
  static Duration remoteRetryDelay(int attempt) =>
      Duration(seconds: attempt >= 5 ? 30 : 1 << attempt);

  Future<void> _onMessages(String conversationId, QuerySnapshot<Map<String, dynamic>> snap) async {
    final incoming = <ChatMessage>[];
    for (final change in snap.docChanges) {
      if (change.type == DocumentChangeType.removed) continue;
      // Henüz sunucuya ulaşmamış kendi yazmamız: durum `_push` ile güncellenir.
      if (change.doc.metadata.hasPendingWrites) continue;
      final data = change.doc.data();
      if (data == null) continue;
      try {
        incoming.add(ChatMessage.fromFirestore({
          ...data,
          'id': data['id'] ?? change.doc.id,
          'conversationId': data['conversationId'] ?? conversationId,
        }));
      } catch (e) {
        debugPrint('Geçersiz mesaj belgesi ${change.doc.id}: $e');
      }
    }
    await _dao.upsertMessagesFromServer(incoming);
    if (!snap.metadata.isFromCache) unawaited(_retryPending(includeFailed: false));
  }

  // ----------------------------------------------------------- Yazma

  /// Konu + iki kullanıcı için sohbeti oluşturur (varsa aynısını döndürür).
  /// Dönen değer sohbet id'sidir (`Conversation.idFor`).
  Future<String> openConversation({
    required String subjectId,
    required String subjectType,
    required String subjectTitle,
    required String otherUserId,
    required String otherUserName,
  }) async {
    final me = _auth.uid;
    if (me.isEmpty) throw const ChatFailure('Mesaj göndermek için giriş yapmanız gerekiyor.');
    if (otherUserId.isEmpty) throw const ChatFailure('İlan sahibine şu an ulaşılamıyor.');
    if (otherUserId == me) {
      throw ChatFailure(subjectType == 'tag'
          ? 'Bu etiket size ait; kendinize mesaj gönderemezsiniz.'
          : 'Bu ilan size ait; kendinize mesaj gönderemezsiniz.');
    }
    final id = Conversation.idFor(subjectId, me, otherUserId);
    final conv = Conversation(
      id: id,
      subjectId: subjectId,
      subjectType: subjectType,
      subjectTitle: subjectTitle,
      participants: [me, otherUserId]..sort(),
      participantNames: {me: _myName, otherUserId: otherUserName},
      unread: {me: 0, otherUserId: 0},
    );
    final created = await _dao.insertConversationIfAbsent(conv, me);
    if (created) {
      // Sunucu belgesi yoksa oluşturulur, varsa son mesaj ve okunmamış
      // sayılarına dokunulmaz. Çevrimdışıyken açılışı bekletmez.
      unawaited(_remoteWrite('Sohbet oluşturulamadı',
          () => _conversations.doc(id).set(_conversationWrite(conv, me), SetOptions(merge: true))));
    }
    return id;
  }

  Future<void> sendMessage(String conversationId, String text) async {
    final body = text.trim();
    if (body.isEmpty) return;
    if (body.length > maxLength) throw const ChatFailure('Mesaj en fazla $maxLength karakter olabilir.');
    final me = _auth.uid;
    if (me.isEmpty) throw const ChatFailure('Mesaj göndermek için giriş yapmanız gerekiyor.');
    final conv = await getConversation(conversationId);
    if (conv == null) throw const ChatFailure('Sohbet bulunamadı.');

    final msg = ChatMessage(
      id: _uuid.v4(),
      conversationId: conversationId,
      senderId: me,
      text: body,
      createdAt: DateTime.now(),
      syncStatus: SyncStatus.pending,
    );
    await _dao.insertMessage(msg);
    await _dao.setLastMessage(conversationId, text: body, at: msg.createdAt, senderId: me);
    // Çevrimdışıyken yazma bağlantı gelene kadar bekler; arayüz bekletilmez.
    unawaited(_push(msg, conv));
  }

  /// Gönderilemeyen mesajı yeniden gönderir.
  Future<void> retryMessage(String messageId) async {
    final m = await _dao.getMessage(messageId);
    if (m == null || m.syncStatus == SyncStatus.synced || _inFlight.contains(m.id)) return;
    await _dao.setMessageStatus(m.id, SyncStatus.pending);
    unawaited(_push(m));
  }

  /// Oturum açan kullanıcının bu sohbetteki okunmamış sayısını sıfırlar.
  Future<void> markRead(String conversationId) async {
    final me = _auth.uid;
    if (me.isEmpty) return;
    final local = await _dao.getConversation(conversationId, me);
    await _notifications.markConversationRead(conversationId);
    if (local == null || local.unreadFor(me) == 0) return;
    await _dao.setUnread(conversationId, 0);
    await _remoteWrite('Okundu bilgisi yazılamadı',
        () => _conversations.doc(conversationId).update({FieldPath(['unread', me]): 0}));
  }

  Future<bool> _push(ChatMessage msg, [Conversation? conv]) async {
    if (!_inFlight.add(msg.id)) return false;
    try {
      final me = msg.senderId;
      final c = conv ?? await _dao.getConversation(msg.conversationId, me);
      if (c == null) throw const ChatFailure('Sohbet bulunamadı.');
      final batch = _firestore.batch()
        ..set(_messagesOf(c.id).doc(msg.id), msg.toFirestore())
        ..set(_conversations.doc(c.id), _conversationWrite(c, me, last: msg), SetOptions(merge: true));
      await batch.commit();
      await _dao.setMessageStatus(msg.id, SyncStatus.synced);
      return true;
    } catch (e) {
      debugPrint('Mesaj gönderilemedi: $e');
      await _dao.setMessageStatus(msg.id, SyncStatus.error);
      return false;
    } finally {
      _inFlight.remove(msg.id);
    }
  }

  /// Bekleyen (ve [includeFailed] ise hata almış) giden mesajları yeniden
  /// gönderir. Önceki denemede sunucuya ulaşmış olanlar yalnızca
  /// `synced` işaretlenir (okunmamış sayısı iki kez artmasın).
  Future<void> _retryPending({required bool includeFailed}) async {
    final me = _auth.uid;
    if (me.isEmpty || _retrying) return;
    _retrying = true;
    try {
      final pending = await _dao.pendingMessages(senderId: me, includeFailed: includeFailed);
      for (final m in pending) {
        if (_inFlight.contains(m.id) || _auth.uid != me) continue;
        try {
          final snap = await _messagesOf(m.conversationId).doc(m.id).get().timeout(_remoteTimeout);
          if (snap.exists) {
            await _dao.setMessageStatus(m.id, SyncStatus.synced);
            continue;
          }
        } on FirebaseException catch (e) {
          if (e.code == 'unavailable') return; // çevrimdışı: sonra tekrar denenir
          // Sohbet belgesi henüz yoksa kurallar okumaya izin vermeyebilir; göndermeyi dene.
        } on TimeoutException {
          return;
        }
        await _dao.setMessageStatus(m.id, SyncStatus.pending);
        await _push(m);
      }
    } catch (e) {
      debugPrint('Bekleyen mesajlar gönderilemedi: $e');
    } finally {
      _retrying = false;
    }
  }

  /// Sohbet belgesine birleştirerek (merge) yazılacak alanlar. [last]
  /// verilirse son mesaj güncellenir ve karşı tarafın okunmamış sayısı artar.
  Map<String, Object?> _conversationWrite(Conversation c, String me, {ChatMessage? last}) {
    final other = c.otherUserId(me);
    final otherName = c.participantNames[other]?.trim() ?? '';
    return {
      'id': c.id,
      'subjectId': c.subjectId,
      'subjectType': c.subjectType,
      'subjectTitle': c.subjectTitle,
      'participants': [me, other]..sort(),
      'participantNames': {
        me: _myName,
        if (otherName.isNotEmpty && otherName != 'Kullanıcı') other: otherName,
      },
      // increment(0): alan yoksa 0 olarak oluşturur, varsa değerini korur.
      'unread': {
        me: FieldValue.increment(0),
        other: FieldValue.increment(last == null ? 0 : 1),
      },
      if (last != null) ...{
        'lastMessage': last.text,
        'lastMessageAt': Timestamp.fromDate(last.createdAt),
        'lastSenderId': me,
      },
    };
  }

  String get _myName {
    final name = _auth.user?.name.trim() ?? '';
    return name.isNotEmpty ? name : 'Kullanıcı';
  }

  Future<void> _remoteWrite(String label, Future<void> Function() op) async {
    try {
      await op().timeout(_remoteTimeout);
    } catch (e) {
      debugPrint('$label: $e');
    }
  }
}
