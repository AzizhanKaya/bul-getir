import 'dart:io';

import 'package:bul_getir/data/models/item.dart';
import 'package:bul_getir/features/map/items_map_screen.dart';
import 'package:bul_getir/features/map/map_pins.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'list_test_harness.dart';

// Kampüs yerleri (bkz. CampusPlace).
const _yemekhane = (40.9897, 28.7283);
const _kutuphane = (40.9909, 28.7268);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory cacheDir;

  setUpAll(() async {
    sqfliteFfiInit();
    await initializeDateFormatting('tr_TR');
    // flutter_map karo önbelleği path_provider ile klasör ister.
    cacheDir = await Directory.systemTemp.createTemp('bul_getir_tiles');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => cacheDir.path,
    );
  });

  tearDownAll(() async {
    if (await cacheDir.exists()) await cacheDir.delete(recursive: true);
  });

  List<Item> seedItems() => [
        testItem('1', title: 'Kulaklık', lat: _kutuphane.$1, lng: _kutuphane.$2),
        testItem('2', title: 'Cüzdan', category: 'wallet', lat: _yemekhane.$1, lng: _yemekhane.$2),
        testItem('3', title: 'Öğrenci kartı', category: 'card', lat: _yemekhane.$1, lng: _yemekhane.$2),
        testItem('4', title: 'Şemsiye', category: 'accessory'),
        testItem('5', title: 'Mont', type: ItemType.found, category: 'clothing',
            lat: _yemekhane.$1, lng: _yemekhane.$2),
        testItem('6', title: 'Anahtar', category: 'keys', status: ItemStatus.resolved,
            lat: _kutuphane.$1, lng: _kutuphane.$2),
      ];

  testWidgets('türe göre iğneler, sayaç ve tür filtresi', (tester) async {
    final h = await ListHarness.create(tester);
    await h.seed(tester, seedItems());
    await h.pump(tester, const ItemsMapScreen(type: ItemType.lost), size: const Size(390, 844));

    // Konumsuz (Şemsiye) ve teslim edilmiş (Anahtar) ilanlar haritada yok.
    expect(find.byType(ItemPin), findsNWidgets(3));
    expect(find.text('3 ilan haritada'), findsOneWidget);

    await tester.tap(find.text('Tümü'));
    await ListHarness.settle(tester);
    await tester.pumpAndSettle();
    expect(find.byType(ItemPin), findsNWidgets(4));
    expect(find.text('4 ilan haritada'), findsOneWidget);

    await tester.tap(find.text('Bulundu'));
    await ListHarness.settle(tester);
    await tester.pumpAndSettle();
    expect(find.byType(ItemPin), findsOneWidget);
    expect(find.text('1 ilan haritada'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('iğneye dokununca kart açılır, karta dokununca ilan açılır', (tester) async {
    final h = await ListHarness.create(tester);
    await h.seed(tester, seedItems());
    await h.pump(tester, const ItemsMapScreen(type: ItemType.lost), size: const Size(390, 844));
    expect(find.text('Kulaklık'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Kayıp: Kulaklık'));
    await tester.pumpAndSettle();
    expect(find.text('Kulaklık'), findsOneWidget);
    final pin = tester.widget<ItemPin>(
        find.byWidgetPredicate((w) => w is ItemPin && w.item.id == '1'));
    expect(pin.selected, isTrue);

    // Aynı noktadaki iki iğne yan yana yayıldığı için ikisi de dokunulabilir.
    await tester.tap(find.bySemanticsLabel('Kayıp: Öğrenci kartı'));
    await tester.pumpAndSettle();
    expect(find.text('Öğrenci kartı'), findsOneWidget);
    expect(find.text('Kulaklık'), findsNothing);

    await tester.tap(find.text('Öğrenci kartı'));
    await tester.pumpAndSettle();
    expect(find.text('detay 3'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('konumsuz ilanlar ve boş harita için bilgi; kampüse dön', (tester) async {
    final h = await ListHarness.create(tester);
    await h.seed(tester, [testItem('1', title: 'Şemsiye', category: 'accessory')]);
    await h.pump(tester, const ItemsMapScreen(), mode: ThemeMode.dark, size: const Size(320, 640));

    expect(find.byType(ItemPin), findsNothing);
    expect(find.text('Açık ilanlarda konum bilgisi yok'), findsOneWidget);

    await tester.tap(find.text('Bulundu'));
    await ListHarness.settle(tester);
    await tester.pumpAndSettle();
    expect(find.text('Haritada gösterilecek açık ilan yok'), findsOneWidget);

    await tester.tap(find.byTooltip('Kampüse dönün'));
    await tester.pumpAndSettle();
    expect(find.textContaining('OpenStreetMap'), findsOneWidget);
    await h.dispose(tester);
  });
}
