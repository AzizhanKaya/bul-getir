import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/category.dart';
import '../../data/models/item.dart';
import '../../core/widgets/glyph_icon.dart';

/// İlan iğnesi: türe göre renkli (Kayıp turuncu, Bulundu mavi) damla, içinde
/// kategori ikonu. Seçilince büyür.
class ItemPin extends StatelessWidget {
  const ItemPin({super.key, required this.item, required this.selected, required this.onTap});

  final Item item;
  final bool selected;
  final VoidCallback onTap;

  /// `Marker` kutusu; seçili (büyütülmüş) iğne de sığar.
  static const Size markerSize = Size(48, 64);
  static const Size pinSize = Size(34, 44);
  static const double selectedScale = 1.3;

  @override
  Widget build(BuildContext context) {
    final glyph = Category.glyphForItem(item);
    return Semantics(
      button: true,
      selected: selected,
      label: '${item.type.label}: ${item.title}',
      excludeSemantics: true,
      onTap: onTap,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedScale(
            scale: selected ? selectedScale : 1,
            alignment: Alignment.bottomCenter,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutBack,
            child: SizedBox.fromSize(
              size: pinSize,
              child: CustomPaint(
                painter: _PinPainter(color: AppColors.forType(item.type), ring: selected ? 3 : 2),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox.square(
                    dimension: pinSize.width,
                    child: GlyphIcon(glyph, size: 17, color: Colors.white),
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

class _PinPainter extends CustomPainter {
  _PinPainter({required this.color, required this.ring});

  final Color color;
  final double ring;

  @override
  void paint(Canvas canvas, Size size) {
    final inset = ring / 2 + 0.5;
    final cx = size.width / 2;
    final r = size.width / 2 - inset;
    final cy = r + inset;
    final tipY = size.height - inset;
    final neck = (tipY - cy) * 0.35;

    final path = Path()
      ..moveTo(cx, tipY)
      ..cubicTo(cx - r * 0.25, tipY - neck, cx - r, cy + r * 0.75, cx - r, cy)
      ..arcToPoint(Offset(cx + r, cy), radius: Radius.circular(r))
      ..cubicTo(cx + r, cy + r * 0.75, cx + r * 0.25, tipY - neck, cx, tipY)
      ..close();

    // Harita karoları üzerinde okunabilirlik için hafif gölge.
    canvas.drawShadow(path, Colors.black, 2, false);
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = ring,
    );
  }

  @override
  bool shouldRepaint(covariant _PinPainter old) => old.color != color || old.ring != ring;
}

/// Kullanıcının konumu: halkalı nokta.
class MyLocationDot extends StatelessWidget {
  const MyLocationDot({super.key});

  static const double size = 44;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Semantics(
      label: 'Konumun',
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.18), shape: BoxShape.circle),
        child: Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
          ),
        ),
      ),
    );
  }
}
