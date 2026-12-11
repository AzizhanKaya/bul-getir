import 'dart:async';

import 'package:bul_getir/core/theme/app_theme.dart';
import 'package:bul_getir/data/models/app_notification.dart';
import 'package:bul_getir/data/models/item.dart';
import 'package:bul_getir/data/repositories/chat_repository.dart';
import 'package:bul_getir/data/repositories/notification_repository.dart';
import 'package:bul_getir/features/matching/match_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../helpers/test_env.dart';

class _FakeChat implements ChatRepository {
  _FakeChat({this.fail = false});
  final bool fail;
  String? openedWith;

  @override
  Future<String> openConversation({
    required String subjectId,
    required String subjectType,
    required String subjectTitle,
    required String otherUserId,
    required String otherUserName,
  }) async {
    if (fail) throw StateError('çevrimdışı');
    openedWith = '$subjectType:$subjectId:$otherUserId';
    return 'c1';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeNotifications implements NotificationRepository {
  _FakeNotifications(this.items);
  final List<AppNotification> items;

  @override
  Stream<List<AppNotification>> watchAll() => Stream.value(List.of(items));

  @override
  Future<void> markRead(String id) async {
    final i = items.indexWhere((n) => n.id == id);
    if (i >= 0) items[i] = items[i].copyWith(isRead: true);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

AppNotification _match(String id, {required String mine, required String theirs}) => AppNotification(
      id: id,
      kind: NotificationKind.match,
      title: 'Eşleşme bulundu',
      body: '',
      createdAt: DateTime.now(),
      itemId: mine,
      relatedItemId: theirs,
    );

void main() {
  late TestEnv env;

  setUpAll(() => initializeDateFormatting('tr_TR'));
  setUp(() async => env = await TestEnv.create());
  tearDown(() => env.dispose());

  Future<void> pumpMatch(
    WidgetTester tester, {
    String mine = 'mine',
    String theirs = 'theirs',
    ChatRepository? chat,
    _FakeNotifications? notifications,
    ThemeMode mode = ThemeMode.light,
    bool reduceMotion = false,
  }) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/start',
      routes: [
        GoRoute(
          path: '/start',
          builder: (_, _) => Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () => context.push('/match?mine=$mine&theirs=$theirs'),
                  child: const Text('Aç'),
                ),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/match',
          builder: (_, s) => MatchScreen(
            mineId: s.uri.queryParameters['mine'] ?? '',
            theirsId: s.uri.queryParameters['theirs'] ?? '',
          ),
        ),
        GoRoute(path: '/items/:id', builder: (_, s) => Scaffold(body: Text('İlan ${s.pathParameters['id']}'))),
        GoRoute(path: '/chats/:id', builder: (_, s) => Scaffold(body: Text('Sohbet ${s.pathParameters['id']}'))),
      ],
    );
    await tester.pumpWidget(MultiProvider(
      providers: env.providers(extra: [
        Provider<ChatRepository>.value(value: chat ?? _FakeChat()),
        Provider<NotificationRepository>.value(value: notifications ?? _FakeNotifications([])),
      ]),
      child: MaterialApp.router(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: mode,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
          child: child!,
        ),
      ),
    ));
    await tester.tap(find.text('Aç'));
    await tester.pumpAndSettle();
  }

  Future<void> seedPair() async {
    await env.dao.upsert(testItem('mine', title: 'Siyah deri cüzdan', location: 'Yemekhane'));
    await env.dao.upsert(testItem('theirs',
        type: ItemType.found, owner: 'u2', ownerName: 'Mehmet Demir', title: 'Siyah cüzdan', location: 'Kantin'));
  }

