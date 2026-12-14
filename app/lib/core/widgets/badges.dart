import 'package:material_ui/material_ui.dart';

import '../../data/models/item.dart';
import '../theme/app_theme.dart';
import 'app_icons.dart';

/// Durum işaretleri kutusuz ve ikonsuzdur: yalnızca anlam rengi ve yarı
/// kalın yazı. Yanındaki ikincil bilgiyle " · " ile aynı satırda durur
/// ("Kayıp · Dün"). Rozet/kapsül kullanılmaz.
typedef Marker = (String label, Color color);

/// İlanın satırda gösterilecek işareti: teslim edildiyse "Teslim edildi",
/// değilse (istenirse) türü. Tek türün listelendiği sekmede tür gösterilmez.
Marker? itemMarker(Item item, AppPalette p, {bool showType = true}) {
  if (item.status == ItemStatus.resolved) return (item.status.label, p.resolved);
  if (showType) return (item.type.label, p.forType(item.type));
  return null;
}

/// "Kayıp · Dün" biçiminde tek satır: işaretler renkli ve yarı kalın,
/// ardından ikincil bilgi.
class MarkedText extends StatelessWidget {
  const MarkedText({super.key, this.markers = const [], this.text = '', this.style, this.maxLines = 1});

  final List<Marker> markers;
  final String text;
  final TextStyle? style;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final base = (style ?? AppText.footnote).copyWith(color: p.secondaryLabel);
    final parts = <InlineSpan>[];
    for (final m in markers) {
      if (parts.isNotEmpty) parts.add(const TextSpan(text: ' · '));
      parts.add(TextSpan(text: m.$1, style: TextStyle(color: m.$2, fontWeight: FontWeight.w600)));
    }
    if (text.isNotEmpty) {
      if (parts.isNotEmpty) parts.add(const TextSpan(text: ' · '));
      parts.add(TextSpan(text: text));
    }
    return Text.rich(TextSpan(style: base, children: parts), maxLines: maxLines, overflow: TextOverflow.ellipsis);
  }
}

/// Yalnızca "Kayıp" / "Bulundu" yazısı (anlam renginde).
class TypeBadge extends StatelessWidget {
  const TypeBadge(this.type, {super.key, this.dense = false});
  final ItemType type;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return MarkedText(
      markers: [(type.label, p.forType(type))],
      style: dense ? AppText.footnote : AppText.subheadline,
    );
  }
}

/// "Teslim edildi" yazısı (açık ilanlarda gösterilmez).
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key, this.dense = false});
  final ItemStatus status;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    if (status == ItemStatus.open) return const SizedBox.shrink();
    final p = AppPalette.of(context);
    return MarkedText(
      markers: [(status.label, p.resolved)],
      style: dense ? AppText.footnote : AppText.subheadline,
    );
  }
}

/// Benzerlik: "%82 benzer", çivit yazı.
class MatchBadge extends StatelessWidget {
  const MatchBadge(this.percent, {super.key});
  final int percent;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Text('%$percent benzer',
        style: AppText.footnote.copyWith(
          color: p.match,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ));
  }
}

/// Eşitleme bekleyen kayıt için küçük gösterge.
class PendingBadge extends StatelessWidget {
  const PendingBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Tooltip(
      message: 'İnternet bağlantısı gelince gönderilecek',
      child: Icon(AppIcons.pending, size: 16, color: p.secondaryLabel, semanticLabel: 'Gönderilmeyi bekliyor'),
    );
  }
}
