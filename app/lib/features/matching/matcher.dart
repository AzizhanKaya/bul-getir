import 'package:latlong2/latlong.dart';

import '../../core/config/app_config.dart';
import '../../data/models/category.dart';
import '../../data/models/item.dart';

/// Bir ilanın başka bir ilanla benzerlik sonucu.
class MatchResult {
  const MatchResult(this.item, this.score, this.reasons);

  /// Aday ilan.
  final Item item;

  /// 0–1 arası benzerlik puanı.
  final double score;

  /// Kullanıcıya gösterilecek gerekçeler, ör. "Aynı kategori", "2 gün arayla".
  final List<String> reasons;

  int get percent => (score * 100).round();
}

/// Akıllı eşleştirme: kategori, kelime benzerliği, tarih ve konum yakınlığına
/// göre Kayıp ↔ Bulundu ilanlarını puanlar.
///
/// Ağırlıklar (toplam 1.0):
/// * kategori aynı        → 0.35
/// * metin benzerliği     → en çok 0.30 (anahtar kelime örtüşmesi)
/// * tarih yakınlığı      → en çok 0.20
/// * konum yakınlığı      → en çok 0.15 (koordinat veya yer adı)
class ItemMatcher {
  const ItemMatcher({this.threshold = AppConfig.matchThreshold});

  final double threshold;

  static const _distance = Distance();

  /// Yaygın, ayırt edici olmayan kelimeler puana katılmaz.
  static const _stopWords = {
    've', 'ile', 'bir', 'bu', 'su', 'de', 'da', 'ki', 'icin', 'gibi', 'renk', 'renkli',
    'kayip', 'kayboldu', 'buldum', 'bulundu', 'bulunan', 'kaybettim', 'unuttum', 'kat',
    'yaninda', 'onunde', 'icinde', 'ustunde', 'tarafinda', 'lutfen', 'var', 'yok',
  };

  /// [a] ile [b] arasındaki benzerlik. Aynı türdeki, aynı sahibe ait veya
  /// kapanmış ilanlar için 0 döner.
  MatchResult score(Item a, Item b) {
    if (a.id == b.id || a.type == b.type || !a.isOpen || !b.isOpen ||
        a.isDeleted || b.isDeleted || (a.ownerId.isNotEmpty && a.ownerId == b.ownerId)) {
      return MatchResult(b, 0, const []);
    }

    final reasons = <String>[];
    var total = 0.0;

    // 1) Kategori
    if (a.category == b.category) {
      total += 0.35;
      reasons.add('Aynı kategori: ${Category.byId(a.category).name}');
    }

    // 2) Metin benzerliği
    final ka = _tokens('${a.title} ${a.description}');
    final kb = _tokens('${b.title} ${b.description}');
    if (ka.isNotEmpty && kb.isNotEmpty) {
      final common = ka.intersection(kb);
      if (common.isNotEmpty) {
        // Kısa başlıklar için örtüşme oranı küçük kümeye göre hesaplanır.
        final ratio = common.length / (ka.length < kb.length ? ka.length : kb.length);
        final s = (0.12 + 0.18 * ratio).clamp(0.0, 0.30);
        total += s;
        reasons.add('Ortak kelime: ${common.take(3).join(', ')}');
      }
    }

    // 3) Tarih: bulunma tarihi, kaybolma tarihinden (1 gün tolerans) önce olamaz.
    final lost = a.type == ItemType.lost ? a : b;
    final found = a.type == ItemType.found ? a : b;
    final diff = found.eventDate.difference(lost.eventDate);
    if (diff >= const Duration(days: -1) && diff <= AppConfig.matchDateWindow) {
      final days = diff.inHours.abs() / 24.0;
      final double s;
      if (days <= 1) {
        s = 0.20;
      } else if (days <= 3) {
        s = 0.15;
      } else if (days <= 7) {
        s = 0.10;
      } else {
        s = 0.05;
      }
      total += s;
      reasons.add(days < 1 ? 'Aynı gün' : '${days.round()} gün arayla');
    } else if (diff < const Duration(days: -1)) {
      // Kaybolmadan önce bulunmuş bir eşya bu ilan olamaz.
      return MatchResult(b, 0, const []);
    }

    // 4) Konum
    if (a.hasLocation && b.hasLocation) {
      final m = _distance.as(LengthUnit.Meter, LatLng(a.lat!, a.lng!), LatLng(b.lat!, b.lng!));
      if (m <= 150) {
        total += 0.15;
      } else if (m <= 400) {
        total += 0.10;
      } else if (m <= 1000) {
        total += 0.05;
      }
      if (m <= 1000) reasons.add('${m.round()} m mesafede');
    } else if (a.locationName.isNotEmpty && b.locationName.isNotEmpty) {
      final la = _tokens(a.locationName);
      final lb = _tokens(b.locationName);
      final common = la.intersection(lb);
      if (common.isNotEmpty) {
        total += 0.10;
        reasons.add('Benzer yer: ${b.locationName}');
      }
    }

    return MatchResult(b, total.clamp(0.0, 1.0), reasons);
  }

  /// [item] için [candidates] arasından eşik üstündeki ilanları puana göre
  /// azalan sırada döndürür.
  List<MatchResult> findMatches(Item item, Iterable<Item> candidates, {int limit = 10}) {
    final results = candidates
        .map((c) => score(item, c))
        .where((r) => r.score >= threshold)
        .toList()
      ..sort((x, y) => y.score.compareTo(x.score));
    return results.length > limit ? results.sublist(0, limit) : results;
  }

  static Set<String> _tokens(String text) =>
      Item.keywordsFor(text).where((w) => w.length >= 3 && !_stopWords.contains(w)).toSet();
}
