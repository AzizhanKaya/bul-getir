import 'dart:async';

import 'package:bul_getir/core/theme/app_theme.dart';
import 'package:bul_getir/core/widgets/app_icons.dart';
import 'package:bul_getir/core/widgets/grouped.dart' show trUpper;
import 'package:bul_getir/data/models/chat_message.dart';
import 'package:bul_getir/data/models/conversation.dart';
import 'package:bul_getir/data/models/item.dart';
import 'package:bul_getir/data/repositories/chat_repository.dart';
import 'package:bul_getir/features/chat/chat_screen.dart';
import 'package:bul_getir/features/chat/conversations_screen.dart';
import 'package:bul_getir/features/chat/widgets/chat_day.dart';
import 'package:bul_getir/features/chat/widgets/conversation_tile.dart';
import 'package:bul_getir/features/chat/widgets/message_bubble.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator, CupertinoTextField;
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

    test('Türkçe büyük harf (bildirim gün başlıkları)', () {
      expect(trUpper('3 Nisan'), '3 NİSAN');
      expect(trUpper('Dün'), 'DÜN');
      expect(trUpper('Aralık'), 'ARALIK');
    });

    testWidgets('ayraç gün ve saati gösterir', (tester) async {
      await tester.pumpWidget(_wrap(DaySeparator(date: DateTime(2026, 12, 13, 17, 56), now: now)));
      expect(find.textContaining('Dün', findRichText: true), findsOneWidget);
      expect(find.textContaining('17:56', findRichText: true), findsOneWidget);
    });

    test('15 dakikalık aradan sonra yeni zaman ayracı', () {
      final a = DateTime(2026, 12, 14, 9, 0);
      expect(startsTimeSection(null, a), isTrue);
      expect(startsTimeSection(a, a.add(const Duration(minutes: 14))), isFalse);
      expect(startsTimeSection(a, a.add(const Duration(minutes: 15))), isTrue);
      expect(startsTimeSection(DateTime(2026, 12, 13, 23, 59), DateTime(2026, 12, 14, 0, 1)), isTrue);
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
    Finder bubbleBox() => find
        .ancestor(of: find.text('Cüzdan bende, kütüphane girişinde buluşalım mı?'), matching: find.byType(Container))
        .first;

    testWidgets('benim mesajım vurgu renginde ve beyaz yazılı', (tester) async {
      await tester.pumpWidget(_wrap(MessageBubble(message: _msg('1'), isMine: true)));
      final deco = tester.widget<Container>(bubbleBox()).decoration! as BoxDecoration;
      expect(deco.color, AppPalette.light.tint);
      final radius = deco.borderRadius! as BorderRadius;
      expect(radius.bottomRight.x, MessageBubble.tailRadius);
      expect(radius.bottomLeft.x, MessageBubble.radius);
      final text = tester.widget<Text>(find.text('Cüzdan bende, kütüphane girişinde buluşalım mı?'));
      expect(text.style?.color, AppPalette.light.onTint);
      // Saat balonun altında değil, zaman ayracında gösterilir.
      expect(find.text('09:41'), findsNothing);
    });

    testWidgets('karşı tarafın mesajı gri (açık ve koyu)', (tester) async {
      await tester.pumpWidget(_wrap(MessageBubble(message: _msg('1', sender: 'u2'), isMine: false)));
      var deco = tester.widget<Container>(bubbleBox()).decoration! as BoxDecoration;
      expect(deco.color, const Color(0xFFE9E9EB));
      expect((deco.borderRadius! as BorderRadius).bottomLeft.x, MessageBubble.tailRadius);

      await tester.pumpWidget(
          _wrap(MessageBubble(message: _msg('1', sender: 'u2'), isMine: false), theme: AppTheme.dark()));
      await tester.pumpAndSettle();
      deco = tester.widget<Container>(bubbleBox()).decoration! as BoxDecoration;
      expect(deco.color, const Color(0xFF26262A));
      final text = tester.widget<Text>(find.text('Cüzdan bende, kütüphane girişinde buluşalım mı?'));
      expect(text.style?.color, AppPalette.dark.label);
    });

    testWidgets('grup içindeki balon: köşeler yuvarlak, 2 pt aralık', (tester) async {
      await tester.pumpWidget(_wrap(MessageBubble(message: _msg('1'), isMine: true, tail: false)));
      final deco = tester.widget<Container>(bubbleBox()).decoration! as BoxDecoration;
      expect((deco.borderRadius! as BorderRadius).bottomRight.x, MessageBubble.radius);
      final pad = tester.widget<Padding>(find
          .ancestor(of: find.byType(Column), matching: find.byType(Padding))
          .first);
      expect(pad.padding, const EdgeInsets.only(bottom: MessageBubble.runGap));
    });

    testWidgets('son mesajım gönderilirken "Gönderiliyor…"', (tester) async {
      await tester.pumpWidget(_wrap(
          MessageBubble(message: _msg('1', sync: SyncStatus.pending), isMine: true, showStatus: true)));
      expect(find.text('Gönderiliyor…'), findsOneWidget);
      await tester.pumpWidget(_wrap(MessageBubble(message: _msg('1', sync: SyncStatus.pending), isMine: true)));
      expect(find.text('Gönderiliyor…'), findsNothing);
    });

    testWidgets('gönderilemeyen mesaj tekrar denenebilir', (tester) async {
      var retried = 0;
      await tester.pumpWidget(_wrap(MessageBubble(
        message: _msg('1', sync: SyncStatus.error),
        isMine: true,
        onRetry: () => retried++,
      )));
      expect(find.text('Gönderilemedi · Tekrar deneyin'), findsOneWidget);
      await tester.tap(find.text('Gönderilemedi · Tekrar deneyin'));
      expect(retried, 1);
      final target = find.ancestor(of: find.text('Gönderilemedi · Tekrar deneyin'), matching: find.byType(GestureDetector));
      expect(tester.getSize(target.first).height, greaterThanOrEqualTo(44));
      final label = tester.widget<Text>(find.text('Gönderilemedi · Tekrar deneyin'));
      expect(label.style?.color, AppPalette.light.danger);
    });
  });

  group('sohbet satırı', () {
    final now = DateTime(2026, 12, 14, 12);

    testWidgets('okunmamış noktası, konu ve saat', (tester) async {
      await tester.pumpWidget(_wrap(ConversationTile(conversation: _conv('c1', unread: 3), me: 'me', now: now)));
      expect(find.text('Ayşe Yılmaz'), findsOneWidget);
      expect(find.text('Siyah deri cüzdan'), findsOneWidget);
      expect(find.text('09:41'), findsOneWidget);
      expect(find.byType(UnreadDot), findsOneWidget);
      // Türü bilinmeyen ilan: arşiv kutusu ikonu.
      expect(find.byIcon(AppIcons.listing), findsOneWidget);
      expect(find.byIcon(AppIcons.forward), findsOneWidget);
    });

    testWidgets('ilan türü biliniyorsa Kayıp/Bulundu ikonu', (tester) async {
      await tester.pumpWidget(_wrap(
          ConversationTile(conversation: _conv('c1'), me: 'me', now: now, itemType: ItemType.found)));
      expect(find.byIcon(AppIcons.found), findsOneWidget);
      await tester.pumpWidget(_wrap(
          ConversationTile(conversation: _conv('c1'), me: 'me', now: now, itemType: ItemType.lost)));
      expect(find.byIcon(AppIcons.lost), findsOneWidget);
    });

    testWidgets('son mesaj benimse "Siz:" öneki, QR etiket ikonu', (tester) async {
      await tester.pumpWidget(_wrap(ConversationTile(
          conversation: _conv('c1', sender: 'me', type: 'tag', at: DateTime(2026, 12, 13, 18)), me: 'me', now: now)));
      expect(find.textContaining('Siz: ', findRichText: true), findsOneWidget);
      expect(find.text('Dün'), findsOneWidget);
      expect(find.byIcon(AppIcons.qr), findsOneWidget);
      expect(find.byType(UnreadDot), findsNothing);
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
      expect(find.text('Henüz mesajınız yok'), findsOneWidget);
      expect(find.text('Bir ilanın ayrıntısından ilan sahibine yazabilirsiniz.'), findsOneWidget);
      expect(find.text('Mesajlar'), findsWidgets);
    });

    testWidgets('sohbetleri listeler', (tester) async {
      final controller = StreamController<List<Conversation>>();
      addTearDown(controller.close);
      await tester.pumpWidget(screen(controller.stream));
      expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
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
      expect(find.text('İlan hakkında'), findsNothing);
      expect(find.text('Siyah deri cüzdan'), findsWidgets);
      expect(find.textContaining('Bugün', findRichText: true), findsOneWidget);
      expect(find.byType(MessageBubble), findsNWidgets(2));
      expect(find.textContaining('Telefon numaranızı paylaşmadan', findRichText: true), findsOneWidget);
      expect(find.text('Gönderiliyor…'), findsOneWidget);

      Icon send() => tester.widget<Icon>(find.byIcon(AppIcons.send));
      expect(send().color, AppPalette.light.tertiaryLabel);
      await tester.tap(find.byKey(const ValueKey('send-button')));
      await tester.pump();
      expect(repo.sent, isEmpty);
      await tester.enterText(find.byType(CupertinoTextField), '  Yarın 12:00 uygun  ');
      await tester.pump();
      expect(send().color, AppPalette.light.tint);
      await tester.tap(find.byKey(const ValueKey('send-button')));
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
