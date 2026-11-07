import 'package:sqflite/sqflite.dart';

import '../models/item.dart' show SyncStatus;
import '../models/qr_tag.dart';
import 'app_database.dart';

/// `tags` tablosuna erişim (kullanıcının kendi QR etiketleri).
class TagDao {
  TagDao(this._database);

  final AppDatabase _database;
  Database get _db => _database.db;

  /// Yerel değişiklik: kaydı olduğu gibi yazar (genellikle `pending`).
  Future<void> upsert(QrTag tag) async {
    await _db.insert(Tables.tags, tag.toDb(), conflictAlgorithm: ConflictAlgorithm.replace);
    _database.notify({Tables.tags});
  }

  /// Sunucudan gelen kayıtları toplu yazar. Yerelde henüz gönderilmemiş
  /// değişikliği olan kayıtların üzerine yazılmaz; sunucuda silinmiş
  /// (`deleted: true`) kayıtlar yerelden kaldırılır. Değişen kayıt sayısını döndürür.
  Future<int> upsertFromServer(List<QrTag> tags) async {
    if (tags.isEmpty) return 0;
    var changed = 0;
    await _db.transaction((txn) async {
      for (final tag in tags) {
        final existing = await txn.query(
          Tables.tags,
          columns: ['sync_status'],
          where: 'id = ?',
          whereArgs: [tag.id],
          limit: 1,
        );
        if (existing.isNotEmpty && existing.first['sync_status'] != SyncStatus.synced.value) {
          continue;
        }
        if (tag.isDeleted) {
          changed += await txn.delete(Tables.tags, where: 'id = ?', whereArgs: [tag.id]);
          continue;
        }
        await txn.insert(
          Tables.tags,
          tag.copyWith(syncStatus: SyncStatus.synced).toDb(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        changed++;
      }
    });
    if (changed > 0) _database.notify({Tables.tags});
    return changed;
  }

  Future<QrTag?> getById(String id) async {
    final rows = await _db.query(Tables.tags, where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : QrTag.fromDb(rows.first);
  }

  /// Silinmemiş tek kayıt; silinmişse veya yoksa `null`.
  Stream<QrTag?> watchById(String id) => _database.watch({Tables.tags}, () async {
    final tag = await getById(id);
    return tag == null || tag.isDeleted ? null : tag;
  });

  /// Kullanıcının silinmemiş etiketleri, en yeni önce.
  Future<List<QrTag>> byOwner(String ownerId) async {
    final rows = await _db.query(
      Tables.tags,
      where: 'owner_id = ? AND is_deleted = 0',
      whereArgs: [ownerId],
      orderBy: 'created_at DESC, rowid DESC',
    );
    return rows.map(QrTag.fromDb).toList();
  }

  Stream<List<QrTag>> watchByOwner(String ownerId) => _database.watch({Tables.tags}, () => byOwner(ownerId));

  /// Sunucuya gönderilmeyi bekleyen kayıtlar (silinmeyi bekleyenler dahil), eskiden yeniye.
  Future<List<QrTag>> pending({String? ownerId}) async {
    final rows = await _db.query(
      Tables.tags,
      where: ownerId == null ? "sync_status != 'synced'" : "sync_status != 'synced' AND owner_id = ?",
      whereArgs: [?ownerId],
      orderBy: 'created_at ASC, rowid ASC',
    );
    return rows.map(QrTag.fromDb).toList();
  }

  Future<void> setSyncStatus(String id, SyncStatus status) async {
    final n = await _db.update(Tables.tags, {'sync_status': status.value}, where: 'id = ?', whereArgs: [id]);
    if (n > 0) _database.notify({Tables.tags});
  }

  /// [pushed] sunucuya yazıldıktan sonra çağrılır. Gönderim sürerken kayıt
  /// yerelde yeniden değiştirildiyse `synced` işaretlenmez (sonraki turda
  /// tekrar gönderilir). İşaretlendiyse `true`.
  Future<bool> markSynced(QrTag pushed) async {
    final n = await _db.update(
      Tables.tags,
      {'sync_status': SyncStatus.synced.value},
      where: 'id = ? AND label = ? AND note = ? AND category = ? AND is_active = ? AND is_deleted = ?',
      whereArgs: [
        pushed.id,
        pushed.label,
        pushed.note,
        pushed.category,
        if (pushed.isActive) 1 else 0,
        if (pushed.isDeleted) 1 else 0,
      ],
    );
    if (n > 0) _database.notify({Tables.tags});
    return n > 0;
  }

  Future<void> hardDelete(String id) async {
    final n = await _db.delete(Tables.tags, where: 'id = ?', whereArgs: [id]);
    if (n > 0) _database.notify({Tables.tags});
  }
}
