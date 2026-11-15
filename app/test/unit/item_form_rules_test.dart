import 'package:bul_getir/data/models/category.dart';
import 'package:bul_getir/data/models/item.dart';
import 'package:bul_getir/features/items/item_form_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  CampusPlace place(String name) => CampusPlace.all.firstWhere((p) => p.name == name);

  group('başlık', () {
    test('boş veya yalnızca boşluk geçersiz', () {
      expect(ItemFormRules.validateTitle(null), 'Başlık gerekli');
      expect(ItemFormRules.validateTitle('   '), 'Başlık gerekli');
    });

    test('3–60 karakter arası geçerli (kırpılarak sayılır)', () {
      expect(ItemFormRules.validateTitle('ab'), isNotNull);
      expect(ItemFormRules.validateTitle('  ab  '), isNotNull);
      expect(ItemFormRules.validateTitle('Kalem'), isNull);
      expect(ItemFormRules.validateTitle('a' * 60), isNull);
      expect(ItemFormRules.validateTitle('a' * 61), isNotNull);
    });

    test('Türkçe karakterler tek karakter sayılır', () {
      expect(ItemFormRules.validateTitle('ğüş'), isNull);
      expect(ItemFormRules.validateTitle('ç' * 60), isNull);
    });
  });

  test('açıklama isteğe bağlı, en fazla 500 karakter', () {
    expect(ItemFormRules.validateDescription(null), isNull);
    expect(ItemFormRules.validateDescription(''), isNull);
    expect(ItemFormRules.validateDescription('x' * 500), isNull);
    expect(ItemFormRules.validateDescription('x' * 501), isNotNull);
  });

  test('kategori zorunlu ve listede olmalı', () {
    expect(ItemFormRules.validateCategory(null), 'Kategori seçin');
    expect(ItemFormRules.validateCategory(''), 'Kategori seçin');
    expect(ItemFormRules.validateCategory('bilinmeyen'), 'Kategori seçin');
    expect(ItemFormRules.validateCategory('wallet'), isNull);
  });

  group('tarih', () {
    final now = DateTime(2026, 12, 14, 9, 30);

    test('bugün ve geçmiş geçerli, yarın geçersiz', () {
      expect(ItemFormRules.validateEventDate(DateTime(2026, 12, 14, 23, 59), now: now), isNull);
      expect(ItemFormRules.validateEventDate(DateTime(2026, 12, 1), now: now), isNull);
      expect(ItemFormRules.validateEventDate(DateTime(2026, 12, 15), now: now), isNotNull);
    });

    test('etiket ilan türüne göre değişir', () {
      expect(ItemFormRules.eventDateLabel(ItemType.lost), 'Kaybolduğu tarih');
      expect(ItemFormRules.eventDateLabel(ItemType.found), 'Bulunduğu tarih');
    });

    test('seçilen gün bugünse şu an, değilse öğle saati olur', () {
      expect(ItemFormRules.normalizePickedDate(DateTime(2026, 12, 14), now: now), now);
      expect(ItemFormRules.normalizePickedDate(DateTime(2026, 12, 10), now: now), DateTime(2026, 12, 10, 12));
    });

    test('tarih seçici aralığı eski taslağı ve ileri tarihi kapsar', () {
      final normal = ItemFormRules.datePickerRange(DateTime(2026, 12, 10), now: now);
      expect(normal.last, DateTime(2026, 12, 14));
      expect(normal.initial, DateTime(2026, 12, 10));
      expect(normal.first.isBefore(DateTime(2026, 1, 1)), isTrue);

      final old = ItemFormRules.datePickerRange(DateTime(2024, 3, 1), now: now);
      expect(old.first, DateTime(2024, 3, 1));
      expect(old.initial, DateTime(2024, 3, 1));

      final future = ItemFormRules.datePickerRange(DateTime(2027, 1, 1), now: now);
      expect(future.initial, DateTime(2026, 12, 14));
    });
  });

  group('yer çipleri', () {
    final library = place('Merkez Kütüphane');
    final canteen = place('Kantin');

    test('boş metne yer adı yazılır', () {
      expect(ItemFormRules.applyPlace('', library), 'Merkez Kütüphane');
    });

    test('kullanıcının yazdığı ayrıntı korunur', () {
      expect(ItemFormRules.applyPlace('2. kat', library), 'Merkez Kütüphane, 2. kat');
    });

    test('baştaki başka kampüs yeri değiştirilir', () {
      expect(ItemFormRules.applyPlace('Kantin, cam kenarı', library), 'Merkez Kütüphane, cam kenarı');
      expect(ItemFormRules.applyPlace('Kantin', library), 'Merkez Kütüphane');
    });

    test('seçili çip metnin başındaki yere göre belirlenir', () {
      expect(ItemFormRules.isPlaceSelected('Merkez Kütüphane, 2. kat', library), isTrue);
      expect(ItemFormRules.isPlaceSelected('Merkez Kütüphane, 2. kat', canteen), isFalse);
      expect(ItemFormRules.isPlaceSelected('Kütüphane önü', library), isFalse);
    });

    test('benzer adlı bloklar karışmaz', () {
      final a = place('Mühendislik Fakültesi A Blok');
      final b = place('Mühendislik Fakültesi B Blok');
      final text = ItemFormRules.applyPlace('Mühendislik Fakültesi A Blok, 3. kat', b);
      expect(text, 'Mühendislik Fakültesi B Blok, 3. kat');
      expect(ItemFormRules.isPlaceSelected(text, b), isTrue);
      expect(ItemFormRules.isPlaceSelected(text, a), isFalse);
    });

    test('seçili çip kaldırılınca yalnızca ayrıntı kalır', () {
      expect(ItemFormRules.removePlace('Merkez Kütüphane, 2. kat'), '2. kat');
      expect(ItemFormRules.removePlace('Merkez Kütüphane'), '');
      expect(ItemFormRules.removePlace('Kütüphane önü'), 'Kütüphane önü');
    });
  });
}
