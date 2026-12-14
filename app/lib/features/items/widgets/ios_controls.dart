import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoButton,
        CupertinoDatePicker,
        CupertinoDatePickerMode,
        CupertinoSlidingSegmentedControl,
        DatePickerDateOrder,
        showCupertinoModalPopup;
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glyph_icon.dart';

// İlan akışındaki ekranların (liste, form, harita) ortak iOS denetimleri.

/// iOS kapsül seçim düğmesi (kategori, tarih, kampüs yeri).
///
/// Seçili değilken sistem dolgusu, seçiliyken vurgu rengi zemin ve beyaz
/// yazı. Görünen yükseklik 34 pt; üst/alt boşluk dokunma alanına dahildir
/// (44 pt). Basılınca iOS gibi solar; dalga efekti yoktur.
class CapsuleChip extends StatefulWidget {
  const CapsuleChip({
    super.key,
    required this.label,
    this.glyph,
    this.selected = false,
    this.onTap,
    this.trailing,
    this.semanticLabel,
    this.onMap = false,
  });

  final String label;
  final AppGlyph? glyph;
  final bool selected;
  final VoidCallback? onTap;
  final Widget? trailing;
  final String? semanticLabel;

  /// Harita üzerinde: seçili değilken opak hücre zemini (okunabilirlik için).
  final bool onMap;

  static const double height = 34;
  static const double tapPadding = 5;
  static const double extent = height + 2 * tapPadding;
  static const double maxWidth = 240;

  @override
  State<CapsuleChip> createState() => _CapsuleChipState();
}

class _CapsuleChipState extends State<CapsuleChip> {
  bool _pressed = false;

  void _setPressed(bool v) {
    if (_pressed != v && widget.onTap != null) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final selected = widget.selected;
    final bg = selected ? p.tintFill : (widget.onMap ? p.cell : p.tertiaryFill);
    final fg = selected ? p.onTint : p.label;
    final iconColor = selected ? p.onTint : p.secondaryLabel;

    return Semantics(
      button: true,
      selected: selected,
      label: widget.semanticLabel ?? widget.label,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: widget.onTap,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: CapsuleChip.tapPadding),
          child: AnimatedOpacity(
            opacity: _pressed ? 0.55 : 1,
            duration: const Duration(milliseconds: 120),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              height: CapsuleChip.height,
              padding: EdgeInsets.only(left: widget.glyph != null ? 10 : 14, right: widget.trailing != null ? 6 : 14),
              decoration: ShapeDecoration(
                color: bg,
                shape: StadiumBorder(
                  side: widget.onMap && !selected
                      ? BorderSide(color: p.separator, width: 0.5)
                      : BorderSide.none,
                ),
              ),
              child: ConstrainedBox(
                // Yatay listede genişlik sınırsız gelir; uzun metin kısaltılır.
                constraints: const BoxConstraints(maxWidth: CapsuleChip.maxWidth),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.glyph != null) ...[
                      GlyphIcon(widget.glyph!, size: 17, color: iconColor),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: MediaQuery.withClampedTextScaling(
                        maxScaleFactor: 1.3,
                        child: Text(
                          widget.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.subheadline.copyWith(
                            color: fg,
                            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    if (widget.trailing != null) ...[const SizedBox(width: 6), widget.trailing!],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// iOS bölümlü denetim: 36 pt yükseklik, alt başlık boyutunda yazı.
class IosSegmented<T extends Object> extends StatelessWidget {
  const IosSegmented({
    super.key,
    required this.groupValue,
    required this.children,
    required this.onChanged,
    this.backgroundColor,
    this.expand = true,
  });

  final T groupValue;
  final Map<T, Widget> children;
  final ValueChanged<T> onChanged;
  final Color? backgroundColor;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final control = CupertinoSlidingSegmentedControl<T>(
      groupValue: groupValue,
      backgroundColor: backgroundColor ?? p.tertiaryFill,
      onValueChanged: (v) {
        if (v != null) onChanged(v);
      },
      children: {
        for (final e in children.entries)
          e.key: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.xs, vertical: 7),
            child: DefaultTextStyle.merge(
              style: AppText.subheadline.copyWith(color: p.label, fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              child: e.value,
            ),
          ),
      },
    );
    // Bölümler eşit genişlikte, satırı doldurur.
    return expand ? SizedBox(width: double.infinity, child: control) : control;
  }
}

/// Gruplu hücre içinde metin hizasından başlayan ince ayırıcı.
class InsetDivider extends StatelessWidget {
  const InsetDivider({super.key, this.indent = Gap.lg});

  final double indent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsetsDirectional.only(start: indent),
      child: Container(height: 0.5, color: AppPalette.of(context).separator),
    );
  }
}

/// iOS sayfa tutamağı (alttan açılan sayfaların üstünde).
class SheetGrabber extends StatelessWidget {
  const SheetGrabber({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 36,
        height: 5,
        margin: const EdgeInsets.only(top: 6, bottom: 3),
        decoration: BoxDecoration(
          color: AppPalette.of(context).tertiaryLabel.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(2.5),
        ),
      ),
    );
  }
}

/// iOS tarih seçici: alttan açılan sayfada tekerlek ve "Tamam".
Future<DateTime?> showIosDatePicker(
  BuildContext context, {
  required String title,
  required DateTime initial,
  required DateTime minimum,
  required DateTime maximum,
}) {
  var value = initial;
  return showCupertinoModalPopup<DateTime>(
    context: context,
    builder: (ctx) {
      final p = AppPalette.of(ctx);
      return Container(
        decoration: BoxDecoration(
          color: p.cellElevated,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(Gap.radiusLg)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: Gap.minTap,
                child: Row(
                  children: [
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(horizontal: Gap.lg),
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: Text('Vazgeç', style: AppText.body.copyWith(color: p.tint)),
                    ),
                    Expanded(
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: AppText.headline.copyWith(color: p.label),
                      ),
                    ),
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(horizontal: Gap.lg),
                      onPressed: () => Navigator.of(ctx).pop(value),
                      child: Text('Tamam', style: AppText.headline.copyWith(color: p.tint)),
                    ),
                  ],
                ),
              ),
              Container(height: 0.5, color: p.separator),
              SizedBox(
                height: 216,
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.date,
                  initialDateTime: initial,
                  minimumDate: minimum,
                  maximumDate: maximum,
                  dateOrder: DatePickerDateOrder.dmy,
                  onDateTimeChanged: (d) => value = d,
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
