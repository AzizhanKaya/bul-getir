import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_logo.dart';
import 'auth_widgets.dart';

/// Oturum durumu belirlenene kadar gösterilen açılış ekranı: sistem zemini,
/// ortada uygulama simgesi ve adı, altta etkinlik göstergesi.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return StatusBarStyle(
      child: Scaffold(
        backgroundColor: p.background,
        body: Stack(
          children: [
            const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppLogo(size: 88),
                  SizedBox(height: Gap.lg),
                  AppWordmark(),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: MediaQuery.paddingOf(context).bottom + 56,
              child: Semantics(
                label: 'Yükleniyor',
                child: const Center(child: CupertinoActivityIndicator()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
