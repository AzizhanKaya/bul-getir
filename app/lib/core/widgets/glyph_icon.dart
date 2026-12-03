import 'package:material_ui/material_ui.dart';

part 'glyph_data.dart';

/// CupertinoIcons'ta karşılığı olmayan, aynı çizgi ağırlığında elle çizilmiş glifler.
enum CustomGlyph { key, wallet, tshirt, backpack }

/// Uygulamadaki her ikon: ya bir [IconData] (CupertinoIcons) ya da [CustomGlyph].
@immutable
class AppGlyph {
  const AppGlyph.icon(IconData this.icon) : custom = null;
  const AppGlyph.custom(CustomGlyph this.custom) : icon = null;

  final IconData? icon;
  final CustomGlyph? custom;

  @override
  bool operator ==(Object other) => other is AppGlyph && other.icon == icon && other.custom == custom;

  @override
  int get hashCode => Object.hash(icon, custom);
}

/// [AppGlyph]'ı `Icon` gibi çizer; boyut ve renk `IconTheme`'den gelir.
class GlyphIcon extends StatelessWidget {
  const GlyphIcon(this.glyph, {super.key, this.size, this.color, this.semanticLabel});

  final AppGlyph glyph;
  final double? size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    if (glyph.icon != null) {
      return Icon(glyph.icon, size: size, color: color, semanticLabel: semanticLabel);
    }
    final theme = IconTheme.of(context);
    final s = size ?? theme.size ?? 24;
    final c = color ?? theme.color ?? const Color(0xFF000000);
    final painted = SizedBox.square(
      dimension: s,
      child: CustomPaint(painter: _GlyphPainter(glyph.custom!, c)),
    );
    if (semanticLabel == null) return ExcludeSemantics(child: painted);
    return Semantics(label: semanticLabel, child: painted);
  }
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.glyph, this.color);
  final CustomGlyph glyph;
  final Color color;

  // CupertinoIcons glifleri kutunun yaklaşık %86'sını kaplar; aynı optik boyut için ölçeklenir.
  static const double _inset = 0.07;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width * (1 - 2 * _inset) / 28.0;
    final offset = size.width * _inset;
    final path = Path()..fillType = PathFillType.nonZero;
    for (final c in _glyphContours[glyph]!) {
      path.moveTo(offset + c[0] * scale, offset + c[1] * scale);
      for (var i = 2; i < c.length; i += 2) {
        path.lineTo(offset + c[i] * scale, offset + c[i + 1] * scale);
      }
      path.close();
    }
    canvas.drawPath(path, Paint()..color = color..isAntiAlias = true);
  }

  @override
  bool shouldRepaint(covariant _GlyphPainter old) => old.glyph != glyph || old.color != color;
}
