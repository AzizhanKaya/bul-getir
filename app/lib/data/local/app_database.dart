import 'dart:async';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/category.dart';

/// Tablo adları. `AppDatabase.notify` ve `watch` bu adlarla çalışır.
class Tables {
  Tables._();
  static const items = 'items';
  static const users = 'users';
  static const categories = 'categories';
  static const favorites = 'favorites';
  static const conversations = 'conversations';
  static const messages = 'messages';
  static const notifications = 'notifications';
  static const tags = 'tags';
  static const settings = 'settings';
  static const searchHistory = 'search_history';
}

/// Cihazdaki SQLite veritabanı.
///
/// Arayüz verileri her zaman buradan okur (çevrimdışı çalışma). Yazma yapan
/// her DAO, işlem sonunda [notify] çağırır; [watch] ile açılan akışlar ilgili
/// tablo değiştiğinde sorguyu yeniden çalıştırır.
class AppDatabase {
  AppDatabase._(this.db);

  final Database db;
  final StreamController<Set<String>> _changes = StreamController<Set<String>>.broadcast();

  static const int schemaVersion = 1;
  static const String fileName = 'bul_getir.db';

  /// Veritabanını açar. Testlerde [factory] olarak `databaseFactoryFfi` ve
  /// [path] olarak `inMemoryDatabasePath` verilebilir.
  static Future<AppDatabase> open({String? path, DatabaseFactory? factory}) async {
    final f = factory ?? databaseFactory;
    final dbPath = path ?? p.join(await f.getDatabasesPath(), fileName);
    final db = await f.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) => _createSchema(db),
        onUpgrade: (db, from, to) async {
          // İleriki şema sürümleri için göç adımları buraya eklenir.
        },
      ),
    );
    return AppDatabase._(db);
  }

  static Future<void> _createSchema(Database db) async {
    final batch = db.batch();
    batch.execute('''
      CREATE TABLE ${Tables.items} (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        title TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        category TEXT NOT NULL,
        event_date INTEGER NOT NULL,
        location_name TEXT NOT NULL DEFAULT '',
        lat REAL,
        lng REAL,
        photo_url TEXT,
        local_photo_path TEXT,
        status TEXT NOT NULL DEFAULT 'open',
        owner_id TEXT NOT NULL,
        owner_name TEXT NOT NULL DEFAULT '',
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'pending',
        is_deleted INTEGER NOT NULL DEFAULT 0,
        is_draft INTEGER NOT NULL DEFAULT 0
      )''');
    batch.execute('CREATE INDEX idx_items_type ON ${Tables.items}(type, status, event_date DESC)');
    batch.execute('CREATE INDEX idx_items_owner ON ${Tables.items}(owner_id)');
    batch.execute('CREATE INDEX idx_items_sync ON ${Tables.items}(sync_status)');

    batch.execute('''
      CREATE TABLE ${Tables.users} (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL DEFAULT '',
        email TEXT NOT NULL DEFAULT '',
        photo_url TEXT,
        updated_at INTEGER
      )''');

    batch.execute('''
      CREATE TABLE ${Tables.categories} (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        sort_order INTEGER NOT NULL
      )''');

    batch.execute('''
      CREATE TABLE ${Tables.favorites} (
        user_id TEXT NOT NULL,
        item_id TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        PRIMARY KEY (user_id, item_id)
      )''');

    batch.execute('''
      CREATE TABLE ${Tables.conversations} (
        id TEXT PRIMARY KEY,
        subject_id TEXT NOT NULL,
        subject_type TEXT NOT NULL DEFAULT 'item',
        subject_title TEXT NOT NULL DEFAULT '',
        other_user_id TEXT NOT NULL,
        other_user_name TEXT NOT NULL DEFAULT '',
        last_message TEXT NOT NULL DEFAULT '',
        last_message_at INTEGER,
        last_sender_id TEXT,
        unread_count INTEGER NOT NULL DEFAULT 0
      )''');

    batch.execute('''
      CREATE TABLE ${Tables.messages} (
        id TEXT PRIMARY KEY,
        conversation_id TEXT NOT NULL,
        sender_id TEXT NOT NULL,
        text TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'synced'
      )''');
    batch.execute('CREATE INDEX idx_messages_conv ON ${Tables.messages}(conversation_id, created_at)');

    batch.execute('''
      CREATE TABLE ${Tables.notifications} (
        id TEXT PRIMARY KEY,
        kind TEXT NOT NULL,
        title TEXT NOT NULL,
        body TEXT NOT NULL DEFAULT '',
        created_at INTEGER NOT NULL,
        item_id TEXT,
        related_item_id TEXT,
        conversation_id TEXT,
        tag_id TEXT,
        sender_id TEXT,
        is_read INTEGER NOT NULL DEFAULT 0
      )''');

    batch.execute('''
      CREATE TABLE ${Tables.tags} (
        id TEXT PRIMARY KEY,
        owner_id TEXT NOT NULL,
        owner_name TEXT NOT NULL DEFAULT '',
        label TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        category TEXT NOT NULL DEFAULT 'other',
        created_at INTEGER NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        sync_status TEXT NOT NULL DEFAULT 'pending',
        is_deleted INTEGER NOT NULL DEFAULT 0
      )''');

    batch.execute('''
      CREATE TABLE ${Tables.settings} (
        key TEXT PRIMARY KEY,
        value TEXT
      )''');

    batch.execute('''
      CREATE TABLE ${Tables.searchHistory} (
        query TEXT PRIMARY KEY,
        used_at INTEGER NOT NULL
      )''');

    for (var i = 0; i < Category.all.length; i++) {
      final c = Category.all[i];
      batch.insert(Tables.categories, {'id': c.id, 'name': c.name, 'sort_order': i});
    }
    await batch.commit(noResult: true);
  }

  /// Değişen tabloları dinleyicilere bildirir.
  void notify(Set<String> tables) {
    if (!_changes.isClosed) _changes.add(tables);
  }

  Stream<Set<String>> get changes => _changes.stream;

  /// [query] sonucunu hemen yayınlar; [tables] içinden biri değiştikçe
  /// sorguyu yeniden çalıştırıp yeni sonucu yayınlar.
  Stream<T> watch<T>(Set<String> tables, Future<T> Function() query) {
    late StreamController<T> controller;
    StreamSubscription<Set<String>>? sub;
    var running = false;
    var dirty = false;

    Future<void> run() async {
      if (running) {
        dirty = true;
        return;
      }
      running = true;
      try {
        do {
          dirty = false;
          final result = await query();
          if (!controller.isClosed) controller.add(result);
        } while (dirty);
      } catch (e, st) {
        if (!controller.isClosed) controller.addError(e, st);
      } finally {
        running = false;
      }
    }

    controller = StreamController<T>(
      onListen: () {
        run();
        sub = changes.where((t) => t.any(tables.contains)).listen((_) => run());
      },
      onCancel: () => sub?.cancel(),
    );
    return controller.stream;
  }

  // ------------------------------------------------------------- Ayarlar

  Future<String?> getSetting(String key) async {
    final rows = await db.query(Tables.settings, where: 'key = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? null : rows.first['value'] as String?;
  }

  Future<void> setSetting(String key, String? value) async {
    await db.insert(Tables.settings, {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
    notify({Tables.settings});
  }

  /// Oturum kapatılınca kullanıcıya ait yerel veriler silinir. İlanlar
  /// (herkese açık önbellek) ve kategoriler korunur; bekleyen/taslak ilanlar silinir.
  Future<void> clearUserData() async {
    await db.transaction((txn) async {
      await txn.delete(Tables.users);
      await txn.delete(Tables.favorites);
      await txn.delete(Tables.conversations);
      await txn.delete(Tables.messages);
      await txn.delete(Tables.notifications);
      await txn.delete(Tables.tags);
      await txn.delete(Tables.searchHistory);
      await txn.delete(Tables.items, where: "is_draft = 1 OR sync_status != 'synced'");
      await txn.delete(Tables.settings, where: "key LIKE 'sync.%' OR key LIKE 'user.%'");
    });
    notify({
      Tables.users, Tables.favorites, Tables.conversations, Tables.messages,
      Tables.notifications, Tables.tags, Tables.searchHistory, Tables.items, Tables.settings,
    });
  }

  Future<void> close() async {
    await _changes.close();
    await db.close();
  }
}
