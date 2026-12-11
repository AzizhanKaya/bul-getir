import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/glyph_icon.dart';
import '../../../data/models/category.dart';

/// Kategori seçimi: glif ve adla üç sütunlu hücreler. Seçili hücre vurgu
/// renginde kenarlık ve açık vurgu zemini alır.
class CategoryPicker extends StatelessWidget {
  const CategoryPicker({
    super.key,
    required this.selected,
    required this.onSelected,
    this.errorText,
  });

  final String? selected;
  final ValueChanged<String> onSelected;
  final String? errorText;

  static const int _columns = 3;

  @override
  Widget build(BuildContext context) {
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
                      key: ValueKey('category-${c.id}'),
                      category: c,
                      selected: c.id == selected,
                      onTap: () => onSelected(c.id),
                    ),
                  ),
              ],
            ),
            if (errorText != null)
              Padding(
                padding: const EdgeInsets.only(left: Gap.xs, top: Gap.sm),
                child: InlineError(errorText!),
              ),
          ],
        );
      },
    );
  }
}

class _CategoryTile extends StatefulWidget {
  const _CategoryTile({super.key, required this.category, required this.selected, required this.onTap});

  final Category category;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_CategoryTile> createState() => _CategoryTileState();
}

class _CategoryTileState extends State<_CategoryTile> {
  bool _pressed = false;

  void _set(bool v) {
    if (v != _pressed) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final selected = widget.selected;
    return Semantics(
      selected: selected,
      button: true,
      label: widget.category.name,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: widget.onTap,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        child: AnimatedOpacity(
          opacity: _pressed ? 0.6 : 1,
          duration: const Duration(milliseconds: 100),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            constraints: const BoxConstraints(minHeight: 80),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: Gap.md),
            decoration: BoxDecoration(
              color: selected ? p.tintSoft : p.cell,
              borderRadius: BorderRadius.circular(Gap.radius),
              border: Border.all(color: selected ? p.tint : p.cell, width: 1.5),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GlyphIcon(widget.category.glyph, size: 26, color: selected ? p.tint : p.secondaryLabel),
                const SizedBox(height: 6),
                Text(
                  widget.category.name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.footnote.copyWith(
                    color: selected ? p.tint : p.label,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Satır içi doğrulama mesajı: ünlem ve hata rengi.
class InlineError extends StatelessWidget {
  const InlineError(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(AppIcons.error, size: 14, color: p.danger),
          ),
          const SizedBox(width: Gap.xs),
          Expanded(child: Text(text, style: AppText.footnote.copyWith(color: p.danger))),
        ],
      ),
    );
  }
}
