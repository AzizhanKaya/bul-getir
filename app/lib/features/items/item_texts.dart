import '../../core/config/app_config.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/item.dart';
import '../matching/matcher.dart';

/// İlan detayında kullanılan metin yardımcıları (birim testleri:
/// `test/unit/item_texts_test.dart`).
class ItemTexts {
  ItemTexts._();

  /// "Az önce", "5 dk önce", "3 saat önce", ardından [Fmt.relativeDay].
  static String relativeTime(DateTime d, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final diff = n.difference(d);
    if (diff.isNegative || diff.inMinutes < 1) return 'Az önce';
    if (diff.inMinutes < 60) return '${diff.inMinutes} dk önce';
    if (diff.inHours < 24) return '${diff.inHours} saat önce';
    return Fmt.relativeDay(d, now: n);
  }

  /// Uygulamada ilanı açan bağlantı (`/items/<id>` rotası).
  static String deepLink(String itemId) => '${AppConfig.tagScheme}://app/items/$itemId';

  /// Paylaşım metni.
  static String shareText(Item item) {
    final meta = [
      if (item.locationName.isNotEmpty) item.locationName,
      Fmt.date(item.eventDate),
    ].join(' · ');
    final description = item.description.length > 160
        ? '${item.description.substring(0, 157).trimRight()}…'
        : item.description;
    return [
      '${item.type.label}: ${item.title}',
      meta,
      if (description.isNotEmpty) ...['', description],
      '',
      "Bul-Getir'de açın: ${deepLink(item.id)}",
    ].join('\n');
  }

  /// Benzer ilan kartının alt satırı: "%82 benzer · Aynı kategori: Cüzdan · Aynı gün".
  static String matchSubtitle(MatchResult r) => ['%${r.percent} benzer', ...r.reasons].join(' · ');
}
