import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../data/models/app_notification.dart';
import '../../chat/widgets/conversation_tile.dart' show UnreadDot, kUnreadGutter;

/// Bildirim merkezindeki tek satır: türe göre yuvarlak ikon, başlık, iki
/// satırlık metin ve saat; okunmamışsa solda vurgu noktası.
class NotificationTile extends StatelessWidget {
  const NotificationTile({
    super.key,
    required this.notification,
    this.onTap,
    this.onDelete,
    this.separator = true,
  });

  final AppNotification notification;
  final VoidCallback? onTap;

  /// VoiceOver için "Sil" eylemi (kaydırarak silmenin karşılığı).
  final VoidCallback? onDelete;

  /// Metin hizasından başlayan alt ayırıcı.
  final bool separator;

  static const double iconSize = 36;

  static IconData iconFor(NotificationKind kind) => switch (kind) {
        NotificationKind.match => AppIcons.match,
        NotificationKind.message => AppIcons.chatFill,
        NotificationKind.tagScan => AppIcons.qr,
        NotificationKind.system => AppIcons.info,
      };

  /// İkon ve zemin rengi. Çivit yalnızca eşleşmeye ayrılmıştır.
  static (Color, Color) colorsFor(NotificationKind kind, AppPalette p) => switch (kind) {
        NotificationKind.match => (p.match, p.matchSoft),
        NotificationKind.message => (p.tint, p.tintSoft),
        NotificationKind.tagScan => (p.found, p.foundSoft),
        NotificationKind.system => (p.secondaryLabel, p.tertiaryFill),
      };

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final n = notification;
    final unread = !n.isRead;
    final (fg, bg) = colorsFor(n.kind, p);
    final time = Fmt.time(n.createdAt);

    return Semantics(
      button: onTap != null,
      label: '${unread ? 'Okunmamış. ' : ''}${n.title}. ${n.body.isEmpty ? '' : '${n.body}. '}$time',
      customSemanticsActions: onDelete == null ? null : {const CustomSemanticsAction(label: 'Sil'): onDelete!},
      excludeSemantics: true,
      child: Material(
        color: p.background,
        child: InkWell(
          onTap: onTap,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: kUnreadGutter,
                child: unread
                    ? const Padding(padding: EdgeInsets.only(top: 16), child: Center(child: UnreadDot()))
                    : null,
              ),
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Container(
                  width: iconSize,
                  height: iconSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                  child: Icon(iconFor(n.kind), size: 18, color: fg),
                ),
              ),
              const SizedBox(width: Gap.md),
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: separator ? Border(bottom: BorderSide(color: p.separator, width: 0.5)) : null,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: iconSize + 20),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(0, 10, Gap.page, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Expanded(
                                child: Text(
                                  n.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.headline.copyWith(color: p.label),
                                ),
                              ),
                              const SizedBox(width: Gap.sm),
                              Text(time, style: AppText.footnote.copyWith(color: p.secondaryLabel)),
                            ],
                          ),
                          if (n.body.isNotEmpty) ...[
                            const SizedBox(height: 1),
                            Text(
                              n.body,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.subheadline.copyWith(color: p.secondaryLabel),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
