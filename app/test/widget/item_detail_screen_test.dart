import 'package:bul_getir/core/theme/app_theme.dart';
import 'package:bul_getir/data/models/item.dart';
import 'package:bul_getir/data/repositories/chat_repository.dart';
import 'package:bul_getir/data/repositories/report_repository.dart';
import 'package:bul_getir/features/items/item_detail_screen.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoDialogAction, CupertinoTextField;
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

class _FakeReports implements ReportRepository {
  _FakeReports({this.error});
  final ReportException? error;
  final List<String> sent = [];

  @override
  Future<void> reportItem({required String itemId, required String reason, String note = ''}) async {
    if (error != null) throw error!;
    sent.add('$itemId:$reason:$note');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late TestEnv env;

  setUpAll(() => initializeDateFormatting('tr_TR'));
  setUp(() async => env = await TestEnv.create());
  tearDown(() => env.dispose());

  Future<void> pumpDetail(WidgetTester tester, String id, {ChatRepository? chat, ReportRepository? reports}) async {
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
                child: TextButton(onPressed: () => context.push('/items/$id'), child: const Text('Aç')),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/items/:id',
          builder: (_, state) => ItemDetailScreen(itemId: state.pathParameters['id']!),
          routes: [
            GoRoute(path: 'edit', builder: (_, _) => const Scaffold(body: Text('Düzenleme ekranı'))),
          ],
        ),
        GoRoute(
          path: '/chats/:id',
          builder: (_, state) => Scaffold(body: Text('Sohbet ${state.pathParameters['id']}')),
        ),
        GoRoute(
          path: '/match',
          builder: (_, state) => Scaffold(
            body: Text('Eşleşme ${state.uri.queryParameters['mine']}-${state.uri.queryParameters['theirs']}'),
          ),
        ),
      ],
    );
    await tester.pumpWidget(MultiProvider(
      providers: env.providers(extra: [
        Provider<ChatRepository>.value(value: chat ?? _FakeChat()),
        Provider<ReportRepository>.value(value: reports ?? _FakeReports()),
      ]),
      child: MaterialApp.router(theme: AppTheme.light(), darkTheme: AppTheme.dark(), routerConfig: router),
    ));
    await tester.tap(find.text('Aç'));
    await tester.pumpAndSettle();
  }

  testWidgets('başkasının ilanı: bilgiler, favori ve mesaj', (tester) async {
    await env.dao.upsert(testItem('a', owner: 'u2', ownerName: 'Mehmet Demir', location: 'Yemekhane',
        description: 'Kahverengi deri cüzdan.'));
    final chat = _FakeChat();
    await pumpDetail(tester, 'a', chat: chat);

    expect(find.text('Siyah cüzdan'), findsWidgets);
    expect(find.text('Cüzdan'), findsOneWidget);
    expect(find.text('Yemekhane'), findsOneWidget);
    expect(find.text('Kaybolduğu tarih'), findsOneWidget);
    expect(find.textContaining('Mehmet Demir'), findsOneWidget);
    expect(find.text('Kahverengi deri cüzdan.'), findsOneWidget);
    expect(find.text('Teslim edildi olarak işaretleyin'), findsNothing);

    await tester.tap(find.byTooltip('Favorilere ekleyin'));
    await tester.pumpAndSettle();
    expect(await env.dao.isFavorite('u1', 'a'), isTrue);
    expect(find.byTooltip('Favorilerden çıkarın'), findsOneWidget);

    await tester.tap(find.text('Mesaj gönderin'));
    await tester.pumpAndSettle();
    expect(chat.openedWith, 'item:a:u2');
    expect(find.text('Sohbet c1'), findsOneWidget);
  });

  testWidgets('sohbet açılamazsa uyarı gösterilir', (tester) async {
    await env.dao.upsert(testItem('a', owner: 'u2'));
    await pumpDetail(tester, 'a', chat: _FakeChat(fail: true));
    await tester.tap(find.text('Mesaj gönderin'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sohbet açılamadı'), findsOneWidget);
  });

  testWidgets('sahibi ilanı teslim edildi olarak işaretleyip yeniden açar', (tester) async {
    await env.dao.upsert(testItem('a', sync: SyncStatus.pending));
    await pumpDetail(tester, 'a');

    expect(find.text('Mesaj gönderin'), findsNothing);
    expect(find.textContaining('Eşitleme bekliyor'), findsOneWidget);
    await tester.tap(find.text('Teslim edildi olarak işaretleyin'));
    await tester.pumpAndSettle();
    expect((await env.dao.getById('a'))!.status, ItemStatus.resolved);
    expect(find.text('Yeniden açın'), findsOneWidget);
    expect(find.text('Bu ilanı teslim edildi olarak işaretlediniz.'), findsOneWidget);

    await tester.tap(find.text('Yeniden açın'));
    await tester.pumpAndSettle();
    expect((await env.dao.getById('a'))!.status, ItemStatus.open);
  });

  testWidgets('sahibi ilanı onaylayarak siler', (tester) async {
    await env.dao.upsert(testItem('a'));
    await pumpDetail(tester, 'a');

    await tester.tap(find.byTooltip('Diğer seçenekler'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sil'));
    await tester.pumpAndSettle();
    expect(find.text('İlan silinsin mi?'), findsOneWidget);
    await tester.tap(find.widgetWithText(CupertinoDialogAction, 'Sil'));
    await tester.pumpAndSettle();

    expect((await env.dao.getById('a'))!.isDeleted, isTrue);
    expect(find.text('Aç'), findsOneWidget);
    expect(find.text('İlan silindi'), findsOneWidget);
  });

  testWidgets('benzer ilanlar yüzdeyle listelenir', (tester) async {
    await env.dao.upsert(testItem('a', title: 'Siyah cüzdan'));
    await env.dao.upsert(testItem('b', type: ItemType.found, owner: 'u2', title: 'Siyah cüzdan bulundu'));
    await pumpDetail(tester, 'a');

    await tester.scrollUntilVisible(find.text('Siyah cüzdan bulundu'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('BENZER İLANLAR'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^%\d+ benzer$')), findsOneWidget);

    // Kendi ilanının benzerine dokununca eşleşme ekranı açılır.
    await tester.tap(find.text('Siyah cüzdan bulundu'));
    await tester.pumpAndSettle();
    expect(find.text('Eşleşme a-b'), findsOneWidget);
  });

  testWidgets('başkasının ilanında benzer ilan detayı açar', (tester) async {
    await env.dao.upsert(testItem('a', owner: 'u2', title: 'Siyah cüzdan'));
    await env.dao.upsert(testItem('b', type: ItemType.found, owner: 'u3', title: 'Siyah cüzdan bulundu'));
    await pumpDetail(tester, 'a');
    await tester.scrollUntilVisible(find.text('Siyah cüzdan bulundu'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Siyah cüzdan bulundu'));
    await tester.pumpAndSettle();
    expect(find.text('Siyah cüzdan bulundu'), findsWidgets);
    expect(find.textContaining('Eşleşme'), findsNothing);
  });

  testWidgets('olmayan ilan için bulunamadı gösterilir', (tester) async {
    await pumpDetail(tester, 'yok');
    expect(find.text('İlan bulunamadı'), findsOneWidget);
  });

  testWidgets('başkasının ilanı şikâyet edilir', (tester) async {
    await env.dao.upsert(testItem('a', owner: 'u2'));
    final reports = _FakeReports();
    await pumpDetail(tester, 'a', reports: reports);

    await tester.tap(find.byTooltip('Diğer seçenekler'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Şikâyet edin'));
    await tester.pumpAndSettle();
    expect(find.text('Şikâyet nedeni'), findsOneWidget);

    // "Diğer" seçilince açıklama zorunlu.
    await tester.tap(find.text('Diğer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gönder'));
    await tester.pump();
    expect(find.textContaining('kısa bir açıklama'), findsOneWidget);
    expect(reports.sent, isEmpty);

    await tester.enterText(find.byType(CupertinoTextField), 'Aynı ilan tekrar açılmış');
    await tester.pump();
    await tester.tap(find.text('Gönder'));
    await tester.pumpAndSettle();

    expect(reports.sent, ['a:other:Aynı ilan tekrar açılmış']);
    expect(find.text('Gönder'), findsNothing);
    expect(find.text('Şikâyetiniz alındı. Teşekkürler.'), findsOneWidget);
  });

  testWidgets('şikâyet gönderilemezse sayfada hata kalır', (tester) async {
    await env.dao.upsert(testItem('a', owner: 'u2'));
    await pumpDetail(tester, 'a', reports: _FakeReports(error: const ReportException('Bağlantı yok.')));

    await tester.tap(find.byTooltip('Diğer seçenekler'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Şikâyet edin'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Uygunsuz içerik'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gönder'));
    await tester.pumpAndSettle();

    expect(find.text('Gönder'), findsOneWidget, reason: 'pencere açık kalır');
    expect(find.text('Bağlantı yok.'), findsOneWidget);
  });

  testWidgets('sahibi kendi ilanını şikâyet edemez', (tester) async {
    await env.dao.upsert(testItem('a'));
    await pumpDetail(tester, 'a');
    await tester.tap(find.byTooltip('Diğer seçenekler'));
    await tester.pumpAndSettle();
    expect(find.text('Şikâyet edin'), findsNothing);
    expect(find.text('Düzenle'), findsOneWidget);

    await tester.tap(find.text('Düzenle'));
    await tester.pumpAndSettle();
    expect(find.text('Düzenleme ekranı'), findsOneWidget);
  });
}
