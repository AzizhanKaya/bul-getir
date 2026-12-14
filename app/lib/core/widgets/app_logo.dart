import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../theme/app_theme.dart';
import 'app_icons.dart';

/// Uygulama simgesi: iOS ana ekran simgesi biçiminde (sürekli köşeli kare).
/// `assets/illustrations/logo.png` eklendiğinde o gösterilir; yoksa vurgu
/// renginde zemin üzerinde beyaz konum işareti.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 64});

  final double size;

  static const String asset = 'assets/illustrations/logo.png';

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.225);
    return ExcludeSemantics(
      child: ClipRSuperellipse(
        borderRadius: radius,
        child: SizedBox.square(
          dimension: size,
          child: Image.asset(
            asset,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (context, _, _) => _InterimMark(size: size),
          ),
        ),
      ),
    );
  }
}

class _InterimMark extends StatelessWidget {
  const _InterimMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return ColoredBox(
      color: p.tintFill,
      child: Center(
        child: Icon(AppIcons.placeFill, size: size * 0.5, color: p.onTint),
      ),
    );
  }
}

/// "Bul-Getir" yazısı (Title 1, kalın).
class AppWordmark extends StatelessWidget {
  const AppWordmark({super.key, this.style});

  /// Verilmezse Title 1.
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Text(
      AppConfig.appName,
      textAlign: TextAlign.center,
      style: (style ?? AppText.title1).copyWith(color: p.label),
    );
  }
}
