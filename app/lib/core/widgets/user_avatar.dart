import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Baş harfli yuvarlak avatar. Renk isme göre sabit seçilir.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.name, this.size = 40});
  final String name;
  final double size;

  static const _palette = [
    AppColors.navy, AppColors.found, AppColors.lost, AppColors.resolved,
    Color(0xFF7A5AC8), Color(0xFFB0476B),
  ];

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final color = _palette[name.hashCode.abs() % _palette.length];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Text(
        _initials,
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: size * 0.38),
      ),
    );
  }
}
