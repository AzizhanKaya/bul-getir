import 'package:bul_getir/data/models/item.dart';
import 'package:bul_getir/features/items/item_texts.dart';
import 'package:bul_getir/features/matching/matcher.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting('tr_TR'));

  final now = DateTime(2026, 12, 14, 15, 0);

  test('göreli zaman', () {
    expect(ItemTexts.relativeTime(now.subtract(const Duration(seconds: 20)), now: now), 'Az önce');
    expect(ItemTexts.relativeTime(now.add(const Duration(minutes: 3)), now: now), 'Az önce');
    expect(ItemTexts.relativeTime(now.subtract(const Duration(minutes: 5)), now: now), '5 dk önce');
    expect(ItemTexts.relativeTime(now.subtract(const Duration(hours: 3)), now: now), '3 saat önce');
    // Gece yarısını geçse de 24 saatten azsa saat olarak gösterilir.
    expect(ItemTexts.relativeTime(DateTime(2026, 12, 13, 23), now: DateTime(2026, 12, 14, 1)), '2 saat önce');
    expect(ItemTexts.relativeTime(now.subtract(const Duration(days: 3)), now: now), '3 gün önce');
  });

  test('paylaşım metni tür, başlık, yer, tarih ve bağlantı içerir', () {
    final item = Item(
      id: 'abc',
      type: ItemType.lost,
      title: 'Siyah sırt çantası',
      description: 'İçinde mavi defter var.',
      category: 'bag',
      eventDate: DateTime(2026, 12, 14, 10),
      locationName: 'Merkez Kütüphane',
      ownerId: 'u1',
      createdAt: now,
      updatedAt: now,
    );
    final text = ItemTexts.shareText(item);
    expect(text, startsWith('Kayıp: Siyah sırt çantası\nMerkez Kütüphane · 14 Aralık 2026'));
    expect(text, contains('İçinde mavi defter var.'));
    expect(text, endsWith('bulgetir://app/items/abc'));
  });

  test('uzun açıklama paylaşımda kısaltılır', () {
    final item = Item(
      id: 'x',
      type: ItemType.found,
      title: 'Anahtar',
      description: 'a' * 400,
      category: 'keys',
      eventDate: now,
      ownerId: 'u1',
      createdAt: now,
      updatedAt: now,
    );
    final text = ItemTexts.shareText(item);
    expect(text, startsWith('Bulundu: Anahtar\n14 Aralık 2026'));
    expect(text.contains('a' * 161), isFalse);
    expect(text, contains('…'));
  });

  test('eşleşme alt satırı yüzde ve gerekçeleri birleştirir', () {
    final item = Item(
      id: 'm',
      type: ItemType.found,
      title: 'Cüzdan',
      category: 'wallet',
      eventDate: now,
      ownerId: 'u2',
      createdAt: now,
      updatedAt: now,
    );
    final r = MatchResult(item, 0.823, const ['Aynı kategori: Cüzdan', 'Aynı gün']);
    expect(ItemTexts.matchSubtitle(r), '%82 benzer · Aynı kategori: Cüzdan · Aynı gün');
  });
}
