import 'package:flutter/widgets.dart' show StringCharacters;

import '../../data/models/category.dart';
import '../../data/models/item.dart';

/// İlan formunun doğrulama kuralları ve küçük yardımcıları.
///
/// Arayüzden bağımsız saf fonksiyonlardır; birim testleri
/// `test/unit/item_form_rules_test.dart` dosyasındadır.
class ItemFormRules {
  ItemFormRules._();

  static const int titleMin = 3;
  static const int titleMax = 60;
  static const int descriptionMax = 500;
  static const int placeMax = 100;

  /// Tarih seçicide gidilebilecek en eski gün.
  static const Duration maxAge = Duration(days: 365);

  static String? validateTitle(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Başlık gerekli';
    final length = v.characters.length;
    if (length < titleMin) return 'Başlık en az $titleMin karakter olmalı';
    if (length > titleMax) return 'Başlık en fazla $titleMax karakter olabilir';
    return null;
  }

  static String? validateDescription(String? value) {
    final v = (value ?? '').trim();
    if (v.characters.length > descriptionMax) {
      return 'Açıklama en fazla $descriptionMax karakter olabilir';
    }
    return null;
  }

  static String? validateCategory(String? categoryId) {
    if (categoryId == null || categoryId.isEmpty) return 'Kategori seçin';
    if (!Category.all.any((c) => c.id == categoryId)) return 'Kategori seçin';
    return null;
  }

  /// Olay tarihi ileri bir gün olamaz (bugünün herhangi bir saati olur).
  static String? validateEventDate(DateTime date, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    final day = DateTime(date.year, date.month, date.day);
    if (day.isAfter(today)) return 'Tarih ileri bir gün olamaz';
    return null;
  }

  /// "Kaybolduğu tarih" / "Bulunduğu tarih".
  static String eventDateLabel(ItemType type) =>
      type == ItemType.lost ? 'Kaybolduğu tarih' : 'Bulunduğu tarih';

  /// Tarih seçiciden gelen günü olay tarihine çevirir: bugünse şu an,
  /// geçmiş bir günse o günün öğlesi (sıralama ve eşleştirme için).
  static DateTime normalizePickedDate(DateTime picked, {DateTime? now}) {
    final n = now ?? DateTime.now();
    if (picked.year == n.year && picked.month == n.month && picked.day == n.day) return n;
    return DateTime(picked.year, picked.month, picked.day, 12);
  }

  /// Tarih seçicinin sınırları. Eski bir taslak bir yıldan eskiyse alt sınır
  /// ona göre genişletilir (aksi halde tarih seçici hata verir).
  static ({DateTime first, DateTime last, DateTime initial}) datePickerRange(DateTime current,
      {DateTime? now}) {
    final n = now ?? DateTime.now();
    final last = DateTime(n.year, n.month, n.day);
    final oldest = last.subtract(maxAge);
    final currentDay = DateTime(current.year, current.month, current.day);
    final first = currentDay.isBefore(oldest) ? currentDay : oldest;
    final initial = currentDay.isAfter(last) ? last : currentDay;
    return (first: first, last: last, initial: initial);
  }

  // ------------------------------------------------------------ Yer çipleri

  static List<CampusPlace> get _placesLongestFirst =>
      [...CampusPlace.all]..sort((a, b) => b.name.length.compareTo(a.name.length));

  /// Yer metninin başındaki kampüs yeri (yoksa `null`).
  static CampusPlace? placePrefix(String text) {
    final t = text.trim();
    for (final p in _placesLongestFirst) {
      if (t.startsWith(p.name)) return p;
    }
    return null;
  }

  /// Çip seçili mi: yer metni bu kampüs yeriyle başlıyorsa.
  static bool isPlaceSelected(String text, CampusPlace place) => placePrefix(text) == place;

  /// Kampüs yeri çipine dokunulunca yer metnini günceller. Kullanıcının
  /// yazdığı ayrıntı korunur: "2. kat" → "Merkez Kütüphane, 2. kat".
  /// Başta başka bir kampüs yeri varsa onunla değiştirilir.
  static String applyPlace(String text, CampusPlace place) {
    final rest = _withoutPlace(text);
    return rest.isEmpty ? place.name : '${place.name}, $rest';
  }

  /// Seçili çipe tekrar dokunulunca yer adını metinden çıkarır.
  static String removePlace(String text) => _withoutPlace(text);

  static String _withoutPlace(String text) {
    final t = text.trim();
    final prefix = placePrefix(t);
    if (prefix == null) return t;
    return t.substring(prefix.name.length).replaceFirst(RegExp(r'^[\s,\-–·]+'), '').trim();
  }
}
