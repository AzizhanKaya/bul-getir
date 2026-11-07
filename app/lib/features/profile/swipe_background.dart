import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// Sola kaydırınca kartın arkasında görünen kırmızı silme zemini.
class SwipeBackground extends StatelessWidget {
  const SwipeBackground({super.key, required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: Gap.xl),
      decoration: BoxDecoration(
        color: AppColors.danger,
        borderRadius: BorderRadius.circular(Gap.radius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          const SizedBox(width: Gap.sm),
          Icon(icon, color: Colors.white),
        ],
      ),
    );
  }
}
