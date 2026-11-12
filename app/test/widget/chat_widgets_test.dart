import 'dart:async';

import 'package:bul_getir/core/theme/app_theme.dart';
import 'package:bul_getir/data/models/chat_message.dart';
import 'package:bul_getir/data/models/conversation.dart';
import 'package:bul_getir/data/models/item.dart';
import 'package:bul_getir/data/repositories/chat_repository.dart';
import 'package:bul_getir/features/chat/chat_screen.dart';
import 'package:bul_getir/features/chat/conversations_screen.dart';
import 'package:bul_getir/features/chat/widgets/chat_day.dart';
import 'package:bul_getir/features/chat/widgets/conversation_tile.dart';
import 'package:bul_getir/features/chat/widgets/message_bubble.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

Widget _wrap(Widget child, {ThemeData? theme}) => MaterialApp(
      theme: theme ?? AppTheme.light(),
      home: Scaffold(body: child),
    );

ChatMessage _msg(String id, {String sender = 'me', DateTime? at, SyncStatus sync = SyncStatus.synced}) =>
    ChatMessage(
      id: id,
      conversationId: 'c1',
      senderId: sender,
      text: 'Cüzdan bende, kütüphane girişinde buluşalım mı?',
      createdAt: at ?? DateTime(2026, 12, 14, 9, 41),
      syncStatus: sync,
    );

Conversation _conv(String id, {int unread = 0, String sender = 'u2', DateTime? at, String type = 'item'}) =>
    Conversation(
      id: id,
      subjectId: 's_$id',
      subjectType: type,
      subjectTitle: 'Siyah deri cüzdan',
      participants: const ['me', 'u2'],
      participantNames: const {'u2': 'Ayşe Yılmaz'},
      lastMessage: 'Yarın 12:00 uygun mu?',
      lastMessageAt: at ?? DateTime(2026, 12, 14, 9, 41),
      lastSenderId: sender,
      unread: {'me': unread},
    );

class _FakeChat implements ChatRepository {
  _FakeChat(this._stream);
  final Stream<List<Conversation>> _stream;

  @override
  String get currentUserId => 'me';

  @override
  Stream<List<Conversation>> watchConversations() => _stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeChatRoom implements ChatRepository {
  _FakeChatRoom(this.conversation, List<ChatMessage> initial) {
    _messages.add(initial);
  }

  final Conversation conversation;
  final _messages = StreamController<List<ChatMessage>>();
  final List<String> sent = [];
  int markReadCalls = 0;

  @override
  String? activeConversationId;

  @override
  String get currentUserId => 'me';

  @override
  Stream<Conversation?> watchConversation(String id) => Stream.value(conversation);

  @override
  Stream<List<ChatMessage>> watchMessages(String conversationId) => _messages.stream;

  void push(List<ChatMessage> list) => _messages.add(list);

  @override
  Future<Conversation?> getConversation(String id) async => conversation;

  @override
  Future<void> markRead(String conversationId) async => markReadCalls++;

  @override
  Future<void> sendMessage(String conversationId, String text) async => sent.add(text);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() => initializeDateFormatting('tr_TR'));

  group('gün başlığı', () {
    final now = DateTime(2026, 12, 14, 10);

    test('bugün, dün ve tarih', () {
      expect(chatDayLabel(DateTime(2026, 12, 14, 0, 5), now: now), 'Bugün');
      expect(chatDayLabel(DateTime(2026, 12, 13, 23, 59), now: now), 'Dün');
      expect(chatDayLabel(DateTime(2026, 4, 3), now: now), '3 Nisan');
      expect(chatDayLabel(DateTime(2025, 12, 31), now: now), '31 Aralık 2025');
    });

    test('Türkçe büyük harf', () {
      expect(upperTr('3 Nisan'), '3 NİSAN');
      expect(upperTr('Dün'), 'DÜN');
      expect(upperTr('Aralık'), 'ARALIK');
    });

    testWidgets('ayraç metni gösterir', (tester) async {
      await tester.pumpWidget(_wrap(DaySeparator(date: DateTime(2026, 12, 13), now: now)));
      expect(find.text('Dün'), findsOneWidget);
    });
  });

