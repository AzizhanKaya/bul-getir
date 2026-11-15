import 'package:bul_getir/data/models/item.dart';
import 'package:bul_getir/features/list/item_list_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'list_test_harness.dart';

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    await initializeDateFormatting('tr_TR');
  });

  testWidgets('hiç ilan yokken boş durum ve ilan ver düğmesi', (tester) async {
    final h = await ListHarness.create(tester);
    await h.pump(tester, const ItemListScreen(type: ItemType.lost));

    expect(find.text('Kayıp'), findsOneWidget);
    expect(find.text('Henüz kayıp ilanı yok'), findsOneWidget);
    expect(find.text('Açık ilan yok'), findsOneWidget);

    await tester.tap(find.text('İlan ver'));
    await tester.pumpAndSettle();
    expect(find.text('yeni lost'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('yalnızca bu türdeki açık ilanlar listelenir', (tester) async {
    final h = await ListHarness.create(tester);
    await h.seed(tester, [
      testItem('1', title: 'Kulaklık'),
      testItem('2', title: 'Şemsiye', category: 'accessory', place: 'A Blok girişi'),
      testItem('3', title: 'Cüzdan', type: ItemType.found),
      testItem('4', title: 'Mont', status: ItemStatus.resolved),
    ]);
    await h.pump(tester, const ItemListScreen(type: ItemType.lost));

    expect(find.text('Kulaklık'), findsOneWidget);
    expect(find.text('Şemsiye'), findsOneWidget);
    expect(find.text('Cüzdan'), findsNothing);
    expect(find.text('Mont'), findsNothing);
    expect(find.text('2 açık ilan'), findsOneWidget);
    expect(find.text('3'), findsOneWidget, reason: 'okunmamış bildirim rozeti');

    await tester.tap(find.text('Şemsiye'));
    await tester.pumpAndSettle();
    expect(find.text('detay 2'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('Bulundu sekmesi karanlık temada çizilir, harita düğmesi türü taşır', (tester) async {
    final h = await ListHarness.create(tester);
    await h.seed(tester, [testItem('1', title: 'Öğrenci kartı', type: ItemType.found, category: 'card')]);
    await h.pump(tester, const ItemListScreen(type: ItemType.found), mode: ThemeMode.dark);

    expect(find.text('Bulundu'), findsOneWidget);
    expect(find.text('Öğrenci kartı'), findsOneWidget);

    await tester.tap(find.byTooltip('Haritada gör'));
    await tester.pumpAndSettle();
    expect(find.text('harita found'), findsOneWidget);
    await h.dispose(tester);
  });
}