  testWidgets('kayıp solda, bulundu sağda; yüzde ve gerekçeler', (tester) async {
    await seedPair();
    await pumpMatch(tester);

    expect(find.text('Eşleşme'), findsOneWidget);
    expect(find.text('Eşyanız bulunmuş olabilir'), findsOneWidget);
    expect(find.text('Sizin ilanınız'), findsOneWidget);
    expect(find.text('Mehmet Demir'), findsOneWidget);

    // Kayıp ilanı (benim) solda, bulunan ilan sağda.
    final left = tester.getCenter(find.text('Siyah deri cüzdan'));
    final right = tester.getCenter(find.text('Siyah cüzdan'));
    expect(left.dx, lessThan(right.dx));
    expect(find.text('%85'), findsOneWidget);
    expect(find.text('benzer'), findsOneWidget);

    expect(find.text('NEDEN BENZER?'), findsOneWidget);
    expect(find.text('Aynı kategori'), findsOneWidget);
    expect(find.text('Cüzdan'), findsOneWidget);
    expect(find.text('Ortak kelimeler'), findsOneWidget);
    expect(find.text('Yakın tarihler'), findsOneWidget);
    expect(find.text('Benim eşyam değil'), findsOneWidget);
  });

  testWidgets('bulan kişi için de kayıp ilanı solda durur', (tester) async {
    await env.dao.upsert(testItem('mine', type: ItemType.found, title: 'Mavi şemsiye', category: 'accessory'));
    await env.dao.upsert(testItem('theirs', owner: 'u2', title: 'Şemsiye mavi', category: 'accessory'));
    await pumpMatch(tester, mode: ThemeMode.dark, reduceMotion: true);

    final lost = tester.getCenter(find.text('Şemsiye mavi'));
    final found = tester.getCenter(find.text('Mavi şemsiye'));
    expect(lost.dx, lessThan(found.dx));
    expect(find.text('Eşyanın sahibi bu olabilir'), findsOneWidget);
    expect(find.text('Aynı eşya değil'), findsOneWidget);
  });

  testWidgets('mesaj gönder: karşı tarafın ilanı için sohbet açılır, bildirim okunur', (tester) async {
    await seedPair();
    final chat = _FakeChat();
    final notifications = _FakeNotifications([
      _match('n1', mine: 'mine', theirs: 'theirs'),
      _match('n2', mine: 'mine', theirs: 'other'),
    ]);
    await pumpMatch(tester, chat: chat, notifications: notifications);

    await tester.tap(find.text('Mesaj gönderin'));
    await tester.pumpAndSettle();
    expect(chat.openedWith, 'item:theirs:u2');
    expect(find.text('Sohbet c1'), findsOneWidget);
    expect(notifications.items.firstWhere((n) => n.id == 'n1').isRead, isTrue);
    expect(notifications.items.firstWhere((n) => n.id == 'n2').isRead, isFalse);
  });

  testWidgets('sohbet açılamazsa uyarı gösterilir', (tester) async {
    await seedPair();
    await pumpMatch(tester, chat: _FakeChat(fail: true));
    await tester.tap(find.text('Mesaj gönderin'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sohbet açılamadı'), findsOneWidget);
  });

  testWidgets('ilanı görüntüle ve benim eşyam değil', (tester) async {
    await seedPair();
    final notifications = _FakeNotifications([_match('n1', mine: 'mine', theirs: 'theirs')]);
    await pumpMatch(tester, notifications: notifications);

    await tester.tap(find.text('İlanı görüntüleyin'));
    await tester.pumpAndSettle();
    expect(find.text('İlan theirs'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Benim eşyam değil'));
    await tester.pumpAndSettle();
    expect(find.text('Aç'), findsOneWidget);
    expect(notifications.items.single.isRead, isTrue);
  });

  testWidgets('ilan yoksa boş durum gösterilir', (tester) async {
    await env.dao.upsert(testItem('mine'));
    await pumpMatch(tester, theirs: 'yok');
    expect(find.text('Eşleşme bulunamadı'), findsOneWidget);
    expect(find.text('Mesaj gönderin'), findsNothing);
  });

  testWidgets('teslim edilmiş ilanda eşleşme kapalı görünür', (tester) async {
    await env.dao.upsert(testItem('mine', title: 'Siyah cüzdan'));
    await env.dao.upsert(testItem('theirs',
        type: ItemType.found, owner: 'u2', title: 'Siyah cüzdan', status: ItemStatus.resolved));
    await pumpMatch(tester);
    expect(find.text('Bu eşleşme kapandı'), findsOneWidget);
    expect(find.text('benzer'), findsNothing, reason: 'kapalı eşleşmede yüzde gösterilmez');
    expect(find.text('Teslim edildi'), findsOneWidget);
  });
}
