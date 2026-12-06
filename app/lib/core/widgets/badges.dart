import 'package:material_ui/material_ui.dart';

import '../../data/models/item.dart';
import '../theme/app_theme.dart';
import 'app_icons.dart';

/// "Kayıp" / "Bulundu" etiketi: yumuşak zemin, anlam renginde yazı ve ikon.
class TypeBadge extends StatelessWidget {
  const TypeBadge(this.type, {super.key, this.dense = false});
  final ItemType type;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return TagPill(
      label: type.label,
      icon: type == ItemType.lost ? AppIcons.lost : AppIcons.found,
      fg: p.forType(type),
      bg: p.softForType(type),
      dense: dense,
    );
  }
}

/// "Teslim edildi" etiketi (açık ilanlarda gösterilmez).
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key, this.dense = false});
  final ItemStatus status;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    if (status == ItemStatus.open) return const SizedBox.shrink();
    final p = AppPalette.of(context);
    return TagPill(label: status.label, icon: AppIcons.resolved, fg: p.resolved, bg: p.resolvedSoft, dense: dense);
  }
}

/// Eşleşme etiketi: "%82 benzer".
class MatchBadge extends StatelessWidget {
  const MatchBadge(this.percent, {super.key, this.dense = true});
  final int percent;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return TagPill(label: '%$percent benzer', icon: AppIcons.match, fg: p.match, bg: p.matchSoft, dense: dense);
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

/// Ortak kapsül etiket.
class TagPill extends StatelessWidget {
  const TagPill({super.key, required this.label, required this.fg, required this.bg, this.icon, this.dense = false});
  final String label;
  final Color fg;
  final Color bg;
  final IconData? icon;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: dense ? 6 : 8, vertical: dense ? 2 : 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: dense ? 11 : 13, color: fg),
            const SizedBox(width: 3),
          ],
          Flexible(
            child: Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: (dense ? AppText.caption1 : AppText.footnote)
                    .copyWith(color: fg, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