  test('art arda mesajlar gruplanır', () {
    final a = _msg('a', at: DateTime(2026, 12, 14, 9, 0));
    final b = _msg('b', at: DateTime(2026, 12, 14, 9, 3));
    final c = _msg('c', at: DateTime(2026, 12, 14, 9, 20));
    final d = _msg('d', sender: 'u2', at: DateTime(2026, 12, 14, 9, 21));
    expect(isGroupTail(a, b), isFalse);
    expect(isGroupTail(b, c), isTrue);
    expect(isGroupTail(c, d), isTrue);
    expect(isGroupTail(d, null), isTrue);
  });

  group('mesaj balonu', () {
    testWidgets('benim mesajım vurgu renginde, saat altta', (tester) async {
      final theme = AppTheme.light();
      await tester.pumpWidget(_wrap(MessageBubble(message: _msg('1'), isMine: true), theme: theme));
      expect(find.text('Cüzdan bende, kütüphane girişinde buluşalım mı?'), findsOneWidget);
      expect(find.text('09:41'), findsOneWidget);
      final box = tester.widget<Container>(find
          .ancestor(of: find.text('Cüzdan bende, kütüphane girişinde buluşalım mı?'), matching: find.byType(Container))
          .first);
      final deco = box.decoration! as BoxDecoration;
      expect(deco.color, theme.colorScheme.primary);
      final radius = deco.borderRadius! as BorderRadius;
      expect(radius.bottomRight.x, MessageBubble.tailRadius);
      expect(radius.bottomLeft.x, MessageBubble.radius);
    });

    testWidgets('karşı tarafın mesajı solda ve yüzey renginde', (tester) async {
      final theme = AppTheme.dark();
      await tester.pumpWidget(_wrap(MessageBubble(message: _msg('1', sender: 'u2'), isMine: false), theme: theme));
      final box = tester.widget<Container>(find
          .ancestor(of: find.text('Cüzdan bende, kütüphane girişinde buluşalım mı?'), matching: find.byType(Container))
          .first);
      final deco = box.decoration! as BoxDecoration;
      expect(deco.color, theme.colorScheme.surfaceContainerHigh);
      expect((deco.borderRadius! as BorderRadius).bottomLeft.x, MessageBubble.tailRadius);
    });

    testWidgets('grup içindeki balonda saat gösterilmez', (tester) async {
      await tester.pumpWidget(_wrap(MessageBubble(message: _msg('1'), isMine: true, tail: false)));
      expect(find.text('09:41'), findsNothing);
    });

    testWidgets('gönderilmeyi bekleyen mesajda saat simgesi', (tester) async {
      await tester.pumpWidget(_wrap(MessageBubble(message: _msg('1', sync: SyncStatus.pending), isMine: true)));
      expect(find.byIcon(Icons.schedule_rounded), findsOneWidget);
    });

    testWidgets('gönderilemeyen mesaj tekrar denenebilir', (tester) async {
      var retried = 0;
      await tester.pumpWidget(_wrap(MessageBubble(
        message: _msg('1', sync: SyncStatus.error),
        isMine: true,
        onRetry: () => retried++,
      )));
      expect(find.text('Gönderilemedi. Tekrar dene'), findsOneWidget);
      await tester.tap(find.text('Gönderilemedi. Tekrar dene'));
      expect(retried, 1);
      expect(tester.getSize(find.byType(InkWell)).height, greaterThanOrEqualTo(44));
    });
  });

