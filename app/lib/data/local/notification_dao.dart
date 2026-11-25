import 'package:sqflite/sqflite.dart';

import '../models/app_notification.dart';
import 'app_database.dart';

/// `notifications` tablosu (uygulama içi bildirim merkezi).
class NotificationDao {
  NotificationDao(this._database);

  final AppDatabase _database;
  Database get _db => _database.db;

  /// Aynı id'li kayıt yoksa ekler. Eklendiyse `true`.
  Future<bool> insertIfAbsent(AppNotification n) async {
    final inserted = await _db.transaction((txn) async {
      final existing =
          await txn.query(Tables.notifications, columns: ['id'], where: 'id = ?', whereArgs: [n.id], limit: 1);
      if (existing.isNotEmpty) return false;
      await txn.insert(Tables.notifications, n.toDb());
      return true;
    });
    if (inserted) _database.notify({Tables.notifications});
    return inserted;
  }

  Future<AppNotification?> getById(String id) async {
    final rows = await _db.query(Tables.notifications, where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : AppNotification.fromDb(rows.first);
  }

  /// Bildirimler, yeniden eskiye.
  Future<List<AppNotification>> all({int limit = 200}) async {
    final rows = await _db.query(Tables.notifications, orderBy: 'created_at DESC, id ASC', limit: limit);
    return rows.map(AppNotification.fromDb).toList();
  }

  Stream<List<AppNotification>> watchAll({int limit = 200}) =>
      _database.watch({Tables.notifications}, () => all(limit: limit));

  /// Okunmamış bildirim sayısı. [excludeMessages] ise mesaj bildirimleri
  /// sayılmaz (sekme rozetinde mesajlar sohbetlerden ayrıca sayıldığı için).
  Future<int> unreadCount({bool excludeMessages = false}) async {
    final r = await _db.rawQuery(
        'SELECT COUNT(*) AS c FROM ${Tables.notifications} WHERE is_read = 0'
        '${excludeMessages ? " AND kind != 'message'" : ''}');
    return (r.first['c'] as num?)?.toInt() ?? 0;
  }

  Stream<int> watchUnreadCount({bool excludeMessages = false}) => _database.watch(
      {Tables.notifications}, () => unreadCount(excludeMessages: excludeMessages));

  /// Okundu işaretler. Durum değiştiyse `true`.
  Future<bool> markRead(String id) async {
    final n = await _db.update(Tables.notifications, {'is_read': 1},
        where: 'id = ? AND is_read = 0', whereArgs: [id]);
    if (n > 0) _database.notify({Tables.notifications});
    return n > 0;
  }

  /// Tümünü okundu işaretler; durumu değişen kayıtların id'lerini döndürür.
  Future<List<String>> markAllRead() async {
    final ids = await _db.transaction((txn) async {
      final rows = await txn.query(Tables.notifications, columns: ['id'], where: 'is_read = 0');
      if (rows.isEmpty) return const <String>[];
      await txn.update(Tables.notifications, {'is_read': 1}, where: 'is_read = 0');
      return rows.map((r) => r['id'] as String).toList();
    });
    if (ids.isNotEmpty) _database.notify({Tables.notifications});
    return ids;
  }

  /// Bir sohbete ait mesaj bildirimlerini okundu işaretler (sohbet açılınca).
  Future<void> markConversationRead(String conversationId) async {
    final n = await _db.update(Tables.notifications, {'is_read': 1},
        where: "conversation_id = ? AND kind = 'message' AND is_read = 0", whereArgs: [conversationId]);
    if (n > 0) _database.notify({Tables.notifications});
  }

  Future<void> delete(String id) async {
    final n = await _db.delete(Tables.notifications, where: 'id = ?', whereArgs: [id]);
    if (n > 0) _database.notify({Tables.notifications});
  }
}
