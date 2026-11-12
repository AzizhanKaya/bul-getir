import 'package:sqflite/sqflite.dart';

import '../models/chat_message.dart';
import '../models/conversation.dart';
import '../models/item.dart' show SyncStatus;
import 'app_database.dart';

/// `conversations` ve `messages` tablolarına erişim.
///
/// Sohbet satırları oturum açan kullanıcının bakış açısıyla saklanır
/// (`other_user_*`, `unread_count`), bu yüzden okuma/yazma yöntemleri
/// kullanıcı id'sini (`me`) alır.
class ChatDao {
  ChatDao(this._database);

  final AppDatabase _database;
  Database get _db => _database.db;

  // ----------------------------------------------------------- Sohbetler

  Future<void> upsertConversation(Conversation c, String me) => upsertConversations([c], me);

  /// Sunucudan gelen sohbetleri yazar (aynı id varsa günceller).
  Future<void> upsertConversations(List<Conversation> list, String me) async {
    if (list.isEmpty) return;
    final batch = _db.batch();
    for (final c in list) {
      batch.insert(Tables.conversations, c.toDb(me), conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
    _database.notify({Tables.conversations});
  }

  /// Yeni açılan sohbeti ekler; sunucudan gelmiş bir kayıt varsa dokunmaz.
  Future<bool> insertConversationIfAbsent(Conversation c, String me) async {
    final inserted = await _db.transaction((txn) async {
      final existing =
          await txn.query(Tables.conversations, columns: ['id'], where: 'id = ?', whereArgs: [c.id], limit: 1);
      if (existing.isNotEmpty) return false;
      await txn.insert(Tables.conversations, c.toDb(me));
      return true;
    });
    if (inserted) _database.notify({Tables.conversations});
    return inserted;
  }

  Future<Conversation?> getConversation(String id, String me) async {
    final rows = await _db.query(Tables.conversations, where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : Conversation.fromDb(rows.first, me);
  }

  Stream<Conversation?> watchConversation(String id, String me) =>
      _database.watch({Tables.conversations}, () => getConversation(id, me));

  /// Mesajı olan sohbetler, son mesaja göre yeniden eskiye.
  /// Henüz mesaj yazılmamış (yalnızca açılmış) sohbetler listelenmez.
  Future<List<Conversation>> conversations(String me) async {
    final rows = await _db.query(Tables.conversations,
        where: 'last_message_at IS NOT NULL', orderBy: 'last_message_at DESC, id ASC');
    return rows.map((r) => Conversation.fromDb(r, me)).toList();
  }

  Stream<List<Conversation>> watchConversations(String me) =>
      _database.watch({Tables.conversations}, () => conversations(me));

  /// Son mesaj bilgisini yerelde günceller (gönderilen mesaj listede hemen görünsün).
  Future<void> setLastMessage(String id,
      {required String text, required DateTime at, required String senderId}) async {
    await _db.update(
      Tables.conversations,
      {'last_message': text, 'last_message_at': at.millisecondsSinceEpoch, 'last_sender_id': senderId},
      where: 'id = ?',
      whereArgs: [id],
    );
    _database.notify({Tables.conversations});
  }

  Future<void> setUnread(String id, int count) async {
    final n = await _db.update(Tables.conversations, {'unread_count': count},
        where: 'id = ? AND unread_count != ?', whereArgs: [id, count]);
    if (n > 0) _database.notify({Tables.conversations});
  }

  Future<int> unreadTotal() async {
    final r = await _db.rawQuery(
        'SELECT COALESCE(SUM(unread_count), 0) AS c FROM ${Tables.conversations}');
    return (r.first['c'] as num?)?.toInt() ?? 0;
  }

  Stream<int> watchUnreadTotal() => _database.watch({Tables.conversations}, unreadTotal);

  // ------------------------------------------------------------ Mesajlar

  Future<void> insertMessage(ChatMessage m) async {
    await _db.insert(Tables.messages, m.toDb(), conflictAlgorithm: ConflictAlgorithm.replace);
    _database.notify({Tables.messages});
  }

  /// Sunucudan gelen mesajları `synced` olarak yazar. Aynı id'li yerel
  /// (bekleyen) mesaj sunucudaki kayıtla değiştirilir; sunucuda henüz
  /// olmayan bekleyen mesajlar korunur.
  Future<void> upsertMessagesFromServer(List<ChatMessage> messages) async {
    if (messages.isEmpty) return;
    final batch = _db.batch();
    for (final m in messages) {
      batch.insert(
        Tables.messages,
        {...m.toDb(), 'sync_status': SyncStatus.synced.value},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
    _database.notify({Tables.messages});
  }

  Future<ChatMessage?> getMessage(String id) async {
    final rows = await _db.query(Tables.messages, where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : ChatMessage.fromDb(rows.first);
  }

  /// Bir sohbetin mesajları (eskiden yeniye). [limit] verilirse en yeni
  /// [limit] mesaj döner (yine eskiden yeniye sıralı).
  Future<List<ChatMessage>> messages(String conversationId, {int? limit}) async {
    if (limit == null) {
      final rows = await _db.query(Tables.messages,
          where: 'conversation_id = ?', whereArgs: [conversationId], orderBy: 'created_at ASC, id ASC');
      return rows.map(ChatMessage.fromDb).toList();
    }
    final rows = await _db.query(Tables.messages,
        where: 'conversation_id = ?',
        whereArgs: [conversationId],
        orderBy: 'created_at DESC, id DESC',
        limit: limit);
    return rows.reversed.map(ChatMessage.fromDb).toList();
  }

  Stream<List<ChatMessage>> watchMessages(String conversationId, {int? limit}) =>
      _database.watch({Tables.messages}, () => messages(conversationId, limit: limit));

  /// Sunucuya gönderilmemiş (bekleyen veya hata almış) giden mesajlar.
  Future<List<ChatMessage>> pendingMessages({String? senderId, bool includeFailed = true}) async {
    final where = <String>[
      includeFailed ? "sync_status != 'synced'" : "sync_status = 'pending'",
      if (senderId != null) 'sender_id = ?',
    ];
    final rows = await _db.query(Tables.messages,
        where: where.join(' AND '), whereArgs: [?senderId], orderBy: 'created_at ASC');
    return rows.map(ChatMessage.fromDb).toList();
  }

  Future<void> setMessageStatus(String id, SyncStatus status) async {
    final n = await _db.update(Tables.messages, {'sync_status': status.value},
        where: 'id = ?', whereArgs: [id]);
    if (n > 0) _database.notify({Tables.messages});
  }
}
