import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:bul_getir/core/theme/app_theme.dart';
import 'package:bul_getir/data/local/app_database.dart';
import 'package:bul_getir/data/local/item_dao.dart';
import 'package:bul_getir/data/local/local_photo_store.dart';
import 'package:bul_getir/data/models/app_notification.dart';
import 'package:bul_getir/data/models/item.dart';
import 'package:bul_getir/data/remote/photo_service.dart';
import 'package:bul_getir/data/repositories/auth_controller.dart';
import 'package:bul_getir/data/repositories/item_repository.dart';
import 'package:bul_getir/data/repositories/notification_repository.dart';
import 'package:bul_getir/data/sync/sync_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Firebase'e dokunmadan liste ekranını gerçek SQLite (ffi) ile çalıştırır.
class ListHarness {
  ListHarness._(this.db, this.repo, this.photos, this._tmp);

  final AppDatabase db;
  final ItemRepository repo;
  final LocalPhotoStore photos;
  final Directory _tmp;
  final sync = LocalOnlySyncService();
  final notifications = FakeNotifications();

  static Future<ListHarness> create(WidgetTester tester) async {
    late ListHarness h;
    await tester.runAsync(() async {
      final db = await AppDatabase.open(path: inMemoryDatabasePath, factory: databaseFactoryFfi);
      final tmp = await Directory.systemTemp.createTemp('bul_getir_test');
      final photos = await LocalPhotoStore.create(rootOverride: tmp.path);
      final sync = LocalOnlySyncService();
      final repo = ItemRepository(dao: ItemDao(db), sync: sync, auth: _FakeAuth(), photos: photos);
      h = ListHarness._(db, repo, photos, tmp);
    });
    return h;
  }

  Future<void> seed(WidgetTester tester, List<Item> items) =>
      tester.runAsync(() async {
        for (final it in items) {
          await repo.dao.upsert(it);
        }
      });

  /// Varsayılan olarak küçük bir Android telefon boyutunda (360×740) çizer.
  Future<void> pump(
    WidgetTester tester,
    Widget screen, {
    ThemeMode mode = ThemeMode.light,
    Size size = const Size(360, 740),
    ThemeData Function(ThemeData)? themeTransform,
    Widget Function(Widget)? wrap,
  }) async {
    final t = themeTransform ?? (ThemeData d) => d;
    final w = wrap ?? (Widget c) => c;
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/screen',
      routes: [
        GoRoute(path: '/screen', builder: (_, _) => screen),
        GoRoute(path: '/items/new', builder: (_, s) => Text('yeni ${s.uri.queryParameters['type']}')),
        GoRoute(path: '/items/:id', builder: (_, s) => Text('detay ${s.pathParameters['id']}')),
        GoRoute(path: '/map', builder: (_, s) => Text('harita ${s.uri.queryParameters['type']}')),
        GoRoute(path: '/notifications', builder: (_, _) => const Text('bildirimler')),
        GoRoute(
          path: '/match',
          builder: (_, s) => Text('eşleşme ${s.uri.queryParameters['mine']}-${s.uri.queryParameters['theirs']}'),
        ),
      ],
    );
    await tester.pumpWidget(MultiProvider(
      providers: [
        Provider<ItemRepository>.value(value: repo),
        Provider<NotificationRepository>.value(value: notifications),
        Provider<SyncService>.value(value: sync),
        Provider<LocalPhotoStore>.value(value: photos),
        Provider<PhotoService>.value(value: _FakePhotos()),
      ],
      child: w(MaterialApp.router(
        theme: t(AppTheme.light()),
        darkTheme: t(AppTheme.dark()),
        themeMode: mode,
        routerConfig: router,
        debugShowCheckedModeBanner: false,
      )),
    ));
    await settle(tester);
  }

  /// SQLite (ffi) gerçek zamanlı çalıştığı için akışların yayınlamasını bekler.
  static Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
      await tester.pump();
    }
  }

  Future<void> dispose(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      await db.close();
      await _tmp.delete(recursive: true);
    });
  }
}

Item testItem(
  String id, {
  ItemType type = ItemType.lost,
  String title = 'Kulaklık',
  String category = 'electronics',
  String place = 'Kütüphane 2. kat',
  ItemStatus status = ItemStatus.open,
  DateTime? date,
  DateTime? created,
  double? lat,
  double? lng,
  String owner = 'u1',
}) {
  final d = date ?? DateTime.now();
  return Item(
    id: id,
    type: type,
    title: title,
    category: category,
    eventDate: d,
    locationName: place,
    lat: lat,
    lng: lng,
    status: status,
    ownerId: owner,
    createdAt: created ?? d,
    updatedAt: d,
    syncStatus: SyncStatus.synced,
  );
}

class _FakeAuth implements AuthController {
  @override
  String get uid => 'u1';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Bellek içi bildirim deposu: okunmamış sayısı ve eşleşme bildirimleri.
class FakeNotifications implements NotificationRepository {
  final List<AppNotification> items = [];
  final _controller = StreamController<List<AppNotification>>.broadcast();
  int unread = 3;

  void add(AppNotification n) {
    items.add(n);
    _controller.add(List.of(items));
  }

  @override
  Stream<int> watchUnreadCount({bool excludeMessages = false}) => Stream.value(unread);

  @override
  Stream<List<AppNotification>> watchAll() async* {
    yield List.of(items);
    yield* _controller.stream;
  }

  @override
  Future<void> markRead(String id) async {
    final i = items.indexWhere((n) => n.id == id);
    if (i >= 0) items[i] = items[i].copyWith(isRead: true);
    _controller.add(List.of(items));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePhotos implements PhotoService {
  @override
  Future<void> delete(String? ref) async {}

  @override
  Future<Uint8List?> loadInline(String ref) async => null;

  @override
  Future<String> upload({required Uint8List bytes, required String itemId}) async => '';
}
