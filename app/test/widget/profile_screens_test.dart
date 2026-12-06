import 'package:bul_getir/core/theme/app_theme.dart';
import 'package:bul_getir/core/widgets/grouped.dart';
import 'package:bul_getir/data/models/item.dart';
import 'package:bul_getir/features/profile/drafts_screen.dart';
import 'package:bul_getir/features/profile/favorites_screen.dart';
import 'package:bul_getir/features/profile/my_items_screen.dart';
import 'package:bul_getir/features/profile/profile_screen.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActionSheet;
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

        expect(find.text('Profil'), findsWidgets);
        expect(find.text('Ayşe Yılmaz'), findsOneWidget);
        expect(find.text('ayse.yilmaz@ogr.iuc.edu.tr'), findsOneWidget);
        for (final row in ['İlanlarım', 'Favoriler', 'Taslaklar', 'Mesajlar', 'Bildirimler', 'QR etiketlerim', 'QR okut', 'Ayarlar']) {
          expect(find.text(row), findsWidgets, reason: row);
        }
        expect(find.textContaining('gönderilmeyi bekliyor'), findsNothing);

        h.items.myItems.add([testItem('1'), testItem('2'), testItem('3', status: ItemStatus.resolved)]);
        h.items.favorites.add([testItem('4')]);
        h.items.drafts.add([testItem('5', draft: true)]);
        h.items.pending.add(2);
        h.chat.unread.add(5);
        h.notifications.unread.add(7);
        await tester.pumpAndSettle();

        expect(find.textContaining('2 değişiklik gönderilmeyi bekliyor'), findsOneWidget);
        expect(find.bySemanticsLabel('Açık ilanlarım: 2'), findsOneWidget);
        expect(find.bySemanticsLabel('Teslim edilen: 1'), findsOneWidget);
        expect(find.bySemanticsLabel('Favoriler: 1'), findsOneWidget);
        // İlanlarım satırında toplam sayı, Mesajlar ve Bildirimler'de okunmamış rozeti.
        expect(find.text('3'), findsOneWidget);
        expect(find.text('5'), findsOneWidget);
        expect(find.text('7'), findsOneWidget);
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
      expect(find.textContaining('12 değişiklik gönderilmeyi bekliyor'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('99+'), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text('99+'), findsOneWidget);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -1500));
      await tester.pumpAndSettle();
      expect(find.text('Ayarlar'), findsOneWidget);
    });

    testWidgets('satırlar ilgili sayfayı açar', (tester) async {
      final h = TestHarness();
      await h.pump(tester, location: '/profile', screens: {'/profile': () => const ProfileScreen()});

      await tester.tap(find.text('Taslaklar'));
      await tester.pumpAndSettle();
      expect(find.text('route:/drafts'), findsOneWidget);
    });

    testWidgets('üstteki hesap satırı ayarları, sayılar ilgili listeyi açar', (tester) async {
      final h = TestHarness();
      final router =
          await h.pump(tester, location: '/profile', screens: {'/profile': () => const ProfileScreen()});

      await tester.tap(find.text('Ayşe Yılmaz'));
      await tester.pumpAndSettle();
      expect(find.text('route:/settings'), findsOneWidget);

      router.go('/profile');
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Favoriler: 0'));
      await tester.pumpAndSettle();
      expect(find.text('route:/favorites'), findsOneWidget);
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
      await tester.pumpAndSettle();
      expect(find.text('Siyah cüzdan'), findsNothing);
      expect(find.text('Öğrenci kartı'), findsOneWidget);

      await tester.tap(find.text('Açık'));
      await tester.pumpAndSettle();
      expect(find.text('Siyah cüzdan'), findsOneWidget);
      expect(find.text('Öğrenci kartı'), findsNothing);
    });

    testWidgets('süzgeçte sonuç yoksa açıklama gösterilir', (tester) async {
      final h = TestHarness();
      await h.pump(tester, location: '/my-items', screens: {'/my-items': () => const MyItemsScreen()});
      h.items.myItems.add([testItem('1', title: 'Siyah cüzdan')]);
      await tester.pump();

      await tester.tap(find.text('Teslim edildi').first);
      await tester.pumpAndSettle();
      expect(find.text('Teslim edilen ilan yok'), findsOneWidget);
    });

    testWidgets('boşken ilan açma düğmeleri', (tester) async {
      final h = TestHarness();
      await h.pump(tester, location: '/my-items', screens: {'/my-items': () => const MyItemsScreen()});
      h.items.myItems.add([]);
      await tester.pumpAndSettle();

      expect(find.text('Henüz ilanınız yok'), findsOneWidget);
      await tester.tap(find.text('Bulundu ilanı aç'));
      await tester.pumpAndSettle();
      expect(find.text('route:/items/new?type=found'), findsOneWidget);
    });

    for (final dark in [false, true]) {
      testWidgets('küçük ekranda ve büyük yazıda taşma olmaz (${dark ? 'koyu' : 'açık'})', (tester) async {
        final h = TestHarness();
        await h.pump(tester,
            location: '/my-items',
            screens: {'/my-items': () => const MyItemsScreen()},
            size: const Size(320, 568),
            textScale: 1.4,
            theme: dark ? AppTheme.dark() : AppTheme.light());
        h.items.myItems.add([]);
        await tester.pumpAndSettle();
        expect(find.text('Henüz ilanınız yok'), findsOneWidget);

        h.items.myItems.add([
          testItem('1', title: 'Çok uzun başlıklı siyah deri cüzdan ve içindeki öğrenci kartı'),
          testItem('2', title: 'Öğrenci kartı', type: ItemType.found),
        ]);
        await tester.pumpAndSettle();
        expect(find.text('Öğrenci kartı'), findsOneWidget);
      });
    }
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

    testWidgets('basılı tutunca iOS eylem sayfası açılır', (tester) async {
      final h = TestHarness();
      await h.pump(tester, location: '/favorites', screens: {'/favorites': () => const FavoritesScreen()});
      h.items.favorites.add([testItem('7', title: 'Mavi şemsiye')]);
      await tester.pumpAndSettle();

      await tester.longPress(find.text('Mavi şemsiye'));
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoActionSheet), findsOneWidget);
      await tester.tap(find.text('Favorilerden çıkar'));
      await tester.pumpAndSettle();
      expect(h.items.toggled, ['7']);
      expect(find.text('Mavi şemsiye'), findsNothing);
    });

    testWidgets('boşken açıklama gösterilir', (tester) async {
      final h = TestHarness();
      await h.pump(tester,
          location: '/favorites',
          screens: {'/favorites': () => const FavoritesScreen()},
          size: const Size(320, 568),
          textScale: 1.4,
          theme: AppTheme.dark());
      h.items.favorites.add([]);
      await tester.pumpAndSettle();
      expect(find.text('Favori ilanınız yok'), findsOneWidget);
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

    testWidgets('"Geri al" taslağı geri getirir ve silmez', (tester) async {
      final h = TestHarness();
      await h.pump(tester, location: '/drafts', screens: {'/drafts': () => const DraftsScreen()});
      h.items.drafts.add([testItem('d1', title: 'Gri mont', draft: true)]);
      await tester.pumpAndSettle();

      await tester.drag(find.byType(Dismissible), const Offset(-600, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Geri al'));
      await tester.pumpAndSettle();
      expect(find.text('Gri mont'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(h.items.deleted, isEmpty);
    });

    testWidgets('küçük ekranda ve büyük yazıda taşma olmaz', (tester) async {
      final h = TestHarness();
      await h.pump(tester,
          location: '/drafts',
          screens: {'/drafts': () => const DraftsScreen()},
          size: const Size(320, 568),
          textScale: 1.4,
          theme: AppTheme.dark());
      h.items.drafts.add([]);
      await tester.pumpAndSettle();
      expect(find.text('Taslak yok'), findsOneWidget);
      h.items.drafts.add([testItem('d1', title: 'Gri mont', type: ItemType.found, draft: true)]);
      await tester.pumpAndSettle();
      expect(find.text('Gri mont'), findsOneWidget);
    });
  });
}
