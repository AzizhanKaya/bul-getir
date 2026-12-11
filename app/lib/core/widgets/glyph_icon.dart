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

  // Her glif kendi sınırlarına göre ölçeklenip ortalanır: en uzun kenarı
  // kutunun %86'sı olur. CupertinoIcons glifleriyle aynı optik boyutu verir.
  static const double _fill = 0.86;
  static final Map<CustomGlyph, Path> _cache = {};

  static Path _unitPath(CustomGlyph g) => _cache.putIfAbsent(g, () {
        final path = Path()..fillType = PathFillType.nonZero;
        for (final c in _glyphContours[g]!) {
          path.moveTo(c[0], c[1]);
          for (var i = 2; i < c.length; i += 2) {
            path.lineTo(c[i], c[i + 1]);
          }
          path.close();
        }
        return path;
      });

  @override
  void paint(Canvas canvas, Size size) {
    final unit = _unitPath(glyph);
    final b = unit.getBounds();
    final scale = size.width * _fill / (b.width > b.height ? b.width : b.height);
    final dx = (size.width - b.width * scale) / 2 - b.left * scale;
    final dy = (size.height - b.height * scale) / 2 - b.top * scale;
    final m = Matrix4.identity()
      ..translateByDouble(dx, dy, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
    canvas.drawPath(unit.transform(m.storage), Paint()..color = color..isAntiAlias = true);
  }

  @override
  bool shouldRepaint(covariant _GlyphPainter old) => old.glyph != glyph || old.color != color;
}