  group('sohbet satırı', () {
    final now = DateTime(2026, 12, 14, 12);

    testWidgets('okunmamış rozeti ve konu', (tester) async {
      await tester.pumpWidget(_wrap(ConversationTile(conversation: _conv('c1', unread: 3), me: 'me', now: now)));
      expect(find.text('Ayşe Yılmaz'), findsOneWidget);
      expect(find.text('Siyah deri cüzdan'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('09:41'), findsOneWidget);
      expect(find.byIcon(Icons.inventory_2_outlined), findsOneWidget);
    });

    testWidgets('son mesaj benimse "Sen:" öneki, QR etiket ikonu', (tester) async {
      await tester.pumpWidget(_wrap(ConversationTile(
          conversation: _conv('c1', sender: 'me', type: 'tag', at: DateTime(2026, 12, 13, 18)), me: 'me', now: now)));
      expect(find.textContaining('Sen: ', findRichText: true), findsOneWidget);
      expect(find.text('Dün'), findsOneWidget);
      expect(find.byIcon(Icons.qr_code_2_rounded), findsOneWidget);
      expect(find.byType(UnreadCountBadge), findsNothing);
    });
  });

  group('Mesajlar ekranı', () {
    Widget screen(Stream<List<Conversation>> stream) => Provider<ChatRepository>.value(
          value: _FakeChat(stream),
          child: MaterialApp(theme: AppTheme.light(), home: const ConversationsScreen()),
        );

    testWidgets('boş durum', (tester) async {
      await tester.pumpWidget(screen(Stream.value(const [])));
      await tester.pump();
      expect(find.text('Henüz mesajın yok'), findsOneWidget);
      expect(find.text('Bir ilanın detayından ilan sahibine yazabilirsin.'), findsOneWidget);
    });

    testWidgets('sohbetleri listeler', (tester) async {
      final controller = StreamController<List<Conversation>>();
      addTearDown(controller.close);
      await tester.pumpWidget(screen(controller.stream));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      controller.add([_conv('c1', unread: 2), _conv('c2')]);
      await tester.pump();
      expect(find.byType(ConversationTile), findsNWidgets(2));
    });
  });

  group('Sohbet ekranı', () {
    testWidgets('mesajlar, gün ayracı, güvenlik notu ve gönderme', (tester) async {
      final today = DateTime.now();
      final repo = _FakeChatRoom(_conv('c1', unread: 1), [
        _msg('1', sender: 'u2', at: DateTime(today.year, today.month, today.day, 9)),
        _msg('2', at: DateTime(today.year, today.month, today.day, 9, 2), sync: SyncStatus.pending),
      ]);
      await tester.pumpWidget(Provider<ChatRepository>.value(
        value: repo,
        child: MaterialApp(theme: AppTheme.light(), home: const ChatScreen(conversationId: 'c1')),
      ));
      await tester.pumpAndSettle();

      expect(repo.activeConversationId, 'c1');
      expect(repo.markReadCalls, greaterThanOrEqualTo(1));
      expect(find.text('Ayşe Yılmaz'), findsOneWidget);
      expect(find.text('İlan hakkında'), findsOneWidget);
      expect(find.text('Bugün'), findsOneWidget);
      expect(find.byType(MessageBubble), findsNWidgets(2));
      expect(find.textContaining('Telefon numaranı paylaşmadan'), findsOneWidget);

      IconButton send() => tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.send_rounded));
      expect(send().onPressed, isNull);
      await tester.enterText(find.byType(TextField), '  Yarın 12:00 uygun  ');
      await tester.pump();
      expect(send().onPressed, isNotNull);
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pump();
      expect(repo.sent, ['Yarın 12:00 uygun']);
      expect(find.text('  Yarın 12:00 uygun  '), findsNothing);

      // Karşı taraftan yeni mesaj gelince okundu bilgisi tekrar yazılır.
      final before = repo.markReadCalls;
      repo.push([
        _msg('1', sender: 'u2', at: DateTime(today.year, today.month, today.day, 9)),
        _msg('3', sender: 'u2', at: DateTime(today.year, today.month, today.day, 9, 5)),
      ]);
      await tester.pumpAndSettle();
      expect(repo.markReadCalls, before + 1);

      await tester.pumpWidget(const SizedBox());
      expect(repo.activeConversationId, isNull);
    });
  });
}
