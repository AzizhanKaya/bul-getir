import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/app_notification.dart';

/// Bildirim merkezindeki tek satır: türe göre ikon, başlık, metin, saat ve
/// okunmamışsa nokta.
class NotificationTile extends StatelessWidget {
  const NotificationTile({super.key, required this.notification, this.onTap, this.accent});

  final AppNotification notification;
  final VoidCallback? onTap;

  /// İkon rengi (eşleşmelerde ilan türüne göre turuncu/mavi).
  final Color? accent;

  static IconData iconFor(NotificationKind kind) => switch (kind) {
        NotificationKind.match => Icons.auto_awesome_rounded,
        NotificationKind.message => Icons.chat_bubble_outline_rounded,
        NotificationKind.tagScan => Icons.qr_code_2_rounded,
        NotificationKind.system => Icons.notifications_none_rounded,
      };

  static Color colorFor(NotificationKind kind, ColorScheme scheme) => switch (kind) {
        NotificationKind.match => AppColors.lost,
        NotificationKind.message => scheme.primary,
        NotificationKind.tagScan => AppColors.resolved,
        NotificationKind.system => scheme.onSurfaceVariant,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final n = notification;
    final unread = !n.isRead;
    final color = accent ?? colorFor(n.kind, scheme);

    return Semantics(
      button: onTap != null,
      label: '${unread ? 'Okunmamış. ' : ''}${n.title}. ${n.body}. ${Fmt.time(n.createdAt)}',
      excludeSemantics: true,
      child: Material(
        color: unread ? scheme.primary.withValues(alpha: 0.05) : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: Gap.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.14), shape: BoxShape.circle),
                  child: Icon(iconFor(n.kind), size: 20, color: color),
                ),
                const SizedBox(width: Gap.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              n.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: unread ? FontWeight.w800 : FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: Gap.sm),
                          Text(Fmt.time(n.createdAt), style: theme.textTheme.labelSmall),
                        ],
                      ),
                      if (n.body.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          n.body,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: unread ? scheme.onSurface : scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: Gap.sm),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: unread
                      ? Container(
                          key: const ValueKey('unread-dot'),
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(color: scheme.primary, shape: BoxShape.circle),
                        )
                      : const SizedBox(width: 8, height: 8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
