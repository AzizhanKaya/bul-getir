import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// iOS kaydırma eylemi: satırın arkasında, sağa yaslı ikon ve etiketle
/// kırmızı (yıkıcı) zemin.
class SwipeBackground extends StatelessWidget {
  const SwipeBackground({super.key, required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return ColoredBox(
      color: p.danger,
      child: Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Gap.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22, color: Colors.white),
              const SizedBox(height: 3),
              Text(label, style: AppText.footnote.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}
