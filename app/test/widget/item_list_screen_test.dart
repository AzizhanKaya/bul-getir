import 'package:bul_getir/core/widgets/app_icons.dart';
import 'package:bul_getir/core/widgets/item_card.dart';
import 'package:bul_getir/data/models/app_notification.dart';
import 'package:bul_getir/data/models/item.dart';
import 'package:bul_getir/features/list/filter_bar.dart';
import 'package:bul_getir/features/list/item_list_screen.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoSearchTextField;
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

    expect(find.text('Kayıp'), findsWidgets, reason: 'büyük ve satır içi başlık');
    expect(find.text('Henüz kayıp ilanı yok'), findsOneWidget);
    expect(find.text('Açık ilan yok'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Kayıp ilanı verin'));
    await tester.pumpAndSettle();
    expect(find.text('yeni lost'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('yalnızca bu türdeki açık ilanlar listelenir', (tester) async {
    final h = await ListHarness.create(tester);
    await h.seed(tester, [
      testItem('1', title: 'Kulaklık'),
      testItem('2', title: 'Şemsiye', category: 'accessory', place: 'A Blok girişi'),
      testItem('3', title: 'Siyah cüzdan', type: ItemType.found, category: 'wallet'),
      testItem('4', title: 'Mont', status: ItemStatus.resolved),
    ]);
    await h.pump(tester, const ItemListScreen(type: ItemType.lost));

    expect(find.text('Kulaklık'), findsOneWidget);
    expect(find.text('Şemsiye'), findsOneWidget);
    expect(find.text('Siyah cüzdan'), findsNothing);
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

    expect(find.text('Bulundu'), findsWidgets);
    expect(find.text('Öğrenci kartı'), findsOneWidget);

    await tester.tap(find.byTooltip('Haritada gösterin'));
    await tester.pumpAndSettle();
    expect(find.text('harita found'), findsOneWidget);
    await h.dispose(tester);
  });

  group('arama', () {
    testWidgets('300 ms ara verince uygulanır, gönderilince geçmişe yazılır', (tester) async {
      final h = await ListHarness.create(tester);
      await h.seed(tester, [
        testItem('1', title: 'Kulaklık'),
        testItem('2', title: 'Şemsiye', category: 'accessory', place: 'A Blok girişi'),
      ]);
      await h.pump(tester, const ItemListScreen(type: ItemType.lost));

      await tester.enterText(find.byType(CupertinoSearchTextField), 'semsiye');
      await tester.pump(const Duration(milliseconds: 250));
      await ListHarness.settle(tester);
      expect(find.text('Kulaklık'), findsOneWidget, reason: 'bekleme süresi dolmadı');

      await tester.pump(const Duration(milliseconds: 60));
      await ListHarness.settle(tester);
      expect(find.text('Kulaklık'), findsNothing);
      expect(find.text('Şemsiye'), findsOneWidget);
      expect(find.text('1 sonuç'), findsOneWidget);

      await tester.testTextInput.receiveAction(TextInputAction.search);
      await ListHarness.settle(tester);
      final saved = await tester.runAsync(h.repo.dao.recentSearches);
      expect(saved, ['semsiye']);
      await h.dispose(tester);
    });

    testWidgets('odaklanınca son aramalar görünür; dokununca aranır, Temizle siler', (tester) async {
      final h = await ListHarness.create(tester);
      await h.seed(tester, [
        testItem('1', title: 'Kulaklık'),
        testItem('2', title: 'Anahtar', category: 'keys', place: 'Spor salonu'),
      ]);
      await tester.runAsync(() => h.repo.addSearch('anahtar'));
      await h.pump(tester, const ItemListScreen(type: ItemType.lost));
      expect(find.text('Son aramalar'), findsNothing);

      await tester.tap(find.byType(CupertinoSearchTextField));
      await ListHarness.settle(tester);
      await tester.pumpAndSettle();
      expect(find.text('Son aramalar'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('recent-anahtar')));
      await ListHarness.settle(tester);
      await tester.pumpAndSettle();
      expect(find.text('Kulaklık'), findsNothing);
      expect(find.text('Anahtar'), findsOneWidget);
      expect(find.text('Son aramalar'), findsNothing);

      await tester.tap(find.byIcon(AppIcons.closeCircle));
      await ListHarness.settle(tester);
      await tester.pumpAndSettle();
      expect(find.text('Kulaklık'), findsOneWidget);
      expect(find.text('Son aramalar'), findsOneWidget, reason: 'kutu boş ve odakta');

      await tester.tap(find.text('Temizleyin'));
      await ListHarness.settle(tester);
      await tester.pumpAndSettle();
      expect(find.text('Son aramalar'), findsNothing);
      expect(await tester.runAsync(h.repo.dao.recentSearches), isEmpty);
      await h.dispose(tester);
    });
  });

  group('filtreler', () {
    testWidgets('kategori seçimi; sonuç yoksa Filtreleri temizle', (tester) async {
      final h = await ListHarness.create(tester);
      await h.seed(tester, [
        testItem('1', title: 'Kulaklık'),
        testItem('2', title: 'Şemsiye', category: 'accessory'),
      ]);
      await h.pump(tester, const ItemListScreen(type: ItemType.lost));

      await tester.tap(find.byKey(const ValueKey('cat-electronics')));
      await ListHarness.settle(tester);
      expect(find.text('Kulaklık'), findsOneWidget);
      expect(find.text('Şemsiye'), findsNothing);
      expect(find.text('1 sonuç'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('cat-electronics')));
      await ListHarness.settle(tester);
      expect(find.text('Şemsiye'), findsOneWidget);
      expect(find.textContaining('sonuç'), findsNothing);

      await tester.dragUntilVisible(
          find.byKey(const ValueKey('cat-wallet')), find.byType(CategoryFilterBar), const Offset(-120, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('cat-wallet')));
      await ListHarness.settle(tester);
      expect(find.text('Sonuç bulunamadı'), findsOneWidget);
      expect(find.text('Henüz kayıp ilanı yok'), findsNothing);

      await tester.tap(find.text('Filtreleri temizleyin'));
      await ListHarness.settle(tester);
      expect(find.text('Kulaklık'), findsOneWidget);
      expect(find.text('Şemsiye'), findsOneWidget);
      expect(find.textContaining('sonuç'), findsNothing);
      await h.dispose(tester);
    });

    testWidgets('filtre sayfası: tarih ve durum uygulanır, düğme sayıyı gösterir', (tester) async {
      final now = DateTime.now();
      final h = await ListHarness.create(tester);
      await h.seed(tester, [
        testItem('1', title: 'Kulaklık', date: now.subtract(const Duration(days: 2))),
        testItem('2', title: 'Mont', category: 'clothing', status: ItemStatus.resolved,
            date: now.subtract(const Duration(days: 1))),
        testItem('3', title: 'Anahtar', category: 'keys', date: now.subtract(const Duration(days: 20))),
      ]);
      await h.pump(tester, const ItemListScreen(type: ItemType.lost));
      expect(find.text('Anahtar'), findsOneWidget);
      expect(find.text('Mont'), findsNothing);

      await tester.tap(find.text('Filtre'));
      await tester.pumpAndSettle();
      expect(find.text('Filtrele'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('date-last7d')));
      await tester.tap(find.byKey(const ValueKey('status-all')));
      await tester.pump();
      await tester.tap(find.text('Uygulayın'));
      await tester.pumpAndSettle();
      await ListHarness.settle(tester);

      expect(find.text('Filtrele'), findsNothing);
      expect(find.text('Kulaklık'), findsOneWidget);
      expect(find.text('Mont'), findsOneWidget, reason: 'Tümü: teslim edilenler de görünür');
      expect(find.text('Anahtar'), findsNothing, reason: '20 gün önce');
      expect(find.bySemanticsLabel('Filtre, 2 etkin'), findsOneWidget);

      // Sayfadaki "Filtreleri temizleyin" yalnızca taslağı sıfırlar; "Uygulayın" ile geçer.
      await tester.tap(find.text('Filtre'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Filtreleri temizleyin').last);
      await tester.pump();
      await tester.tap(find.text('Uygulayın'));
      await tester.pumpAndSettle();
      await ListHarness.settle(tester);
      expect(find.text('Anahtar'), findsOneWidget);
      expect(find.text('Mont'), findsNothing);
      expect(find.bySemanticsLabel('Filtre'), findsOneWidget);
      await h.dispose(tester);
    });

    testWidgets('filtre sayfası karanlık temada taşmadan çizilir', (tester) async {
      final h = await ListHarness.create(tester);
      await h.pump(tester, const ItemListScreen(type: ItemType.found), mode: ThemeMode.dark,
          size: const Size(320, 640));
      await tester.tap(find.text('Filtre'));
      await tester.pumpAndSettle();
      expect(find.text('SIRALAMA'), findsOneWidget);
      expect(find.text('Olay tarihi'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      await h.dispose(tester);
    });
  });

  group('eşleşme bandı', () {
    AppNotification match(String id, {String mine = 'm', String theirs = 't'}) => AppNotification(
          id: id,
          kind: NotificationKind.match,
          title: 'Eşleşme bulundu',
          body: '',
          createdAt: DateTime.now(),
          itemId: mine,
          relatedItemId: theirs,
        );

    testWidgets('okunmamış eşleşme bandı her iki sekmede; dokununca eşleşme açılır', (tester) async {
      final h = await ListHarness.create(tester);
      await h.seed(tester, [
        testItem('m', title: 'Siyah cüzdan', category: 'wallet'),
        testItem('t', title: 'Siyah cüzdan bulundu', category: 'wallet', type: ItemType.found, owner: 'u2'),
      ]);
      h.notifications.items.add(match('n1'));
      await h.pump(tester, const ItemListScreen(type: ItemType.found));
      await tester.pumpAndSettle();

      expect(find.text('Size bir eşleşme var'), findsOneWidget);
      expect(find.textContaining('%'), findsOneWidget);
      final row = tester.widget<ItemCard>(find.byWidgetPredicate((w) => w is ItemCard && w.item.id == 't'));
      expect(row.highlight, isTrue, reason: 'yeni eşleşen ilan vurgulanır');

      await tester.tap(find.text('Size bir eşleşme var'));
      await tester.pumpAndSettle();
      expect(find.text('eşleşme m-t'), findsOneWidget);
      expect(h.notifications.items.single.isRead, isTrue);
      await h.dispose(tester);
    });

    testWidgets('birden fazla eşleşmede sayı gösterilir, okunmuşlar sayılmaz', (tester) async {
      final h = await ListHarness.create(tester);
      await h.seed(tester, [
        testItem('m', title: 'Siyah cüzdan', category: 'wallet'),
        testItem('t', title: 'Siyah cüzdan bulundu', category: 'wallet', type: ItemType.found, owner: 'u2'),
        testItem('t2', title: 'Cüzdan', category: 'wallet', type: ItemType.found, owner: 'u3'),
      ]);
      h.notifications.items
        ..add(match('n1'))
        ..add(match('n2', theirs: 't2'))
        ..add(match('n3', theirs: 't2').copyWith(isRead: true));
      await h.pump(tester, const ItemListScreen(type: ItemType.lost));
      await tester.pumpAndSettle();
      expect(find.text('Size 2 eşleşme var'), findsOneWidget);
      await h.dispose(tester);
    });

    testWidgets('eşleşme yoksa bant görünmez', (tester) async {
      final h = await ListHarness.create(tester);
      await h.seed(tester, [testItem('m')]);
      await h.pump(tester, const ItemListScreen(type: ItemType.lost));
      expect(find.textContaining('eşleşme var'), findsNothing);
      await h.dispose(tester);
    });
  });
}
