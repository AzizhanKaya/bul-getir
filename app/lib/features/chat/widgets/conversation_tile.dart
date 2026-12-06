import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../data/models/conversation.dart';
import '../../../data/models/item.dart' show ItemType;

/// Satırın solundaki okunmamış noktası için ayrılan boşluk (Mail gibi).
const double kUnreadGutter = 20;

/// Okunmamış noktası (vurgu renginde, 10 pt).
class UnreadDot extends StatelessWidget {
  const UnreadDot({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('unread-dot'),
      width: 10,
      height: 10,
      decoration: BoxDecoration(color: AppPalette.of(context).tint, shape: BoxShape.circle),
    );
  }
}

/// Mesajlar listesindeki tek sohbet satırı (iOS Mesajlar düzeni): avatar, ad,
/// konu satırı, iki satırlık son mesaj; sağda saat ve ok.
class ConversationTile extends StatelessWidget {
  const ConversationTile({
    super.key,
    required this.conversation,
    required this.me,
    this.onTap,
    this.now,
    this.itemType,
    this.separator = true,
  });

  final Conversation conversation;

  /// Oturum açan kullanıcının id'si.
  final String me;
  final VoidCallback? onTap;

  /// Testler için sabit "şimdi".
  final DateTime? now;

  /// Konu bir ilansa ve türü biliniyorsa konu ikonunu belirler.
  final ItemType? itemType;

  /// Metin hizasından başlayan alt ayırıcı.
  final bool separator;

  static const double avatarSize = 44;

  /// Ayırıcının ve metnin soldan başladığı nokta.
  static const double textInset = kUnreadGutter + avatarSize + Gap.md;

  IconData get _subjectIcon {
    if (conversation.subjectType == 'tag') return AppIcons.qr;
    return switch (itemType) {
      ItemType.lost => AppIcons.lost,
      ItemType.found => AppIcons.found,
      null => AppIcons.listing,
    };
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final c = conversation;
    final name = c.otherUserName(me);
    final unread = c.unreadFor(me);
    final hasUnread = unread > 0;
    final mine = c.lastSenderId == me;
    final preview = c.lastMessage.trim().replaceAll(RegExp(r'\s+'), ' ');
    final isTag = c.subjectType == 'tag';
    final subject = c.subjectTitle.isEmpty ? (isTag ? 'QR etiket' : 'İlan') : c.subjectTitle;
    final secondary = AppText.subheadline.copyWith(color: p.secondaryLabel);

    return Semantics(
      button: onTap != null,
      label: '${hasUnread ? 'Okunmamış. ' : ''}$name, ${isTag ? 'QR etiket' : 'ilan'}: $subject. '
          '${mine ? 'Siz: ' : ''}$preview'
          '${c.lastMessageAt != null ? ', ${Fmt.chatTime(c.lastMessageAt!, now: now)}' : ''}'
          '${hasUnread ? '. $unread okunmamış mesaj' : ''}',
      excludeSemantics: true,
      child: Material(
        color: p.background,
        child: InkWell(
          onTap: onTap,
          child: Row(
            children: [
              SizedBox(
                width: kUnreadGutter,
                child: hasUnread ? const Center(child: UnreadDot()) : null,
              ),
              UserAvatar(name: name, size: avatarSize),
              const SizedBox(width: Gap.md),
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: separator ? Border(bottom: BorderSide(color: p.separator, width: 0.5)) : null,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(0, 10, Gap.page, 10),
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
                                style: AppText.headline.copyWith(color: p.label),
                              ),
                            ),
                            if (c.lastMessageAt != null) ...[
                              const SizedBox(width: Gap.sm),
                              Text(
                                Fmt.chatTime(c.lastMessageAt!, now: now),
                                style: AppText.footnote.copyWith(color: p.secondaryLabel),
                              ),
                            ],
                            const SizedBox(width: Gap.xs),
                            Icon(AppIcons.forward, size: 14, color: p.tertiaryLabel),
                          ],
                        ),
                        const SizedBox(height: 1),
                        Row(
                          children: [
                            Icon(_subjectIcon, size: 13, color: p.secondaryLabel),
                            const SizedBox(width: Gap.xs),
                            Expanded(
                              child: Text(
                                subject,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.footnote.copyWith(color: p.secondaryLabel),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text.rich(
                          TextSpan(children: [
                            if (mine) const TextSpan(text: 'Siz: '),
                            TextSpan(text: preview),
                          ]),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: secondary,
                        ),
                      ],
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
