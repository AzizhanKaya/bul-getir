import 'package:bul_getir/data/models/item.dart';
import 'package:bul_getir/features/map/pin_layout.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

Item _item(String id, {double? lat, double? lng}) {
  final d = DateTime(2026, 12, 10);
  return Item(
    id: id,
    type: ItemType.lost,
    title: 'Kulaklık',
    category: 'electronics',
    eventDate: d,
    ownerId: 'u1',
    createdAt: d,
    updatedAt: d,
    lat: lat,
    lng: lng,
  );
}

void main() {
  group('fanOffsets', () {
    test('tek iğne kaydırılmaz', () {
      expect(PinLayout.fanOffsets(1), [Offset.zero]);
    });

    test('aynı noktadaki iğneler ortalanmış tek satıra dizilir', () {
      expect(PinLayout.fanOffsets(3), const [Offset(-36, 0), Offset(0, 0), Offset(36, 0)]);
      expect(PinLayout.fanOffsets(2), const [Offset(-18, 0), Offset(18, 0)]);
    });

    test('beşten fazlası bir üst satıra ortalanarak geçer', () {
      final o = PinLayout.fanOffsets(7);
      expect(o.length, 7);
      expect(o.take(5).every((p) => p.dy == 0), isTrue);
      expect(o[0].dx, -72);
      expect(o[4].dx, 72);
      expect(o.sublist(5), const [Offset(-18, -40), Offset(18, -40)]);
    });

    test('hiç iğne yoksa boş liste', () {
      expect(PinLayout.fanOffsets(0), isEmpty);
    });
  });

  group('offsetsFor', () {
    test('yalnızca aynı koordinattakiler yayılır, konumsuzlar atlanır', () {
      final offsets = PinLayout.offsetsFor([
        _item('b', lat: 40.9897, lng: 28.7283),
        _item('a', lat: 40.9897, lng: 28.7283),
        _item('c', lat: 40.9909, lng: 28.7268),
        _item('d'),
      ]);
      expect(offsets.keys, unorderedEquals(['a', 'b', 'c']));
      expect(offsets['a'], const Offset(-18, 0), reason: 'grup içi sıra id\'ye göre');
      expect(offsets['b'], const Offset(18, 0));
      expect(offsets['c'], Offset.zero);
    });

    test('~1 m içindeki koordinatlar aynı nokta sayılır', () {
      final offsets = PinLayout.offsetsFor([
        _item('a', lat: 40.989700001, lng: 28.72830),
        _item('b', lat: 40.98970, lng: 28.728300002),
      ]);
      expect(offsets['a'], const Offset(-18, 0));
    });
  });

  group('alignmentFor', () {
    const size = Size(48, 64);

    test('kaydırma yokken kutunun alt ortası noktadadır', () {
      expect(PinLayout.alignmentFor(Offset.zero, size), Alignment.topCenter);
    });

    test('yatay ve dikey kaydırma hizalamaya çevrilir', () {
      // flutter_map: sol = x − w/2·(1 − ax), üst = y − h/2·(1 − ay)
      final a = PinLayout.alignmentFor(const Offset(36, -40), size);
      final left = 0 - size.width / 2 * (1 - a.x);
      final top = 0 - size.height / 2 * (1 - a.y);
      expect(left, closeTo(-24 + 36, 1e-9));
      expect(top, closeTo(-64 - 40, 1e-9));
    });
  });
}
