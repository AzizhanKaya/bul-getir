import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import 'data/local/app_database.dart';
import 'data/local/item_dao.dart';
import 'data/local/local_photo_store.dart';
import 'data/remote/firebase_photo_service.dart';
import 'data/remote/photo_service.dart';
import 'data/repositories/auth_controller.dart';
import 'data/repositories/chat_repository.dart';
import 'data/repositories/item_repository.dart';
import 'data/repositories/notification_repository.dart';
import 'data/repositories/report_repository.dart';
import 'data/repositories/settings_controller.dart';
import 'data/repositories/tag_repository.dart';
import 'data/sync/firestore_sync_service.dart';
import 'data/sync/sync_service.dart';
import 'features/matching/match_service.dart';

/// Uygulamanın tüm servislerini oluşturur, birbirine bağlar ve oturum
/// açılıp kapandığında başlatır/durdurur.
class AppServices {
  AppServices._({
    required this.db,
    required this.localPhotos,
    required this.auth,
    required this.settings,
    required this.sync,
    required this.photoService,
    required this.items,
    required this.notifications,
    required this.chat,
    required this.tags,
    required this.matches,
    required this.reports,
  });

  final AppDatabase db;
  final LocalPhotoStore localPhotos;
  final AuthController auth;
  final SettingsController settings;
  final SyncService sync;
  final PhotoService photoService;
  final ItemRepository items;
  final NotificationRepository notifications;
  final ChatRepository chat;
  final TagRepository tags;
  final MatchService matches;
  final ReportRepository reports;

  String? _sessionUid;

  /// Oturum geçişleri sırayla çalışır: önceki oturumun durdurulması ve yerel
  /// verilerinin silinmesi bitmeden yeni oturum başlamaz.
  Future<void> _sessionQueue = Future<void>.value();

  static Future<AppServices> create() async {
    final db = await AppDatabase.open();
    final localPhotos = await LocalPhotoStore.create();
    final firestore = FirebaseFirestore.instance;

    final auth = AuthController(auth: FirebaseAuth.instance, firestore: firestore, db: db);
    final settings = SettingsController(db);
    final photoService = FirebasePhotoService(storage: FirebaseStorage.instance, firestore: firestore);
    final itemDao = ItemDao(db);
    final sync = FirestoreSyncService(
      firestore: firestore,
      db: db,
      dao: itemDao,
      photos: photoService,
      localPhotos: localPhotos,
    );
    final items = ItemRepository(dao: itemDao, sync: sync, auth: auth, photos: localPhotos);
    final notifications = NotificationRepository(firestore: firestore, db: db, auth: auth, settings: settings);
    final chat = ChatRepository(firestore: firestore, db: db, auth: auth, notifications: notifications);
    final tags = TagRepository(
        firestore: firestore, db: db, auth: auth, chat: chat, notifications: notifications);
    final matches = MatchService(firestore: firestore, sync: sync, notifications: notifications, auth: auth);
    final reports = ReportRepository(firestore: firestore, auth: auth);

    final services = AppServices._(
      db: db,
      localPhotos: localPhotos,
      auth: auth,
      settings: settings,
      sync: sync,
      photoService: photoService,
      items: items,
      notifications: notifications,
      chat: chat,
      tags: tags,
      matches: matches,
      reports: reports,
    );

    await settings.load();
    await _guard('notifications.init', notifications.init);
    // FCM jetonu, kimlik hâlâ geçerliyken kullanıcı belgesinden çıkarılır.
    auth.beforeSignOut = notifications.beforeSignOut;
    await auth.init();
    auth.addListener(services._onAuthChanged);
    services._onAuthChanged();
    return services;
  }

  List<SingleChildWidget> get providers => [
        Provider<AppDatabase>.value(value: db),
        Provider<LocalPhotoStore>.value(value: localPhotos),
        Provider<PhotoService>.value(value: photoService),
        Provider<SyncService>.value(value: sync),
        Provider<ItemRepository>.value(value: items),
        Provider<NotificationRepository>.value(value: notifications),
        Provider<ChatRepository>.value(value: chat),
        Provider<TagRepository>.value(value: tags),
        Provider<MatchService>.value(value: matches),
        Provider<ReportRepository>.value(value: reports),
        ChangeNotifierProvider<AuthController>.value(value: auth),
        ChangeNotifierProvider<SettingsController>.value(value: settings),
      ];

  void _onAuthChanged() {
    final uid = auth.user?.id;
    if (uid == _sessionUid) return;
    final previous = _sessionUid;
    _sessionUid = uid;
    _sessionQueue = _sessionQueue.then((_) async {
      if (previous != null) await _guard('session.end', _endSession);
      if (uid != null) await _guard('session.start', () => _startSession(uid));
    });
  }

  Future<void> _startSession(String uid) async {
    await _guard('sync.start', () => sync.start(uid));
    await _guard('notifications.start', () => notifications.start(uid));
    await _guard('chat.start', () => chat.start(uid));
    await _guard('tags.start', () => tags.start(uid));
    try {
      matches.start();
    } catch (e) {
      debugPrint('matches.start: $e');
    }
  }

  Future<void> _endSession() async {
    try {
      matches.stop();
    } catch (e) {
      debugPrint('matches.stop: $e');
    }
    await _guard('tags.stop', tags.stop);
    await _guard('chat.stop', chat.stop);
    await _guard('notifications.stop', notifications.stop);
    await _guard('sync.stop', sync.stop);
    await _guard('db.clearUserData', db.clearUserData);
  }

  static Future<void> _guard(String label, Future<void> Function() fn) async {
    try {
      await fn();
    } catch (e, st) {
      debugPrint('$label başarısız: $e\n$st');
    }
  }
}
