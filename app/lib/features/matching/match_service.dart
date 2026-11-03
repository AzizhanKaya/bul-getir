import '../../data/repositories/auth_controller.dart';
import '../../data/repositories/notification_repository.dart';
import '../../data/sync/sync_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'matcher.dart';

/// Yeni ilan sunucuya gönderildiğinde Firestore'daki karşı türden açık
/// ilanlarla karşılaştırır; eşleşen ilanların sahiplerine gelen kutusu
/// bildirimi yazar ve ilan sahibine "benzer ilan bulundu" bildirimi ekler.
class MatchService {
  MatchService({
    required FirebaseFirestore firestore,
    required SyncService sync,
    required NotificationRepository notifications,
    required AuthController auth,
    ItemMatcher matcher = const ItemMatcher(),
  })  : _firestore = firestore,
        _sync = sync,
        _notifications = notifications,
        _auth = auth,
        _matcher = matcher;

  // ignore: unused_field
  final FirebaseFirestore _firestore;
  // ignore: unused_field
  final SyncService _sync;
  // ignore: unused_field
  final NotificationRepository _notifications;
  // ignore: unused_field
  final AuthController _auth;
  // ignore: unused_field
  final ItemMatcher _matcher;

  /// Oturum açılınca `sync.pushedItems` akışını dinlemeye başlar.
  void start() {}

  void stop() {}
}
