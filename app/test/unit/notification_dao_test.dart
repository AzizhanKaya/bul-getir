import 'package:bul_getir/data/local/app_database.dart';
import 'package:bul_getir/data/local/notification_dao.dart';
import 'package:bul_getir/data/models/app_notification.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

AppNotification _n(String id,
        {DateTime? at, NotificationKind kind = NotificationKind.match, String? conversationId, bool read = false}) =>
    AppNotification(
      id: id,
      kind: kind,
      title: 'Başlık $id',
      body: 'Gövde',
      createdAt: at ?? DateTime(2026, 12, 10, 12),
      conversationId: conversationId,
      isRead: read,
    );

void main() {
  late AppDatabase db;
  late NotificationDao dao;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    db = await AppDatabase.open(path: inMemoryDatabasePath, factory: databaseFactoryFfi);
    dao = NotificationDao(db);
  });

  tearDown(() => db.close());

  test('aynı id ikinci kez eklenmez', () async {
    expect(await dao.insertIfAbsent(_n('a')), isTrue);
    expect(await dao.insertIfAbsent(_n('a')), isFalse);
    expect((await dao.all()).length, 1);
  });

  test('liste yeniden eskiye sıralanır', () async {
    await dao.insertIfAbsent(_n('eski', at: DateTime(2026, 12, 1)));
    await dao.insertIfAbsent(_n('yeni', at: DateTime(2026, 12, 12)));
    await dao.insertIfAbsent(_n('orta', at: DateTime(2026, 12, 5)));
    expect((await dao.all()).map((n) => n.id), ['yeni', 'orta', 'eski']);
  });

  test('okunmamış sayısı, okundu ve tümünü okundu say', () async {
    await dao.insertIfAbsent(_n('a'));
    await dao.insertIfAbsent(_n('b'));
    await dao.insertIfAbsent(_n('c', read: true));
    expect(await dao.unreadCount(), 2);

    expect(await dao.markRead('a'), isTrue);
    expect(await dao.markRead('a'), isFalse);
    expect(await dao.unreadCount(), 1);
    expect((await dao.getById('a'))?.isRead, isTrue);

    expect(await dao.markAllRead(), ['b']);
    expect(await dao.unreadCount(), 0);
    expect(await dao.markAllRead(), isEmpty);
  });

  test('sohbet açılınca o sohbetin mesaj bildirimleri okunur', () async {
    await dao.insertIfAbsent(_n('m1', kind: NotificationKind.message, conversationId: 'c1'));
    await dao.insertIfAbsent(_n('m2', kind: NotificationKind.message, conversationId: 'c2'));
    await dao.insertIfAbsent(_n('t1', kind: NotificationKind.tagScan, conversationId: 'c1'));
    await dao.markConversationRead('c1');
    expect((await dao.getById('m1'))?.isRead, isTrue);
    expect((await dao.getById('m2'))?.isRead, isFalse);
    expect((await dao.getById('t1'))?.isRead, isFalse);
  });

  test('silme', () async {
    await dao.insertIfAbsent(_n('a'));
    await dao.delete('a');
    expect(await dao.getById('a'), isNull);
    expect(await dao.unreadCount(), 0);
  });

  test('okunmamış akışı ekleme ve okumada yayınlar', () async {
    final expectation = expectLater(dao.watchUnreadCount(), emitsInOrder([0, 1, 0]));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await dao.insertIfAbsent(_n('a'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await dao.markRead('a');
    await expectation;
  });

  test('sekme rozeti için mesaj bildirimleri hariç sayılabilir', () async {
    await dao.insertIfAbsent(_n('m1'));
    await dao.insertIfAbsent(_n('msg', kind: NotificationKind.message, conversationId: 'c1'));
    expect(await dao.unreadCount(), 2);
    expect(await dao.unreadCount(excludeMessages: true), 1);
  });
}
