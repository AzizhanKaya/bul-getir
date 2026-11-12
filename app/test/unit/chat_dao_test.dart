import 'package:bul_getir/data/local/app_database.dart';
import 'package:bul_getir/data/local/chat_dao.dart';
import 'package:bul_getir/data/models/chat_message.dart';
import 'package:bul_getir/data/models/conversation.dart';
import 'package:bul_getir/data/models/item.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const me = 'me';

Conversation _conv(String id, {DateTime? at, int unread = 0, String other = 'u2', String last = ''}) => Conversation(
      id: id,
      subjectId: 'item_$id',
      subjectType: 'item',
      subjectTitle: 'Siyah cüzdan',
      participants: [me, other],
      participantNames: {me: 'Ben', other: 'Ayşe Yılmaz'},
      lastMessage: last,
      lastMessageAt: at,
      lastSenderId: at == null ? null : other,
      unread: {me: unread, other: 0},
    );

ChatMessage _msg(String id, {String cid = 'c1', DateTime? at, SyncStatus sync = SyncStatus.synced, String sender = me}) =>
    ChatMessage(
      id: id,
      conversationId: cid,
      senderId: sender,
      text: 'mesaj $id',
      createdAt: at ?? DateTime(2026, 12, 10, 12),
      syncStatus: sync,
    );

void main() {
  late AppDatabase db;
  late ChatDao dao;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    db = await AppDatabase.open(path: inMemoryDatabasePath, factory: databaseFactoryFfi);
    dao = ChatDao(db);
  });

  tearDown(() => db.close());

  test('sohbet kullanıcının bakış açısıyla saklanır', () async {
    await dao.upsertConversation(_conv('c1', at: DateTime(2026, 12, 10), unread: 2), me);
    final c = await dao.getConversation('c1', me);
    expect(c, isNotNull);
    expect(c!.otherUserId(me), 'u2');
    expect(c.otherUserName(me), 'Ayşe Yılmaz');
    expect(c.unreadFor(me), 2);
    expect(c.subjectTitle, 'Siyah cüzdan');
  });

  test('sohbet listesi son mesaja göre azalan, mesajsız sohbetler gizli', () async {
    await dao.upsertConversations([
      _conv('eski', at: DateTime(2026, 12, 1)),
      _conv('yeni', at: DateTime(2026, 12, 12)),
      _conv('bos'),
      _conv('orta', at: DateTime(2026, 12, 5)),
    ], me);
    final list = await dao.conversations(me);
    expect(list.map((c) => c.id), ['yeni', 'orta', 'eski']);
    expect(await dao.getConversation('bos', me), isNotNull);
  });

  test('okunmamış toplamı ve sıfırlama', () async {
    await dao.upsertConversations([
      _conv('a', at: DateTime(2026, 12, 1), unread: 2),
      _conv('b', at: DateTime(2026, 12, 2), unread: 3),
    ], me);
    expect(await dao.unreadTotal(), 5);
    await dao.setUnread('a', 0);
    expect(await dao.unreadTotal(), 3);
  });

  test('son mesaj yerelde güncellenir', () async {
    await dao.upsertConversation(_conv('c1'), me);
    final at = DateTime(2026, 12, 14, 9, 41);
    await dao.setLastMessage('c1', text: 'Merhaba', at: at, senderId: me);
    final c = (await dao.conversations(me)).single;
    expect(c.lastMessage, 'Merhaba');
    expect(c.lastMessageAt, at);
    expect(c.lastSenderId, me);
  });

  test('mesajlar sohbete göre eskiden yeniye listelenir', () async {
    await dao.insertMessage(_msg('2', at: DateTime(2026, 12, 10, 13)));
    await dao.insertMessage(_msg('1', at: DateTime(2026, 12, 10, 12)));
    await dao.insertMessage(_msg('3', at: DateTime(2026, 12, 10, 14)));
    await dao.insertMessage(_msg('x', cid: 'c2'));
    expect((await dao.messages('c1')).map((m) => m.id), ['1', '2', '3']);
    expect((await dao.messages('c1', limit: 2)).map((m) => m.id), ['2', '3']);
  });

  test('sunucudan gelen mesaj bekleyen yerel kaydı eşitlenmiş yapar, diğer bekleyenler korunur', () async {
    await dao.insertMessage(_msg('1', sync: SyncStatus.pending));
    await dao.insertMessage(_msg('2', sync: SyncStatus.error, at: DateTime(2026, 12, 10, 13)));
    await dao.upsertMessagesFromServer([_msg('1'), _msg('9', sender: 'u2', at: DateTime(2026, 12, 10, 14))]);

    final list = await dao.messages('c1');
    expect(list.map((m) => m.id), ['1', '2', '9']);
    expect(list[0].syncStatus, SyncStatus.synced);
    expect(list[1].syncStatus, SyncStatus.error);
    expect((await dao.pendingMessages()).single.id, '2');
    expect(await dao.pendingMessages(includeFailed: false), isEmpty);
  });

  test('bekleyen giden mesajlar gönderene göre filtrelenir', () async {
    await dao.insertMessage(_msg('1', sync: SyncStatus.pending));
    await dao.insertMessage(_msg('2', sync: SyncStatus.pending, sender: 'u2'));
    expect((await dao.pendingMessages(senderId: me)).single.id, '1');
    await dao.setMessageStatus('1', SyncStatus.synced);
    expect(await dao.pendingMessages(senderId: me), isEmpty);
  });

  test('mesaj akışı yeni mesajda yeniden yayınlar', () async {
    final expectation = expectLater(dao.watchMessages('c1').map((l) => l.length), emitsInOrder([0, 1]));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await dao.insertMessage(_msg('1'));
    await expectation;
  });

  test('okunmamış akışı sohbet değişince güncellenir', () async {
    final expectation = expectLater(dao.watchUnreadTotal(), emitsInOrder([0, 4]));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await dao.upsertConversation(_conv('c1', at: DateTime(2026, 12, 10), unread: 4), me);
    await expectation;
  });
}
