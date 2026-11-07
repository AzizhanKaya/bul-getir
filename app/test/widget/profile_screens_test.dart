import 'package:bul_getir/core/theme/app_theme.dart';
import 'package:bul_getir/data/models/item.dart';
import 'package:bul_getir/features/profile/drafts_screen.dart';
import 'package:bul_getir/features/profile/favorites_screen.dart';
import 'package:bul_getir/features/profile/my_items_screen.dart';
import 'package:bul_getir/features/profile/profile_screen.dart';
import 'package:bul_getir/features/profile/profile_widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'auth_profile_fakes.dart';

void main() {
  setUpAll(() => initializeDateFormatting('tr_TR'));

  group('Yardımcılar', () {
    test('Türkçe büyük harf', () {
      expect(trUpper('Bildirimler'), 'BİLDİRİMLER');
      expect(trUpper('İletişim'), 'İLETİŞİM');
      expect(trUpper('Kayıp'), 'KAYIP');
    });

    test('profil sayıları', () {
      final stats = ProfileStats.from([
        testItem('1'),
        testItem('2', type: ItemType.found),
        testItem('3', status: ItemStatus.resolved),
      ], [testItem('4')]);
      expect(stats.open, 2);
      expect(stats.resolved, 1);
      expect(stats.favorites, 1);
    });

    test('ilan filtresi', () {
      final open = testItem('1');
      final done = testItem('2', status: ItemStatus.resolved);
      expect(MyItemsFilter.all.matches(open) && MyItemsFilter.all.matches(done), isTrue);
      expect(MyItemsFilter.open.matches(open), isTrue);
      expect(MyItemsFilter.open.matches(done), isFalse);
      expect(MyItemsFilter.resolved.matches(done), isTrue);
    });
  });

  group('Profil', () {
    for (final dark in [false, true]) {
      testWidgets('kullanıcı, sayılar ve rozetler (${dark ? 'koyu' : 'açık'} tema)', (tester) async {
        final h = TestHarness();
        await h.pump(
          tester,
          location: '/profile',
          screens: {'/profile': () => const ProfileScreen()},
          theme: dark ? AppTheme.dark() : AppTheme.light(),
        );

        expect(find.text('Ayşe Yılmaz'), findsOneWidget);
        expect(find.text('ayse.yilmaz@ogr.iuc.edu.tr'), findsOneWidget);
        expect(find.text('BİLDİRİMLER'), findsNothing); // bölüm adı "İletişim"
        expect(find.text('İLETİŞİM'), findsOneWidget);

        h.items.myItems.add([testItem('1'), testItem('2'), testItem('3', status: ItemStatus.resolved)]);
        h.items.favorites.add([testItem('4')]);
        h.items.drafts.add([testItem('5', draft: true)]);
        h.items.pending.add(2);
        h.chat.unread.add(3);
        h.notifications.unread.add(1);
        await tester.pumpAndSettle();

        expect(find.text('2 değişiklik gönderilmeyi bekliyor'), findsOneWidget);
        expect(find.bySemanticsLabel('Açık ilanlarım: 2'), findsOneWidget);
        expect(find.bySemanticsLabel('Teslim edilen: 1'), findsOneWidget);
        expect(find.widgetWithText(Badge, '3'), findsOneWidget);
        expect(find.widgetWithText(Badge, '1'), findsOneWidget);
      });
    }

    testWidgets('küçük ekranda ve büyük yazıda taşma olmaz', (tester) async {
      final h = TestHarness();
      await h.pump(tester,
          location: '/profile',
          screens: {'/profile': () => const ProfileScreen()},
          size: const Size(320, 568),
          textScale: 1.4,
          theme: AppTheme.dark());
      h.items.myItems.add([testItem('1'), testItem('2', status: ItemStatus.resolved)]);
      h.items.pending.add(12);
      h.chat.unread.add(120);
      await tester.pumpAndSettle();
      expect(find.text('12 değişiklik gönderilmeyi bekliyor'), findsOneWidget);
    });

    testWidgets('satırlar ilgili sayfayı açar', (tester) async {
      final h = TestHarness();
      await h.pump(tester, location: '/profile', screens: {'/profile': () => const ProfileScreen()});

      await tester.tap(find.text('Taslaklar'));
      await tester.pumpAndSettle();
      expect(find.text('route:/drafts'), findsOneWidget);
    });
  });

  group('İlanlarım', () {
    testWidgets('durum filtresi', (tester) async {
      final h = TestHarness();
      await h.pump(tester, location: '/my-items', screens: {'/my-items': () => const MyItemsScreen()});
      h.items.myItems.add([
        testItem('1', title: 'Siyah cüzdan'),
        testItem('2', title: 'Öğrenci kartı', status: ItemStatus.resolved),
      ]);
      await tester.pump();
      expect(find.text('Siyah cüzdan'), findsOneWidget);
      expect(find.text('Öğrenci kartı'), findsOneWidget);

      await tester.tap(find.text('Teslim edildi').first);
      await tester.pump();
      expect(find.text('Siyah cüzdan'), findsNothing);
      expect(find.text('Öğrenci kartı'), findsOneWidget);
    });

    testWidgets('boşken ilan açma düğmeleri', (tester) async {
      final h = TestHarness();
      await h.pump(tester, location: '/my-items', screens: {'/my-items': () => const MyItemsScreen()});
      h.items.myItems.add([]);
      await tester.pumpAndSettle();

      expect(find.text('Henüz ilanın yok'), findsOneWidget);
      await tester.tap(find.text('Bulundu ilanı'));
      await tester.pumpAndSettle();
      expect(find.text('route:/items/new?type=found'), findsOneWidget);
    });
  });

  group('Favoriler', () {
    testWidgets('kaydırınca çıkarılır, geri alınabilir', (tester) async {
      final h = TestHarness();
      await h.pump(tester, location: '/favorites', screens: {'/favorites': () => const FavoritesScreen()});
      h.items.favorites.add([testItem('7', title: 'Mavi şemsiye')]);
      await tester.pumpAndSettle();

      await tester.drag(find.byType(Dismissible), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(h.items.toggled, ['7']);
      expect(find.text('Mavi şemsiye'), findsNothing);
      expect(find.text('Favorilerden çıkarıldı'), findsOneWidget);

      await tester.tap(find.text('Geri al'));
      await tester.pumpAndSettle();
      expect(h.items.toggled, ['7', '7']);
    });
  });

  group('Taslaklar', () {
    testWidgets('dokununca forma gider', (tester) async {
      final h = TestHarness();
      await h.pump(tester, location: '/drafts', screens: {'/drafts': () => const DraftsScreen()});
      h.items.drafts.add([testItem('d1', title: '', draft: true)]);
      await tester.pumpAndSettle();

      expect(find.text('Başlıksız taslak'), findsOneWidget);
      await tester.tap(find.text('Başlıksız taslak'));
      await tester.pumpAndSettle();
      expect(find.text('route:/items/new?type=lost&draft=d1'), findsOneWidget);
    });

    testWidgets('kaydırınca "Geri al" süresi sonunda silinir', (tester) async {
      final h = TestHarness();
      await h.pump(tester, location: '/drafts', screens: {'/drafts': () => const DraftsScreen()});
      h.items.drafts.add([testItem('d1', title: 'Gri mont', draft: true)]);
      await tester.pumpAndSettle();

      await tester.drag(find.byType(Dismissible), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(find.text('Gri mont'), findsNothing);
      expect(find.text('Taslak silindi'), findsOneWidget);
      expect(h.items.deleted, isEmpty);

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(h.items.deleted, ['d1']);
    });
  });
}
