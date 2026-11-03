import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../local/app_database.dart';
import '../models/app_notification.dart';
import 'auth_controller.dart';
import 'settings_controller.dart';

/// Bildirimler: uygulama içi bildirim merkezi (SQLite), yerel bildirimler
/// (flutter_local_notifications) ve Firebase Cloud Messaging jetonu.
///
/// Gönderim modeli: gönderen cihaz alıcının `users/{uid}/inbox/{id}`
/// koleksiyonuna belge yazar ([sendToUser]). Alıcı cihaz bu koleksiyonu
/// dinler, kaydı SQLite'a ekler ve yerel bildirim gösterir. Blaze planında
/// `functions/` içindeki Cloud Function aynı belge için FCM push gönderir.
class NotificationRepository {
  NotificationRepository({
    required FirebaseFirestore firestore,
    required AppDatabase db,
    required AuthController auth,
    required SettingsController settings,
  })  : _firestore = firestore,
        _db = db,
        _auth = auth,
        _settings = settings;

  // ignore: unused_field
  final FirebaseFirestore _firestore;
  // ignore: unused_field
  final AppDatabase _db;
  // ignore: unused_field
  final AuthController _auth;
  // ignore: unused_field
  final SettingsController _settings;

  final StreamController<String> _taps = StreamController<String>.broadcast();

  /// Bildirime dokunulunca açılacak uygulama içi rota (ör. `/chats/abc`).
  Stream<String> get taps => _taps.stream;

  /// Uygulama açılışında bir kez: yerel bildirim eklentisini hazırlar.
  Future<void> init() async {}

  /// Bildirim izni ister (iOS). İzin verildiyse `true`.
  Future<bool> requestPermission() async => throw UnimplementedError();

  /// Oturum açılınca: gelen kutusunu dinler, FCM jetonunu kaydeder.
  Future<void> start(String uid) async {}

  Future<void> stop() async {}

  Stream<List<AppNotification>> watchAll() => const Stream.empty();

  Stream<int> watchUnreadCount() => const Stream.empty();

  Future<void> markRead(String id) async => throw UnimplementedError();

  Future<void> markAllRead() async => throw UnimplementedError();

  Future<void> delete(String id) async => throw UnimplementedError();

  /// Başka bir kullanıcının gelen kutusuna bildirim yazar.
  Future<void> sendToUser(String uid, AppNotification notification) async =>
      throw UnimplementedError();

  /// Bildirimi SQLite'a ekler (aynı id varsa yok sayar) ve [show] ise yerel
  /// bildirim gösterir. Yeni eklendiyse `true`.
  Future<bool> addLocal(AppNotification notification, {bool show = true}) async =>
      throw UnimplementedError();

  /// Bildirimin açacağı rota.
  static String routeFor(AppNotification n) {
    switch (n.kind) {
      case NotificationKind.message:
        return n.conversationId != null ? '/chats/${n.conversationId}' : '/chats';
      case NotificationKind.match:
        return n.relatedItemId != null ? '/items/${n.relatedItemId}' : '/notifications';
      case NotificationKind.tagScan:
        return n.conversationId != null ? '/chats/${n.conversationId}' : '/tags';
      case NotificationKind.system:
        return '/notifications';
    }
  }

  void emitTap(String route) => _taps.add(route);
}
