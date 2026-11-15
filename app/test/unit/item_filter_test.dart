import 'package:bul_getir/data/local/item_dao.dart';
import 'package:bul_getir/data/models/item.dart';
import 'package:bul_getir/features/list/item_filter.dart';
import 'package:flutter_test/flutter_test.dart';

Item _item(DateTime eventDate) => Item(
      id: 'x',
      type: ItemType.lost,
      title: 'Kulaklık',
      category: 'electronics',
      eventDate: eventDate,
      ownerId: 'u1',
      createdAt: eventDate,
      updatedAt: eventDate,
    );

void main() {
  final now = DateTime(2026, 12, 14, 15, 30);

  group('varsayılan filtre', () {
    const f = ItemFilter.none;

    test('hiçbir filtre etkin sayılmaz', () {
      expect(f.sheetFilterCount, 0);
      expect(f.activeFilterCount, 0);
      expect(f.narrowsResults, isFalse);
      expect(f.isDefault, isTrue);
    });

    test('yalnızca bu türdeki açık ilanları en yeniden sorgular', () {
      final q = f.toQuery(ItemType.lost, now: now);
      expect(q.type, ItemType.lost);
      expect(q.status, ItemStatus.open);
      expect(q.categories, isEmpty);
      expect(q.text, '');
      expect(q.from, isNull);
      expect(q.to, isNull);
      expect(q.sort, ItemSort.newest);
    });
  });

  group('etkin filtre sayısı', () {
    test('filtre sayfası: tarih, durum ve sıralama birer sayılır', () {
      final f = const ItemFilter()
          .withDatePreset(DatePreset.last7d)
          .copyWith(status: StatusFilter.all, sort: ItemSort.oldest);
      expect(f.sheetFilterCount, 3);
      expect(f.activeFilterCount, 3);
    });

    test('kategoriler tek tek, arama metni bir kez sayılır', () {
      final f = const ItemFilter(text: 'kulaklık')
          .toggleCategory('electronics')
          .toggleCategory('wallet');
      expect(f.sheetFilterCount, 0);
      expect(f.activeFilterCount, 3);
      expect(f.narrowsResults, isTrue);
    });

    test('yalnızca boşluktan oluşan arama filtre sayılmaz', () {
      const f = ItemFilter(text: '   ');
      expect(f.text, '');
      expect(f.activeFilterCount, 0);
      expect(f, ItemFilter.none);
    });

    test('sıralama sayılır ama sonuçları daraltmaz', () {
      final f = const ItemFilter().copyWith(sort: ItemSort.eventDate);
      expect(f.sheetFilterCount, 1);
      expect(f.narrowsResults, isFalse);
    });

    test('Teslim edildi durumu sonuçları daraltır', () {
      final f = const ItemFilter().copyWith(status: StatusFilter.resolved);
      expect(f.narrowsResults, isTrue);
      expect(f.toQuery(ItemType.found, now: now).status, ItemStatus.resolved);
    });

    test('Tümü durumu sorguda durum koşulu bırakmaz', () {
      final f = const ItemFilter().copyWith(status: StatusFilter.all);
      expect(f.toQuery(ItemType.lost, now: now).status, isNull);
    });
  });

  group('tarih ön ayarları', () {
    test('Son 24 saat: şu andan 24 saat öncesi, saat hassasiyetinde süzülür', () {
      final f = const ItemFilter().withDatePreset(DatePreset.last24h);
      final q = f.toQuery(ItemType.lost, now: now);
      expect(q.from, DateTime(2026, 12, 13, 15, 30));
      expect(q.to, isNull);
      expect(f.needsTimeWindow, isTrue);
      expect(f.matchesTimeWindow(_item(DateTime(2026, 12, 13, 16)), now), isTrue);
      expect(f.matchesTimeWindow(_item(DateTime(2026, 12, 13, 15, 30)), now), isTrue);
      expect(f.matchesTimeWindow(_item(DateTime(2026, 12, 13, 10)), now), isFalse);
    });

    test('Son 7 gün: bugün dahil 7 takvim günü', () {
      final q = const ItemFilter().withDatePreset(DatePreset.last7d).toQuery(null, now: now);
      expect(q.from, DateTime(2026, 12, 8));
      expect(q.to, isNull);
    });

    test('Son 30 gün: ay sınırını doğru geçer', () {
      final q = const ItemFilter().withDatePreset(DatePreset.last30d).toQuery(null, now: now);
      expect(q.from, DateTime(2026, 11, 15));
    });

    test('Son 7 gün yıl başında önceki yıla taşar', () {
      final q = const ItemFilter()
          .withDatePreset(DatePreset.last7d)
          .toQuery(null, now: DateTime(2027, 1, 3, 9));
      expect(q.from, DateTime(2026, 12, 28));
    });

    test('günlük ön ayarlar saat süzmesi gerektirmez ama ana göre tazelenir', () {
      final f = const ItemFilter().withDatePreset(DatePreset.last30d);
      expect(f.needsTimeWindow, isFalse);
      expect(f.isRelativeToNow, isTrue);
      expect(f.matchesTimeWindow(_item(DateTime(2020)), now), isTrue);
    });

    test('Özel aralık: iki uç da sorguya geçer', () {
      final f = const ItemFilter().withDatePreset(
        DatePreset.custom,
        from: DateTime(2026, 12, 1),
        to: DateTime(2026, 12, 5),
      );
      final q = f.toQuery(ItemType.lost, now: now);
      expect(q.from, DateTime(2026, 12, 1));
      expect(q.to, DateTime(2026, 12, 5));
      expect(f.sheetFilterCount, 1);
      expect(f.isRelativeToNow, isFalse);
    });

    test('tarihi girilmemiş özel aralık "tüm zamanlar" sayılır', () {
      final f = const ItemFilter().withDatePreset(DatePreset.custom);
      expect(f.effectiveDatePreset, DatePreset.any);
      expect(f.sheetFilterCount, 0);
      expect(f.toQuery(null, now: now).from, isNull);
      expect(f, ItemFilter.none);
    });

    test('başka ön ayara geçince özel aralık silinir', () {
      final f = const ItemFilter()
          .withDatePreset(DatePreset.custom, from: DateTime(2026, 12, 1), to: DateTime(2026, 12, 5))
          .withDatePreset(DatePreset.last7d);
      expect(f.customFrom, isNull);
      expect(f.customTo, isNull);
    });
  });

  group('değiştirme ve eşitlik', () {
    test('kategori ekle/çıkar', () {
      final f = const ItemFilter().toggleCategory('keys');
      expect(f.categories, {'keys'});
      expect(f.toggleCategory('keys').categories, isEmpty);
    });

    test('kategori sırası eşitliği etkilemez', () {
      final a = const ItemFilter().toggleCategory('keys').toggleCategory('bag');
      final b = const ItemFilter().toggleCategory('bag').toggleCategory('keys');
      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('boşluk farkı akışı yeniden oluşturmaz', () {
      expect(const ItemFilter(text: 'kulaklık '), const ItemFilter(text: 'kulaklık'));
    });

    test('filtre sayfasını temizlemek arama ve kategorileri korur', () {
      final f = const ItemFilter(text: 'mont')
          .toggleCategory('clothing')
          .withDatePreset(DatePreset.last24h)
          .copyWith(status: StatusFilter.all, sort: ItemSort.oldest)
          .clearSheet();
      expect(f.text, 'mont');
      expect(f.categories, {'clothing'});
      expect(f.sheetFilterCount, 0);
      expect(f.status, StatusFilter.open);
      expect(f.sort, ItemSort.newest);
    });
  });
}
