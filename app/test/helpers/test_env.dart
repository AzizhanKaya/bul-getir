import 'dart:io';

import 'package:bul_getir/data/local/app_database.dart';
import 'package:bul_getir/data/local/item_dao.dart';
import 'package:bul_getir/data/local/local_photo_store.dart';
import 'package:bul_getir/data/models/item.dart';
import 'package:bul_getir/data/repositories/auth_controller.dart';
import 'package:bul_getir/data/repositories/item_repository.dart';
import 'package:bul_getir/data/sync/sync_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Firebase'e dokunmayan sahte oturum kullanıcısı.
class FakeUser implements User {
  FakeUser(this.uid, this.displayName);

  @override
  final String uid;
  @override
  final String? displayName;
  @override
  String? get email => '$uid@ogr.iuc.edu.tr';
  @override
  String? get photoURL => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeAuth implements FirebaseAuth {
  FakeAuth([this.user]);
  final User? user;

  @override
  User? get currentUser => user;

  @override
  Stream<User?> authStateChanges() => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeFirestore implements FirebaseFirestore {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Bellekte SQLite + yerel eşitleme ile çalışan test ortamı.
/// `widgets` testlerinde sahte zamanla çalışabilmesi için SQLite ayrı
/// isolate'te değil, aynı isolate'te açılır.
class TestEnv {
  TestEnv._(this.db, this.dao, this.photos, this.sync, this.auth, this.repo, this._tmp);

  final AppDatabase db;
  final ItemDao dao;
  final LocalPhotoStore photos;
  final SyncService sync;
  final AuthController auth;
  final ItemRepository repo;
  final Directory _tmp;

  static bool _ffiReady = false;

  static Future<TestEnv> create({String? uid = 'u1', String name = 'Ayşe Yılmaz'}) async {
    if (!_ffiReady) {
      sqfliteFfiInit();
      _ffiReady = true;
    }
    final db = await AppDatabase.open(path: inMemoryDatabasePath, factory: databaseFactoryFfiNoIsolate);
    final dao = ItemDao(db);
    final tmp = await Directory.systemTemp.createTemp('bulgetir_test');
    final photos = await LocalPhotoStore.create(rootOverride: tmp.path);
    final sync = LocalOnlySyncService();
    final auth = AuthController(
      auth: FakeAuth(uid == null ? null : FakeUser(uid, name)),
      firestore: FakeFirestore(),
      db: db,
    );
    await auth.init();
    final repo = ItemRepository(dao: dao, sync: sync, auth: auth, photos: photos);
    return TestEnv._(db, dao, photos, sync, auth, repo, tmp);
  }

  List<SingleChildWidget> providers({List<SingleChildWidget> extra = const []}) => [
        Provider<ItemRepository>.value(value: repo),
        Provider<SyncService>.value(value: sync),
        Provider<LocalPhotoStore>.value(value: photos),
        ChangeNotifierProvider<AuthController>.value(value: auth),
        ...extra,
      ];

  Future<void> dispose() async {
    await db.close();
    if (await _tmp.exists()) await _tmp.delete(recursive: true);
  }
}

/// Testlerde kısa ilan oluşturma.
Item testItem(
  String id, {
  ItemType type = ItemType.lost,
  String title = 'Siyah cüzdan',
  String description = '',
  String category = 'wallet',
  String owner = 'u1',
  String ownerName = 'Ayşe Yılmaz',
  String location = '',
  ItemStatus status = ItemStatus.open,
  SyncStatus sync = SyncStatus.synced,
  DateTime? date,
}) {
  final d = date ?? DateTime.now().subtract(const Duration(hours: 2));
  return Item(
    id: id,
    type: type,
    title: title,
    description: description,
    category: category,
    eventDate: d,
    ownerId: owner,
    ownerName: ownerName,
    locationName: location,
    status: status,
    createdAt: d,
    updatedAt: d,
    syncStatus: sync,
  );
}
