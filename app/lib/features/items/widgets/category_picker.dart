import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/category.dart';
import '../../../data/models/item.dart';
import '../../../core/widgets/glyph_icon.dart';

/// Kategori seçimi: ikonlu, üç sütunlu kutucuklar.
class CategoryPicker extends StatelessWidget {
  const CategoryPicker({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.type,
    this.errorText,
  });

  final String? selected;
  final ValueChanged<String> onSelected;

  /// Vurgu rengi ilan türüne göre seçilir.
  final ItemType type;
  final String? errorText;

  static const int _columns = 3;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = Gap.sm;
        final width = (constraints.maxWidth - spacing * (_columns - 1)) / _columns;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final c in Category.all)
                  SizedBox(
                    width: width,
                    child: _CategoryTile(
                      category: c,
                      selected: c.id == selected,
                      type: type,
                      hasError: errorText != null,
                      onTap: () => onSelected(c.id),
                    ),
                  ),
              ],
            ),
            if (errorText != null)
              Padding(
                padding: const EdgeInsets.only(left: Gap.md, top: 6),
                child: Text(
                  errorText!,
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    required this.selected,
    required this.type,
    required this.hasError,
    required this.onTap,
  });

  final Category category;
  final bool selected;
  final ItemType type;
  final bool hasError;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = AppColors.forType(type);
    final borderColor = selected
        ? accent
        : hasError
            ? scheme.error.withValues(alpha: 0.6)
            : scheme.outlineVariant;
    return Semantics(
      selected: selected,
      button: true,
      label: category.name,
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.softForType(type, theme.brightness) : scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Gap.radiusSm),
          side: BorderSide(color: borderColor, width: selected ? 1.5 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 84),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: Gap.md),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  GlyphIcon(category.glyph, size: 26, color: selected ? accent : scheme.onSurfaceVariant),
                  const SizedBox(height: 6),
                  Text(
                    category.name,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: scheme.onSurface,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
