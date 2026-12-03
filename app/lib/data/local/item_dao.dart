import 'package:sqflite/sqflite.dart';

import '../models/item.dart';
import 'app_database.dart';

/// Liste ve arama ekranlarının filtre ölçütleri.
class ItemQuery {
  const ItemQuery({
    this.type,
    this.categories = const {},
    this.text = '',
    this.from,
    this.to,
    this.status,
    this.ownerId,
    this.sort = ItemSort.newest,
    this.limit,
  });

  final ItemType? type;
  final Set<String> categories;
  final String text;

  /// Olay tarihi aralığı (dahil).
  final DateTime? from;
  final DateTime? to;

  /// `null` = tümü.
  final ItemStatus? status;
  final String? ownerId;
  final ItemSort sort;
  final int? limit;

  bool get hasFilters =>
      categories.isNotEmpty || text.trim().isNotEmpty || from != null || to != null || status != null;

  ItemQuery copyWith({
    ItemType? type,
    Set<String>? categories,
    String? text,
    DateTime? from,
    DateTime? to,
    bool clearDates = false,
    ItemStatus? status,
    bool clearStatus = false,
    String? ownerId,
    ItemSort? sort,
    int? limit,
  }) =>
      ItemQuery(
        type: type ?? this.type,
        categories: categories ?? this.categories,
        text: text ?? this.text,
        from: clearDates ? null : (from ?? this.from),
        to: clearDates ? null : (to ?? this.to),
        status: clearStatus ? null : (status ?? this.status),
        ownerId: ownerId ?? this.ownerId,
        sort: sort ?? this.sort,
        limit: limit ?? this.limit,
      );
}

enum ItemSort {
  newest('En yeni'),
  oldest('En eski'),
  eventDate('Olay tarihi');

  const ItemSort(this.label);
  final String label;
}

/// `items`, `favorites` ve `search_history` tablolarına erişim.
class ItemDao {
  ItemDao(this._database);

  final AppDatabase _database;
  Database get _db => _database.db;

  static const _visible = 'is_deleted = 0 AND is_draft = 0';

  Future<void> upsert(Item item) async {
    await _db.insert(Tables.items, item.toDb(), conflictAlgorithm: ConflictAlgorithm.replace);
    _database.notify({Tables.items});
  }

