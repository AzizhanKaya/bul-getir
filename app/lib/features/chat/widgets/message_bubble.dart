import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/chat_message.dart';
import '../../../data/models/item.dart' show SyncStatus;

/// Aynı kişinin art arda (5 dakika içinde, aynı gün) yazdığı mesajlar tek
/// grup sayılır. [m] grubun son mesajıysa `true`.
bool isGroupTail(ChatMessage m, ChatMessage? next) =>
    next == null ||
    next.senderId != m.senderId ||
    next.createdAt.day != m.createdAt.day ||
    next.createdAt.difference(m.createdAt) > const Duration(minutes: 5);

/// Sohbet balonu. Benim mesajlarım sağda ve vurgu renginde, karşı tarafınkiler
/// solda. [tail] grubun son balonudur: gönderen tarafındaki alt köşe küçülür
/// ve altında saat gösterilir.
class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.isMine,
    this.tail = true,
    this.onRetry,
  });

  final ChatMessage message;
  final bool isMine;
  final bool tail;

  /// Gönderilemeyen mesaj için "Tekrar dene".
  final VoidCallback? onRetry;

  static const double radius = 18;
  static const double tailRadius = 4;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bg = isMine ? scheme.primary : scheme.surfaceContainerHigh;
    final fg = isMine ? scheme.onPrimary : scheme.onSurface;
    const r = Radius.circular(radius);
    const small = Radius.circular(tailRadius);
    final shape = BorderRadius.only(
      topLeft: r,
      topRight: r,
      bottomLeft: tail && !isMine ? small : r,
      bottomRight: tail && isMine ? small : r,
    );
    final failed = message.syncStatus == SyncStatus.error;
    final pending = message.syncStatus == SyncStatus.pending;
    final maxWidth = MediaQuery.sizeOf(context).width * 0.78;

    final bubble = Semantics(
      label: '${isMine ? 'Sen' : 'Karşı taraf'}: ${message.text}, ${Fmt.time(message.createdAt)}'
          '${failed ? ', gönderilemedi' : pending ? ', gönderiliyor' : ''}',
      excludeSemantics: true,
      child: GestureDetector(
        onLongPress: () => _copy(context),
        child: Container(
          constraints: BoxConstraints(maxWidth: maxWidth),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: shape,
            border: failed ? Border.all(color: scheme.error) : null,
          ),
          child: Text(message.text, style: theme.textTheme.bodyMedium?.copyWith(color: fg, height: 1.3)),
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: tail ? Gap.sm : 2),
      child: Column(
        crossAxisAlignment: isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Opacity(opacity: pending ? 0.8 : 1, child: bubble),
          if (failed)
            _RetryButton(onTap: onRetry)
          else if (tail || pending)
            Padding(
              padding: const EdgeInsets.only(top: 3, left: 4, right: 4),
              child: _Meta(time: message.createdAt, pending: pending),
            ),
        ],
      ),
    );
  }

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: message.text));
    if (!context.mounted) return;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Mesaj kopyalandı')));
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.time, required this.pending});
  final DateTime time;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final style = theme.textTheme.labelSmall?.copyWith(color: muted, fontWeight: FontWeight.w500);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (pending) ...[
          Icon(Icons.schedule_rounded, size: 12, color: muted, semanticLabel: 'Gönderiliyor'),
          const SizedBox(width: 3),
        ],
        Text(Fmt.time(time), style: style),
      ],
    );
  }
}

class _RetryButton extends StatelessWidget {
  const _RetryButton({required this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.error;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Gap.radiusSm),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.xs),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline_rounded, size: 14, color: color),
                const SizedBox(width: 4),
                Text('Gönderilemedi. Tekrar dene',
                    style: theme.textTheme.labelSmall?.copyWith(color: color, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
