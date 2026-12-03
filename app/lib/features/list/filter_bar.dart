import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/category.dart';
import 'item_filter.dart';
import '../../core/widgets/glyph_icon.dart';
import '../../core/widgets/app_icons.dart';

/// Hap biçimli seçim düğmesi (kategori, tarih, sıralama, son aramalar).
///
/// Görünen yükseklik 38 px; üst/alt 3 px boşluk da dokunma alanına dahildir
/// (44 px).
class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.label,
    this.icon,
    this.selected = false,
    this.onTap,
    this.trailing,
    this.semanticLabel,
  });

  final String label;
  final AppGlyph? icon;
  final bool selected;
  final VoidCallback? onTap;
  final Widget? trailing;
  final String? semanticLabel;

  static const double height = 38;
  static const double tapPadding = 3;
  static const double maxWidth = 240;

  /// Seçili hap rengi (temadaki seçili chip rengiyle aynı).
  static Color selectedBackground(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? AppColors.navySoft : AppColors.navy;

  static Color selectedForeground(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? AppColors.darkInk : Colors.white;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bg = selected ? selectedBackground(context) : scheme.surface;
    final fg = selected ? selectedForeground(context) : scheme.onSurface;
    final iconColor = selected ? fg : scheme.onSurfaceVariant;
    final border = selected ? bg : scheme.outlineVariant;

    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      onTap: semanticLabel != null ? onTap : null,
      excludeSemantics: semanticLabel != null,
      child: GestureDetector(
        // Görünen hapın dışındaki 3 px'lik şerit de dokunmayı yakalar.
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: tapPadding),
          child: Material(
            color: bg,
            shape: StadiumBorder(side: BorderSide(color: border)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: SizedBox(
                height: height,
                child: Padding(
                  padding: EdgeInsets.only(left: icon != null ? 10 : 14, right: trailing != null ? 8 : 14),
                  child: ConstrainedBox(
                    // Yatay listede genişlik sınırsız gelir; uzun metin kısaltılır.
                    constraints: const BoxConstraints(maxWidth: maxWidth),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          GlyphIcon(icon!, size: 18, color: iconColor),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: MediaQuery.withClampedTextScaling(
                            maxScaleFactor: 1.3,
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelLarge?.copyWith(color: fg, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                        if (trailing != null) ...[const SizedBox(width: 6), trailing!],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Liste üstündeki yatay şerit: "Filtre" düğmesi + çoklu seçimli kategoriler.
class CategoryFilterBar extends StatelessWidget {
  const CategoryFilterBar({
    super.key,
    required this.filter,
    required this.onToggleCategory,
    required this.onOpenFilters,
  });

  final ItemFilter filter;
  final ValueChanged<String> onToggleCategory;
  final VoidCallback onOpenFilters;

  /// Şeridin toplam yüksekliği (hap + dokunma payı + dikey boşluk).
  static const double extent = FilterPill.height + 2 * FilterPill.tapPadding + 2 * 6;

  @override
  Widget build(BuildContext context) {
    final count = filter.sheetFilterCount;
    final children = <Widget>[
      FilterPill(
        label: 'Filtre',
        icon: const AppGlyph.icon(AppIcons.filter),
        selected: count > 0,
        onTap: onOpenFilters,
        semanticLabel: count > 0 ? 'Filtre, $count etkin' : 'Filtre',
        trailing: count > 0 ? _CountDot(count: count) : null,
      ),
      Center(
        child: Container(
          width: 1,
          height: 24,
          margin: const EdgeInsets.symmetric(horizontal: Gap.xs),
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      for (final c in Category.all)
        FilterPill(
          key: ValueKey('cat-${c.id}'),
          label: c.name,
          icon: c.glyph,
          selected: filter.categories.contains(c.id),
          onTap: () => onToggleCategory(c.id),
        ),
    ];

    return SizedBox(
      height: extent,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: 6),
        itemCount: children.length,
        separatorBuilder: (_, i) => SizedBox(width: i == 0 || i == 1 ? 0 : Gap.sm),
        itemBuilder: (_, i) => children[i],
      ),
    );
  }
}

class _CountDot extends StatelessWidget {
  const _CountDot({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: FilterPill.selectedForeground(context),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$count',
        style: TextStyle(
          color: FilterPill.selectedBackground(context),
          fontSize: 12,
          fontWeight: FontWeight.w800,
          height: 1.1,
        ),
      ),
    );
  }
}
