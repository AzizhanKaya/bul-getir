import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/glyph_icon.dart';
import '../../data/models/category.dart';
import '../../data/models/item.dart';

/// iOS Haritalar işaretçisi gibi balon: renkli damla, içinde beyaz glif.
/// Ucu widget'ın alt ortasındadır.
class PinBalloon extends StatelessWidget {
  const PinBalloon({super.key, required this.color, required this.glyph, this.width = 34});

  final Color color;
  final AppGlyph glyph;

  /// Balonun genişliği; yükseklik bundan türetilir.
  final double width;

  static const double aspect = 44 / 34;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: width * aspect,
      child: CustomPaint(
        painter: _BalloonPainter(color: color),
        child: Align(
          alignment: Alignment.topCenter,
          child: SizedBox.square(
            dimension: width,
            child: Center(child: GlyphIcon(glyph, size: width * 0.5, color: Colors.white)),
          ),
        ),
      ),
    );
  }
}

/// İlan iğnesi: türe göre renkli balon (Kayıp turuncu, Bulundu camgöbeği),
/// içinde kategori glifi. Seçilince büyür.
class ItemPin extends StatelessWidget {
  const ItemPin({super.key, required this.item, required this.selected, required this.onTap});

  final Item item;
  final bool selected;
  final VoidCallback onTap;

  /// `Marker` kutusu; seçili (büyütülmüş) iğne de sığar.
  static const Size markerSize = Size(48, 64);
  static const double width = 34;
  static const double selectedScale = 1.3;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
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
            duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: PinBalloon(color: p.forType(item.type), glyph: Category.glyphForItem(item)),
          ),
        ),
      ),
    );
  }
}

class _BalloonPainter extends CustomPainter {
  _BalloonPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const ring = 1.5;
    const inset = ring / 2 + 0.5;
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

    // Harita karoları üzerinde okunabilirlik için hafif gölge ve ince beyaz kenar.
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
  bool shouldRepaint(covariant _BalloonPainter old) => old.color != color;
}

/// Kullanıcının konumu: iOS'taki gibi beyaz halkalı vurgu rengi nokta.
class MyLocationDot extends StatelessWidget {
  const MyLocationDot({super.key});

  static const double size = 44;

  @override
  Widget build(BuildContext context) {
    final color = AppPalette.of(context).tint;
    return Semantics(
      label: 'Konumunuz',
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

/// Konum işareti (ilan glifi olmadan): yer gösteren balon.
const AppGlyph placeGlyph = AppGlyph.icon(AppIcons.placeFill);
