import 'package:bul_getir/data/models/item.dart';
import 'package:bul_getir/features/matching/matcher.dart';
import 'package:flutter_test/flutter_test.dart';

Item _item({
  required String id,
  required ItemType type,
  String title = 'Kulaklık',
  String description = '',
  String category = 'electronics',
  DateTime? date,
  double? lat,
  double? lng,
  String location = '',
  String owner = 'u1',
  ItemStatus status = ItemStatus.open,
}) {
  final d = date ?? DateTime(2026, 12, 10, 12);
  return Item(
    id: id,
    type: type,
    title: title,
    description: description,
    category: category,
    eventDate: d,
    ownerId: owner,
    createdAt: d,
    updatedAt: d,
    lat: lat,
    lng: lng,
    locationName: location,
    status: status,
  );
}

void main() {
  const matcher = ItemMatcher();

  test('aynı kategori, benzer başlık, aynı gün ve yakın konum yüksek puan alır', () {
    final lost = _item(id: 'a', type: ItemType.lost, title: 'Beyaz kulaklık',
        description: 'AirPods kutusu', lat: 40.9909, lng: 28.7268);
    final found = _item(id: 'b', type: ItemType.found, title: 'Kulaklık kutusu', owner: 'u2',
        date: DateTime(2026, 12, 10, 18), lat: 40.9910, lng: 28.7270);
    final r = matcher.score(lost, found);
    expect(r.score, greaterThan(0.8));
    expect(r.reasons, isNotEmpty);
  });

  test('aynı türdeki ilanlar eşleşmez', () {
    final a = _item(id: 'a', type: ItemType.lost);
    final b = _item(id: 'b', type: ItemType.lost, owner: 'u2');
    expect(matcher.score(a, b).score, 0);
  });

  test('aynı kullanıcının ilanları eşleşmez', () {
    final a = _item(id: 'a', type: ItemType.lost);
    final b = _item(id: 'b', type: ItemType.found);
    expect(matcher.score(a, b).score, 0);
  });

  test('kaybolmadan önce bulunan eşya eşleşmez', () {
    final lost = _item(id: 'a', type: ItemType.lost, date: DateTime(2026, 12, 10));
    final found = _item(id: 'b', type: ItemType.found, owner: 'u2', date: DateTime(2026, 12, 1));
    expect(matcher.score(lost, found).score, 0);
  });

  test('teslim edilmiş ilanlar eşleşmez', () {
    final lost = _item(id: 'a', type: ItemType.lost);
    final found = _item(id: 'b', type: ItemType.found, owner: 'u2', status: ItemStatus.resolved);
    expect(matcher.score(lost, found).score, 0);
  });

  test('farklı kategori ve alakasız başlık eşik altında kalır', () {
    final lost = _item(id: 'a', type: ItemType.lost, title: 'Mont', category: 'clothing');
    final found = _item(id: 'b', type: ItemType.found, owner: 'u2', title: 'Anahtar', category: 'keys');
    final results = matcher.findMatches(lost, [found]);
    expect(results, isEmpty);
  });

  test('Türkçe karakterler sadeleştirilerek eşleşir', () {
    final lost = _item(id: 'a', type: ItemType.lost, title: 'Öğrenci kartı', category: 'card');
    final found = _item(id: 'b', type: ItemType.found, owner: 'u2', title: 'ogrenci karti bulundu', category: 'card');
    final r = matcher.score(lost, found);
    expect(r.reasons.any((x) => x.startsWith('Ortak kelime')), isTrue);
    expect(r.score, greaterThanOrEqualTo(0.55));
  });

  test('findMatches puana göre sıralar', () {
    final lost = _item(id: 'a', type: ItemType.lost, title: 'Siyah cüzdan', category: 'wallet',
        location: 'Yemekhane');
    final close = _item(id: 'b', type: ItemType.found, owner: 'u2', title: 'Siyah cüzdan',
        category: 'wallet', location: 'Yemekhane önü');
    final far = _item(id: 'c', type: ItemType.found, owner: 'u3', title: 'Cüzdan',
        category: 'wallet', date: DateTime(2026, 12, 25));
    final results = matcher.findMatches(lost, [far, close]);
    expect(results.first.item.id, 'b');
  });
}
