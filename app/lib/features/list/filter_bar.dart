import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/glyph_icon.dart';
import '../../data/models/category.dart';
import '../items/widgets/ios_controls.dart';
import 'item_filter.dart';

/// Liste üstündeki yatay şerit: önce "Filtre" (etkin filtre sayısıyla),
/// ardından çoklu seçimli kategoriler.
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

  static const double extent = CapsuleChip.extent;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final count = filter.sheetFilterCount;
    final children = <Widget>[
      CapsuleChip(
        label: 'Filtre',
        glyph: const AppGlyph.icon(AppIcons.filter),
        selected: count > 0,
        onTap: onOpenFilters,
        semanticLabel: count > 0 ? 'Filtre, $count etkin' : 'Filtre',
        trailing: count > 0 ? _CountBadge(count: count) : null,
      ),
      Center(
        child: Container(
          width: 0.5,
          height: 20,
          margin: const EdgeInsets.symmetric(horizontal: Gap.sm),
          color: p.separator,
        ),
      ),
      for (final c in Category.all)
        CapsuleChip(
          key: ValueKey('cat-${c.id}'),
          label: c.name,
          glyph: c.glyph,
          selected: filter.categories.contains(c.id),
          onTap: () => onToggleCategory(c.id),
        ),
    ];

    return SizedBox(
      height: extent,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Gap.page),
        itemCount: children.length,
        separatorBuilder: (_, i) => SizedBox(width: i <= 1 ? 0 : Gap.sm),
        itemBuilder: (_, i) => children[i],
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: p.onTint, borderRadius: BorderRadius.circular(10)),
      child: Text(
        '$count',
        style: AppText.caption1.copyWith(color: p.tintFill, fontWeight: FontWeight.w700, height: 1.1),
      ),
    );
  }
}
