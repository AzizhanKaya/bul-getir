import 'package:cloud_firestore/cloud_firestore.dart';

import '../local/app_database.dart';
import '../models/chat_message.dart';
import '../models/conversation.dart';
import 'auth_controller.dart';
import 'notification_repository.dart';

/// Uygulama içi mesajlaşma (Firestore gerçek zamanlı + SQLite önbellek).
///
/// Firestore: `conversations/{id}` (katılımcılar, son mesaj, okunmamış sayıları)
/// ve `conversations/{id}/messages/{msgId}`.
/// SQLite: `conversations` ve `messages` (son mesajlar, çevrimdışı görüntüleme).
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

  // ignore: unused_field
  final FirebaseFirestore _firestore;
  // ignore: unused_field
  final AppDatabase _db;
  // ignore: unused_field
  final AuthController _auth;
  // ignore: unused_field
  final NotificationRepository _notifications;

  /// Şu an ekranda açık olan sohbet (bu sohbet için bildirim gösterilmez).
  String? activeConversationId;

  /// Oturum açılınca: kullanıcının sohbetlerini dinler, SQLite'a yazar,
  /// karşı taraftan gelen yeni mesajlar için bildirim üretir.
  Future<void> start(String uid) async {}

  Future<void> stop() async {}

  /// SQLite'taki sohbet listesi (son mesaja göre azalan).
  Stream<List<Conversation>> watchConversations() => const Stream.empty();

  /// Toplam okunmamış mesaj sayısı (rozet için).
  Stream<int> watchUnreadTotal() => const Stream.empty();

  Future<Conversation?> getConversation(String id) async => throw UnimplementedError();

  /// Bir sohbetin mesajları (eskiden yeniye). Önce SQLite önbelleği,
  /// ardından Firestore gerçek zamanlı güncellemeleri yayınlanır.
  Stream<List<ChatMessage>> watchMessages(String conversationId) => const Stream.empty();

  /// Konu + iki kullanıcı için sohbeti oluşturur (varsa aynısını döndürür).
  /// Dönen değer sohbet id'sidir (`Conversation.idFor`).
  Future<String> openConversation({
    required String subjectId,
    required String subjectType,
    required String subjectTitle,
    required String otherUserId,
    required String otherUserName,
  }) async =>
      throw UnimplementedError();

  Future<void> sendMessage(String conversationId, String text) async => throw UnimplementedError();

  /// Oturum açan kullanıcının bu sohbetteki okunmamış sayısını sıfırlar.
  Future<void> markRead(String conversationId) async => throw UnimplementedError();
}
