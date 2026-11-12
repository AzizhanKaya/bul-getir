import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../data/models/conversation.dart';

/// Mesajlar listesindeki tek sohbet satırı.
class ConversationTile extends StatelessWidget {
  const ConversationTile({
    super.key,
    required this.conversation,
    required this.me,
    this.onTap,
    this.now,
  });

  final Conversation conversation;

  /// Oturum açan kullanıcının id'si.
  final String me;
  final VoidCallback? onTap;

  /// Testler için sabit "şimdi".
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final c = conversation;
    final name = c.otherUserName(me);
    final unread = c.unreadFor(me);
    final hasUnread = unread > 0;
    final mine = c.lastSenderId == me;
    final preview = c.lastMessage.trim().replaceAll(RegExp(r'\s+'), ' ');
    final isTag = c.subjectType == 'tag';

    return Semantics(
      button: true,
      label: '$name, ${isTag ? 'QR etiket' : 'ilan'}: ${c.subjectTitle}. '
          '${mine ? 'Sen: ' : ''}$preview${hasUnread ? '. $unread okunmamış mesaj' : ''}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: Gap.md),
          child: Row(
            children: [
              UserAvatar(name: name, size: 48),
              const SizedBox(width: Gap.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: hasUnread ? FontWeight.w800 : FontWeight.w600,
                            ),
                          ),
                        ),
                        if (c.lastMessageAt != null) ...[
                          const SizedBox(width: Gap.sm),
                          Text(
                            Fmt.chatTime(c.lastMessageAt!, now: now),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: hasUnread ? scheme.primary : scheme.onSurfaceVariant,
                              fontWeight: hasUnread ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(isTag ? Icons.qr_code_2_rounded : Icons.inventory_2_outlined,
                            size: 14, color: scheme.onSurfaceVariant),
                        const SizedBox(width: Gap.xs),
                        Expanded(
                          child: Text(
                            c.subjectTitle.isEmpty ? (isTag ? 'QR etiket' : 'İlan') : c.subjectTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: Gap.xs),
                    Row(
                      children: [
                        Expanded(
                          child: Text.rich(
                            TextSpan(children: [
                              if (mine)
                                TextSpan(
                                  text: 'Sen: ',
                                  style: TextStyle(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w600),
                                ),
                              TextSpan(text: preview),
                            ]),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: hasUnread ? scheme.onSurface : scheme.onSurfaceVariant,
                              fontWeight: hasUnread ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                        ),
                        if (hasUnread) ...[
                          const SizedBox(width: Gap.sm),
                          UnreadCountBadge(count: unread),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Okunmamış sayısı rozeti.
class UnreadCountBadge extends StatelessWidget {
  const UnreadCountBadge({super.key, required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(999)),
      child: Text(
        count > 99 ? '99+' : '$count',
        style: TextStyle(color: scheme.onPrimary, fontSize: 11, fontWeight: FontWeight.w800, height: 1),
      ),
    );
  }
}
