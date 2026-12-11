import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// Harita üzerindeki 44 pt yuvarlak düğme: hücre zemini, vurgu rengi glif
/// (iOS Haritalar denetimleri gibi). Basılınca solar.
class MapRoundButton extends StatefulWidget {
  const MapRoundButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.busy = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool busy;

  static const double size = 44;

  @override
  State<MapRoundButton> createState() => _MapRoundButtonState();
}

class _MapRoundButtonState extends State<MapRoundButton> {
  bool _pressed = false;

  void _set(bool v) {
    if (v != _pressed) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final enabled = widget.onPressed != null && !widget.busy;
    return Tooltip(
      message: widget.tooltip,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: widget.tooltip,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? widget.onPressed : null,
          onTapDown: enabled ? (_) => _set(true) : null,
          onTapUp: enabled ? (_) => _set(false) : null,
          onTapCancel: () => _set(false),
          child: AnimatedOpacity(
            opacity: _pressed ? 0.6 : 1,
            duration: const Duration(milliseconds: 100),
            child: Container(
              width: MapRoundButton.size,
              height: MapRoundButton.size,
              decoration: ShapeDecoration(
                color: p.cell,
                shape: CircleBorder(side: BorderSide(color: p.separator, width: 0.5)),
              ),
              alignment: Alignment.center,
              child: widget.busy
                  ? const CupertinoActivityIndicator()
                  : Icon(widget.icon, size: 20, color: p.tint),
            ),
          ),
        ),
      ),
    );
  }
}

/// Harita üstünde okunur kalması için hücre zeminli kapsül (bilgi, bölümlü denetim).
class MapCapsule extends StatelessWidget {
  const MapCapsule({super.key, required this.child, this.padding = const EdgeInsets.all(3), this.radius = 12});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      padding: padding,
      decoration: ShapeDecoration(
        color: p.cell,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: BorderSide(color: p.separator, width: 0.5),
        ),
      ),
      child: child,
    );
  }
}
