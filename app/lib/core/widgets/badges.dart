import 'package:material_ui/material_ui.dart';

import '../../data/models/item.dart';
import '../theme/app_theme.dart';

/// "Kayıp" / "Bulundu" etiketi.
class TypeBadge extends StatelessWidget {
  const TypeBadge(this.type, {super.key, this.dense = false});
  final ItemType type;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.forType(type);
    return _Pill(
      label: type.label,
      fg: color,
      bg: AppColors.softForType(type, Theme.of(context).brightness),
      icon: type == ItemType.lost ? Icons.search_rounded : Icons.volunteer_activism_rounded,
      dense: dense,
    );
  }
}

/// "Teslim edildi" etiketi (açık ilanlarda gösterilmez).
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key, this.dense = false});
  final ItemStatus status;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    if (status == ItemStatus.open) return const SizedBox.shrink();
    final dark = Theme.of(context).brightness == Brightness.dark;
    return _Pill(
      label: status.label,
      fg: AppColors.resolved,
      bg: dark ? AppColors.resolvedSoftDark : AppColors.resolvedSoft,
      icon: Icons.check_circle_rounded,
      dense: dense,
    );
  }
}

/// Eşitleme bekleyen kayıt için küçük gösterge.
class PendingBadge extends StatelessWidget {
  const PendingBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: 'İnternet gelince gönderilecek',
      child: Icon(Icons.cloud_upload_outlined, size: 16, color: scheme.onSurfaceVariant),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.fg, required this.bg, required this.icon, required this.dense});
  final String label;
  final Color fg;
  final Color bg;
  final IconData icon;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: dense ? 6 : 8, vertical: dense ? 2 : 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: dense ? 12 : 14, color: fg),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  color: fg, fontSize: dense ? 11 : 12, fontWeight: FontWeight.w700, letterSpacing: 0.1)),
        ],
      ),
    );
  }
}
