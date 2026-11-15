import 'package:flutter/painting.dart';

import '../../data/models/item.dart';

/// Harita iğnelerinin yerleşimi.
///
/// İlan formundaki hazır kampüs yerleri (Yemekhane, Kantin…) aynı koordinatı
/// kullandığından birçok iğne üst üste binebilir. Aynı noktadaki iğneler
/// ekranda yan yana yayılır (her yakınlaştırmada aynı piksel aralığıyla).
class PinLayout {
  PinLayout._();

  /// Aynı noktadaki iğneler arasındaki yatay mesafe (px).
  static const double spacing = 36;

  /// Bir satıra sığmayan iğneler bir üst satıra geçer (px).
  static const double rowHeight = 40;
  static const int perRow = 5;

  /// Yaklaşık 1 m hassasiyetinde konum anahtarı.
  static String keyFor(double lat, double lng) => '${lat.toStringAsFixed(5)},${lng.toStringAsFixed(5)}';

  /// [count] iğne için piksel kaydırmaları: satırlar ortalanır, fazlası yukarı çıkar.
  static List<Offset> fanOffsets(int count) {
    final out = <Offset>[];
    for (var i = 0; i < count; i++) {
      final row = i ~/ perRow;
      final col = i % perRow;
      final inRow = (count - row * perRow).clamp(1, perRow);
      out.add(Offset((col - (inRow - 1) / 2) * spacing, -row * rowHeight));
    }
    return out;
  }

  /// Konumu olan ilanlar için `id → kaydırma`. Grup içi sıra id'ye göredir ki
  /// liste yenilendiğinde iğneler yer değiştirmesin.
  static Map<String, Offset> offsetsFor(Iterable<Item> items) {
    final groups = <String, List<Item>>{};
    for (final it in items) {
      if (!it.hasLocation) continue;
      groups.putIfAbsent(keyFor(it.lat!, it.lng!), () => []).add(it);
    }
    final out = <String, Offset>{};
    for (final group in groups.values) {
      group.sort((a, b) => a.id.compareTo(b.id));
      final offsets = fanOffsets(group.length);
      for (var i = 0; i < group.length; i++) {
        out[group[i].id] = offsets[i];
      }
    }
    return out;
  }

  /// `flutter_map` `Marker.alignment` değeri: [markerSize] boyutundaki kutunun
  /// alt ortası noktaya gelir, [offset] kadar kaydırılır.
  static Alignment alignmentFor(Offset offset, Size markerSize) =>
      Alignment(2 * offset.dx / markerSize.width, -1 + 2 * offset.dy / markerSize.height);
}
