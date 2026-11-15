import 'package:bul_getir/core/theme/app_theme.dart';
import 'package:bul_getir/data/local/item_dao.dart';
import 'package:bul_getir/data/models/item.dart';
import 'package:bul_getir/features/items/item_form_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../helpers/test_env.dart';

void main() {
  late TestEnv env;

  setUpAll(() => initializeDateFormatting('tr_TR'));
  setUp(() async => env = await TestEnv.create());
  tearDown(() => env.dispose());

  Future<void> pumpForm(WidgetTester tester) async {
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
                  onPressed: () => context.push('/items/new?type=lost'),
                  child: const Text('Yeni ilan aç'),
                ),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/items/new',
          builder: (_, state) => ItemFormScreen(type: ItemType.fromValue(state.uri.queryParameters['type'])),
        ),
        GoRoute(
          path: '/items/:id',
          builder: (_, state) => Scaffold(body: Text('Detay ${state.pathParameters['id']}')),
        ),
      ],
    );

    await tester.pumpWidget(MultiProvider(
      providers: env.providers(),
      child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
    ));
    await tester.tap(find.text('Yeni ilan aç'));
    await tester.pumpAndSettle();
  }

  testWidgets('zorunlu alanlar boşken yayınlanmaz', (tester) async {
    await pumpForm(tester);
    await tester.tap(find.text('Yayınla'));
    await tester.pumpAndSettle();

    expect(find.text('Başlık gerekli'), findsOneWidget);
    expect(find.text('Kategori seçin'), findsOneWidget);
    expect(await env.dao.query(const ItemQuery()), isEmpty);
    expect(find.byType(ItemFormScreen), findsOneWidget);
  });

  testWidgets('başlık ve kategoriyle ilan yayınlanır, detaya geçilir', (tester) async {
    await pumpForm(tester);
    await tester.enterText(find.widgetWithText(TextFormField, 'Başlık'), 'Siyah cüzdan');
    await tester.ensureVisible(find.text('Cüzdan'));
    await tester.tap(find.text('Cüzdan'));
    await tester.scrollUntilVisible(find.text('Yemekhane'), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Yemekhane'));
    await tester.pump();
    await tester.tap(find.text('Yayınla'));
    await tester.pumpAndSettle();

    final saved = await env.dao.query(const ItemQuery());
    expect(saved, hasLength(1));
    final item = saved.single;
    expect(item.title, 'Siyah cüzdan');
    expect(item.category, 'wallet');
    expect(item.type, ItemType.lost);
    expect(item.locationName, 'Yemekhane');
    expect(item.hasLocation, isTrue);
    expect(item.isDraft, isFalse);
    expect(item.syncStatus, SyncStatus.pending);
    expect(item.ownerId, 'u1');
    expect(item.ownerName, 'Ayşe Yılmaz');
    expect(find.text('Detay ${item.id}'), findsOneWidget);
    expect(find.text('İlan kaydedildi. İnternet gelince yayınlanacak.'), findsOneWidget);
  });

  testWidgets('değişiklikle geri dönülünce taslak olarak kaydedilebilir', (tester) async {
    await pumpForm(tester);
    await tester.tap(find.text('Bulundu'));
    await tester.enterText(find.widgetWithText(TextFormField, 'Başlık'), 'Mavi şemsiye');
    await tester.pump();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Taslak olarak kaydedilsin mi?'), findsOneWidget);

    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    expect(find.text('Yeni ilan aç'), findsOneWidget);
    final drafts = await env.dao.drafts('u1');
    expect(drafts, hasLength(1));
    expect(drafts.single.title, 'Mavi şemsiye');
    expect(drafts.single.type, ItemType.found);
    expect(drafts.single.isDraft, isTrue);
    expect(drafts.single.category, '');
  });

  testWidgets('değişiklik yoksa geri dönüşte soru sorulmaz', (tester) async {
    await pumpForm(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Taslak olarak kaydedilsin mi?'), findsNothing);
    expect(find.text('Yeni ilan aç'), findsOneWidget);
  });
}
