import 'package:cloud_firestore/cloud_firestore.dart';

import '../local/app_database.dart';
import '../models/qr_tag.dart';
import 'auth_controller.dart';
import 'chat_repository.dart';
import 'notification_repository.dart';

/// QR etiketler: kullanıcı eşyalarına yapıştırdığı QR kodlarını oluşturur.
/// Etiketi okutan kişi sahibine bildirim gönderir ve sohbet başlatır.
///
/// Firestore: `tags/{id}`; SQLite: `tags`.
class TagRepository {
  TagRepository({
    required FirebaseFirestore firestore,
    required AppDatabase db,
    required AuthController auth,
    required ChatRepository chat,
    required NotificationRepository notifications,
  })  : _firestore = firestore,
        _db = db,
        _auth = auth,
        _chat = chat,
        _notifications = notifications;

  // ignore: unused_field
  final FirebaseFirestore _firestore;
  // ignore: unused_field
  final AppDatabase _db;
  // ignore: unused_field
  final AuthController _auth;
  // ignore: unused_field
  final ChatRepository _chat;
  // ignore: unused_field
  final NotificationRepository _notifications;

  /// Oturum açılınca kullanıcının etiketlerini Firestore'dan SQLite'a çeker,
  /// bekleyenleri gönderir.
  Future<void> start(String uid) async {}

  Future<void> stop() async {}

  Stream<List<QrTag>> watchMyTags() => const Stream.empty();

  Future<QrTag?> getLocal(String id) async => throw UnimplementedError();

  Future<QrTag> create({required String label, String note = '', String category = 'other'}) async =>
      throw UnimplementedError();

  Future<void> update(QrTag tag) async => throw UnimplementedError();

  Future<void> delete(QrTag tag) async => throw UnimplementedError();

  /// Okutulan etiketi sunucudan getirir (başkasına ait olabilir).
  Future<QrTag?> fetchTag(String id) async => throw UnimplementedError();

  /// Etiketi okutan kişi: sahibine "eşyan bulundu" bildirimi gönderir ve
  /// sohbet açar. Sohbet id'sini döndürür.
  Future<String> reportFound(QrTag tag, {String message = ''}) async =>
      throw UnimplementedError();
}
