// Giriş ve profil ekranı testleri için Firebase gerektirmeyen sahte sınıflar.
import 'dart:async';

import 'package:bul_getir/core/theme/app_theme.dart';
import 'package:bul_getir/data/local/app_database.dart';
import 'package:bul_getir/data/local/local_photo_store.dart';
import 'package:bul_getir/data/models/app_user.dart';
import 'package:bul_getir/data/models/item.dart';
import 'package:bul_getir/data/repositories/auth_controller.dart';
import 'package:bul_getir/data/repositories/chat_repository.dart';
import 'package:bul_getir/data/repositories/item_repository.dart';
import 'package:bul_getir/data/repositories/notification_repository.dart';
import 'package:bul_getir/data/repositories/settings_controller.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _FakeFirebaseAuth extends Fake implements FirebaseAuth {}

class _FakeFirestore extends Fake implements FirebaseFirestore {}

/// Ayarları bellekte tutan veritabanı.
class FakeDb extends Fake implements AppDatabase {
  final Map<String, String?> settings = {};

  @override
  Future<String?> getSetting(String key) async => settings[key];

  @override
  Future<void> setSetting(String key, String? value) async => settings[key] = value;
}

class FakeAuthController extends AuthController {
  FakeAuthController({AppUser? user, this.failWith, this.verified = false})
      : _fakeUser = user,
        super(auth: _FakeFirebaseAuth(), firestore: _FakeFirestore(), db: FakeDb());

  AppUser? _fakeUser;

  /// Verilirse işlemler bu mesajla [AuthFailure] fırlatır.
  String? failWith;
  bool verified;

  final calls = <String>[];

  @override
  AppUser? get user => _fakeUser;

  @override
  bool get isLoggedIn => _fakeUser != null;

  @override
  bool get isReady => true;

  @override
  String get uid => _fakeUser?.id ?? '';

  @override
  bool get emailVerified => verified;

  Future<void> _maybeFail(String call) async {
    calls.add(call);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    if (failWith != null) throw AuthFailure(failWith!);
  }

  @override
  Future<void> signIn({required String email, required String password}) => _maybeFail('signIn:$email');

  @override
  Future<void> register({required String name, required String email, required String password}) =>
      _maybeFail('register:$name:$email');

  @override
  Future<void> sendPasswordReset(String email) => _maybeFail('reset:$email');

  @override
  Future<void> updateName(String name) async {
    await _maybeFail('updateName:$name');
    _fakeUser = _fakeUser?.copyWith(name: name.trim());
    notifyListeners();
  }

  @override
  Future<void> signOut() async {
    calls.add('signOut');
    _fakeUser = null;
    notifyListeners();
  }
}

class FakePhotoStore extends Fake implements LocalPhotoStore {
  @override
  bool exists(String? path) => false;
}

class FakeItemRepository extends Fake implements ItemRepository {
  final myItems = StreamController<List<Item>>.broadcast();
  final favorites = StreamController<List<Item>>.broadcast();
  final drafts = StreamController<List<Item>>.broadcast();
  final pending = StreamController<int>.broadcast();

  final toggled = <String>[];
  final deleted = <String>[];

  @override
  Stream<List<Item>> watchMyItems() => myItems.stream;

  @override
  Stream<List<Item>> watchFavorites() => favorites.stream;

  @override
  Stream<List<Item>> watchDrafts() => drafts.stream;

  @override
  Stream<int> watchPendingCount() => pending.stream;

  @override
  Future<bool> toggleFavorite(String itemId) async {
    toggled.add(itemId);
    return false;
  }

  @override
  Future<void> delete(Item item) async => deleted.add(item.id);
}

class FakeChatRepository extends Fake implements ChatRepository {
  final unread = StreamController<int>.broadcast();

  @override
  Stream<int> watchUnreadTotal() => unread.stream;
}

class FakeNotificationRepository extends Fake implements NotificationRepository {
  final unread = StreamController<int>.broadcast();

  @override
  Stream<int> watchUnreadCount({bool excludeMessages = false}) => unread.stream;
}

Item testItem(
  String id, {
  ItemType type = ItemType.lost,
  String title = 'Kulaklık',
  ItemStatus status = ItemStatus.open,
  bool draft = false,
}) {
  final d = DateTime.now();
  return Item(
    id: id,
    type: type,
    title: title,
    category: 'electronics',
    eventDate: d,
    ownerId: 'u1',
    createdAt: d,
    updatedAt: d,
    status: status,
    syncStatus: SyncStatus.synced,
    isDraft: draft,
  );
}

const testUser = AppUser(id: 'u1', name: 'Ayşe Yılmaz', email: 'ayse.yilmaz@ogr.iuc.edu.tr');

/// Test ortamı: telefon boyutunda ekran, sahte servisler ve küçük bir yönlendirici.
class TestHarness {
  TestHarness({AuthController? auth, SettingsController? settings})
      : auth = auth ?? FakeAuthController(user: testUser),
        settings = settings ?? SettingsController(FakeDb());

  final AuthController auth;
  final SettingsController settings;
  final items = FakeItemRepository();
  final chat = FakeChatRepository();
  final notifications = FakeNotificationRepository();

  /// Ekranı [location] rotasında açar. Diğer rotalar yalnızca adını gösterir.
  Future<GoRouter> pump(
    WidgetTester tester, {
    required String location,
    required Map<String, Widget Function()> screens,
    ThemeData? theme,
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final router = GoRouter(
      initialLocation: location,
      routes: [
        for (final e in screens.entries) GoRoute(path: e.key, builder: (_, _) => e.value()),
      ],
      // Ekranı olmayan rotalar: testte yalnızca adresi göster.
      errorBuilder: (_, state) => Scaffold(body: Center(child: Text('route:${state.uri}'))),
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthController>.value(value: auth),
        ChangeNotifierProvider<SettingsController>.value(value: settings),
        Provider<ItemRepository>.value(value: items),
        Provider<ChatRepository>.value(value: chat),
        Provider<NotificationRepository>.value(value: notifications),
        Provider<LocalPhotoStore>.value(value: FakePhotoStore()),
      ],
      child: MaterialApp.router(theme: theme ?? AppTheme.light(), routerConfig: router),
    ));
    await tester.pump();
    return router;
  }
}