  /// Sunucudan gelen kayıtları toplu yazar. Yerelde henüz gönderilmemiş
  /// değişikliği olan kayıtların üzerine yazılmaz; sunucuda silinmiş
  /// (`isDeleted`) kayıtlar yerelden kaldırılır.
  ///
  /// Yerel fotoğraf yolu yalnızca sunucudaki fotoğraf adresi yerel kayıttakiyle
  /// aynıysa korunur. Fotoğraf başka bir cihazdan değiştirildiyse/kaldırıldıysa
  /// ya da ilan silindiyse yol temizlenir ve artık kullanılmayan dosyalar
  /// `stalePhotoPaths` ile döner; çağıran bunları `LocalPhotoStore` ile siler.
  Future<({int changed, List<String> stalePhotoPaths})> upsertFromServer(List<Item> items) async {
    if (items.isEmpty) return (changed: 0, stalePhotoPaths: const <String>[]);
    var changed = 0;
    final stale = <String>[];
    await _db.transaction((txn) async {
      for (final item in items) {
        final existing = await txn.query(Tables.items,
            columns: ['sync_status', 'local_photo_path', 'photo_url'],
            where: 'id = ?', whereArgs: [item.id], limit: 1);
        final row = existing.isEmpty ? null : existing.first;
        if (row != null && row['sync_status'] != SyncStatus.synced.value) continue;
        final localPhoto = row?['local_photo_path'] as String?;
        final hasLocalPhoto = localPhoto != null && localPhoto.isNotEmpty;
        if (item.isDeleted) {
          final removed = await txn.delete(Tables.items, where: 'id = ?', whereArgs: [item.id]);
          if (removed > 0 && hasLocalPhoto) stale.add(localPhoto);
          changed += removed;
          continue;
        }
        final samePhoto = ((row?['photo_url'] as String?) ?? '') == (item.photoUrl ?? '');
        final keepLocal = hasLocalPhoto && samePhoto;
        if (hasLocalPhoto && !keepLocal) stale.add(localPhoto);
        await txn.insert(
          Tables.items,
          item.copyWith(syncStatus: SyncStatus.synced).toDb()
            ..['local_photo_path'] = keepLocal ? localPhoto : null,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        changed++;
      }
    });
    if (changed > 0) _database.notify({Tables.items});
    return (changed: changed, stalePhotoPaths: stale);
  }

  Future<Item?> getById(String id) async {
    final rows = await _db.query(Tables.items, where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : Item.fromDb(rows.first);
  }

  Future<List<Item>> query(ItemQuery q) async {
    final where = <String>[_visible];
    final args = <Object?>[];
    if (q.type != null) {
      where.add('type = ?');
      args.add(q.type!.value);
    }
    if (q.categories.isNotEmpty) {
      where.add('category IN (${List.filled(q.categories.length, '?').join(',')})');
      args.addAll(q.categories);
    }
    if (q.status != null) {
      where.add('status = ?');
      args.add(q.status!.value);
    }
    if (q.ownerId != null) {
      where.add('owner_id = ?');
      args.add(q.ownerId);
    }
    if (q.from != null) {
      final start = DateTime(q.from!.year, q.from!.month, q.from!.day);
      where.add('event_date >= ?');
      args.add(start.millisecondsSinceEpoch);
    }
    if (q.to != null) {
      final end = DateTime(q.to!.year, q.to!.month, q.to!.day).add(const Duration(days: 1));
      where.add('event_date < ?');
      args.add(end.millisecondsSinceEpoch);
    }
    final orderBy = switch (q.sort) {
      ItemSort.newest => 'created_at DESC',
      ItemSort.oldest => 'created_at ASC',
      ItemSort.eventDate => 'event_date DESC, created_at DESC',
    };
    final rows = await _db.query(Tables.items,
        where: where.join(' AND '), whereArgs: args, orderBy: orderBy);
    var items = rows.map(Item.fromDb).toList();

    // Metin araması Dart tarafında yapılır: Türkçe karakterleri sadeleştirerek
    // "kulaklik" araması "Kulaklık" başlığını da bulur.
    final text = q.text.trim();
    if (text.isNotEmpty) {
      final terms = Item.keywordsFor(text);
      if (terms.isNotEmpty) {
        items = items.where((it) {
          final hay = Item.normalize('${it.title} ${it.description} ${it.locationName}');
          return terms.every(hay.contains);
        }).toList();
      }
    }
    if (q.limit != null && items.length > q.limit!) items = items.sublist(0, q.limit);
    return items;
  }

  Stream<List<Item>> watch(ItemQuery q) =>
      _database.watch({Tables.items}, () => query(q));

  Stream<Item?> watchById(String id) =>
      _database.watch({Tables.items}, () => getById(id));

  Future<List<Item>> drafts(String ownerId) async {
    final rows = await _db.query(Tables.items,
        where: 'is_draft = 1 AND owner_id = ?', whereArgs: [ownerId], orderBy: 'updated_at DESC');
    return rows.map(Item.fromDb).toList();
  }

  Stream<List<Item>> watchDrafts(String ownerId) =>
      _database.watch({Tables.items}, () => drafts(ownerId));

  /// Sunucuya gönderilmeyi bekleyen (taslak olmayan) kayıtlar.
  Future<List<Item>> pending() async {
    final rows = await _db.query(Tables.items,
        where: "is_draft = 0 AND sync_status != 'synced'", orderBy: 'updated_at ASC');
    return rows.map(Item.fromDb).toList();
  }

  Stream<int> watchPendingCount() => _database.watch({Tables.items}, () async {
        final r = await _db.rawQuery(
            "SELECT COUNT(*) AS c FROM ${Tables.items} WHERE is_draft = 0 AND sync_status != 'synced'");
        return (r.first['c'] as int?) ?? 0;
      });

  Future<void> setSyncStatus(String id, SyncStatus status, {String? photoUrl}) async {
    await _db.update(
      Tables.items,
      {'sync_status': status.value, 'photo_url': ?photoUrl},
      where: 'id = ?',
      whereArgs: [id],
    );
    _database.notify({Tables.items});
  }

  Future<void> hardDelete(String id) async {
    await _db.delete(Tables.items, where: 'id = ?', whereArgs: [id]);
    await _db.delete(Tables.favorites, where: 'item_id = ?', whereArgs: [id]);
    _database.notify({Tables.items, Tables.favorites});
  }

  /// Belirli bir türdeki açık ilanlar (eşleştirme adayları).
  Future<List<Item>> openItemsOfType(ItemType type) async {
    final rows = await _db.query(Tables.items,
        where: "$_visible AND type = ? AND status = 'open'", whereArgs: [type.value]);
    return rows.map(Item.fromDb).toList();
  }

  // ----------------------------------------------------------- Favoriler

  Future<bool> isFavorite(String userId, String itemId) async {
    final r = await _db.query(Tables.favorites,
        where: 'user_id = ? AND item_id = ?', whereArgs: [userId, itemId], limit: 1);
    return r.isNotEmpty;
  }

  Stream<bool> watchIsFavorite(String userId, String itemId) =>
      _database.watch({Tables.favorites}, () => isFavorite(userId, itemId));

  Future<bool> toggleFavorite(String userId, String itemId) async {
    final fav = await isFavorite(userId, itemId);
    if (fav) {
      await _db.delete(Tables.favorites,
          where: 'user_id = ? AND item_id = ?', whereArgs: [userId, itemId]);
    } else {
      await _db.insert(Tables.favorites, {
        'user_id': userId,
        'item_id': itemId,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    _database.notify({Tables.favorites});
    return !fav;
  }

  Future<List<Item>> favorites(String userId) async {
    final rows = await _db.rawQuery('''
      SELECT i.* FROM ${Tables.items} i
      JOIN ${Tables.favorites} f ON f.item_id = i.id
      WHERE f.user_id = ? AND i.is_deleted = 0
      ORDER BY f.created_at DESC''', [userId]);
    return rows.map(Item.fromDb).toList();
  }

  Stream<List<Item>> watchFavorites(String userId) =>
      _database.watch({Tables.items, Tables.favorites}, () => favorites(userId));

  // ------------------------------------------------------ Arama geçmişi

  Future<void> addSearch(String query) async {
    final q = query.trim();
    if (q.length < 2) return;
    await _db.insert(Tables.searchHistory,
        {'query': q, 'used_at': DateTime.now().millisecondsSinceEpoch},
        conflictAlgorithm: ConflictAlgorithm.replace);
    // En fazla 10 kayıt tutulur.
    await _db.execute('''
      DELETE FROM ${Tables.searchHistory} WHERE query NOT IN (
        SELECT query FROM ${Tables.searchHistory} ORDER BY used_at DESC, rowid DESC LIMIT 10)''');
    _database.notify({Tables.searchHistory});
  }

  Future<List<String>> recentSearches() async {
    final rows = await _db.query(Tables.searchHistory, orderBy: 'used_at DESC, rowid DESC', limit: 10);
    return rows.map((r) => r['query'] as String).toList();
  }

  Stream<List<String>> watchRecentSearches() =>
      _database.watch({Tables.searchHistory}, recentSearches);

  Future<void> clearSearches() async {
    await _db.delete(Tables.searchHistory);
    _database.notify({Tables.searchHistory});
  }
}
