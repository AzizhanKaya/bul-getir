import 'package:flutter/foundation.dart';

import '../../data/local/item_dao.dart';
import '../../data/models/item.dart';

/// Filtre sayfasındaki hazır tarih aralıkları.
enum DatePreset {
  any('Tüm zamanlar'),
  last24h('Son 24 saat'),
  last7d('Son 7 gün'),
  last30d('Son 30 gün'),
  custom('Özel aralık');

  const DatePreset(this.label);
  final String label;
}

/// Durum filtresi. Varsayılan [open]: listede yalnızca açık ilanlar görünür.
enum StatusFilter {
  open('Açık', ItemStatus.open),
  resolved('Teslim edildi', ItemStatus.resolved),
  all('Tümü', null);

  const StatusFilter(this.label, this.status);
  final String label;

  /// `ItemQuery.status` karşılığı (`null` = tümü).
  final ItemStatus? status;
}

/// Liste ekranının arama ve filtre durumu.
///
/// Saf bir değer nesnesidir: [toQuery] ile SQLite sorgusuna çevrilir,
/// eşitlik karşılaştırması sayesinde ekran akışı yalnızca filtre gerçekten
/// değişince yeniden oluşturur.
@immutable
class ItemFilter {
  const ItemFilter({
    String text = '',
    this.categories = const {},
    this.datePreset = DatePreset.any,
    this.customFrom,
    this.customTo,
    this.status = StatusFilter.open,
    this.sort = ItemSort.newest,
  }) : _text = text;

  final String _text;

  /// Seçili kategori id'leri (`Category.id`).
  final Set<String> categories;
  final DatePreset datePreset;

  /// [DatePreset.custom] için gün aralığı (her iki uç dahil).
  final DateTime? customFrom;
  final DateTime? customTo;
  final StatusFilter status;
  final ItemSort sort;

  /// Baştaki/sondaki boşluklar sorguyu değiştirmez.
  String get text => _text.trim();

  /// Özel aralık seçilmiş ama tarih girilmemişse "tüm zamanlar" sayılır.
  DatePreset get effectiveDatePreset =>
      datePreset == DatePreset.custom && (customFrom == null || customTo == null)
          ? DatePreset.any
          : datePreset;

  bool get hasDateFilter => effectiveDatePreset != DatePreset.any;

  /// Filtre sayfasındaki varsayılan dışı seçimler (tarih, durum, sıralama).
  /// "Filtre" düğmesindeki sayı budur.
  int get sheetFilterCount =>
      (hasDateFilter ? 1 : 0) + (status != StatusFilter.open ? 1 : 0) + (sort != ItemSort.newest ? 1 : 0);

  /// Arama metni, kategoriler ve filtre sayfası dahil tüm etkin filtreler.
  int get activeFilterCount => (text.isNotEmpty ? 1 : 0) + categories.length + sheetFilterCount;

  /// Sonuç kümesini daraltan bir filtre var mı (sıralama daraltmaz).
  /// Boş listede "Sonuç bulunamadı" ile "Henüz ilan yok" ayrımı buna göre yapılır.
  bool get narrowsResults =>
      text.isNotEmpty || categories.isNotEmpty || hasDateFilter || status != StatusFilter.open;

  bool get isDefault => activeFilterCount == 0;

  /// Göreli tarih aralıkları ([DatePreset.last24h] vb.) `now` anına göre hesaplanır.
  bool get isRelativeToNow =>
      effectiveDatePreset != DatePreset.any && effectiveDatePreset != DatePreset.custom;

  /// Olay tarihi aralığı. SQLite sorgusu gün çözünürlüğündedir; "Son 24 saat"
  /// için saat hassasiyeti [matchesTimeWindow] ile ayrıca uygulanır.
  ({DateTime? from, DateTime? to}) dateRange(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    return switch (effectiveDatePreset) {
      DatePreset.any => (from: null, to: null),
      DatePreset.last24h => (from: now.subtract(const Duration(hours: 24)), to: null),
      DatePreset.last7d => (from: DateTime(today.year, today.month, today.day - 6), to: null),
      DatePreset.last30d => (from: DateTime(today.year, today.month, today.day - 29), to: null),
      DatePreset.custom => (from: customFrom, to: customTo),
    };
  }

  /// SQLite sorgusu. [type] `null` ise iki tür birlikte gelir.
  ItemQuery toQuery(ItemType? type, {required DateTime now}) {
    final range = dateRange(now);
    return ItemQuery(
      type: type,
      categories: categories,
      text: text,
      from: range.from,
      to: range.to,
      status: status.status,
      sort: sort,
    );
  }

  /// Gün çözünürlüğündeki sorgu sonucunu saat hassasiyetinde süzer.
  bool matchesTimeWindow(Item item, DateTime now) {
    if (effectiveDatePreset != DatePreset.last24h) return true;
    return !item.eventDate.isBefore(now.subtract(const Duration(hours: 24)));
  }

  /// [matchesTimeWindow] gerektiren bir filtre var mı.
  bool get needsTimeWindow => effectiveDatePreset == DatePreset.last24h;

  ItemFilter copyWith({
    String? text,
    Set<String>? categories,
    DatePreset? datePreset,
    DateTime? customFrom,
    DateTime? customTo,
    StatusFilter? status,
    ItemSort? sort,
  }) =>
      ItemFilter(
        text: text ?? _text,
        categories: categories ?? this.categories,
        datePreset: datePreset ?? this.datePreset,
        customFrom: customFrom ?? this.customFrom,
        customTo: customTo ?? this.customTo,
        status: status ?? this.status,
        sort: sort ?? this.sort,
      );

  /// Kategoriyi ekler veya çıkarır.
  ItemFilter toggleCategory(String id) {
    final next = {...categories};
    if (!next.remove(id)) next.add(id);
    return copyWith(categories: next);
  }

  /// Tarih ön ayarını seçer; özel aralık dışındaki seçimler eski aralığı siler.
  ItemFilter withDatePreset(DatePreset preset, {DateTime? from, DateTime? to}) => ItemFilter(
        text: _text,
        categories: categories,
        datePreset: preset,
        customFrom: preset == DatePreset.custom ? (from ?? customFrom) : null,
        customTo: preset == DatePreset.custom ? (to ?? customTo) : null,
        status: status,
        sort: sort,
      );

  /// Filtre sayfasındaki seçimleri (tarih, durum, sıralama) sıfırlar;
  /// arama metni ve kategoriler korunur.
  ItemFilter clearSheet() => ItemFilter(text: _text, categories: categories);

  /// Her şeyi sıfırlar.
  static const ItemFilter none = ItemFilter();

  @override
  bool operator ==(Object other) =>
      other is ItemFilter &&
      other.text == text &&
      setEquals(other.categories, categories) &&
      other.effectiveDatePreset == effectiveDatePreset &&
      (effectiveDatePreset != DatePreset.custom ||
          (other.customFrom == customFrom && other.customTo == customTo)) &&
      other.status == status &&
      other.sort == sort;

  @override
  int get hashCode => Object.hash(
        text,
        Object.hashAllUnordered(categories),
        effectiveDatePreset,
        effectiveDatePreset == DatePreset.custom ? customFrom : null,
        effectiveDatePreset == DatePreset.custom ? customTo : null,
        status,
        sort,
      );

  @override
  String toString() => 'ItemFilter("$text", $categories, ${effectiveDatePreset.name}, '
      '${status.name}, ${sort.name})';
}
