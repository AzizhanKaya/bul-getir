import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/chat_message.dart';
import '../../../data/models/item.dart' show SyncStatus;
import 'chat_day.dart';

/// Aynı kişinin zaman ayracı girmeden art arda yazdığı mesajlar tek grup
/// sayılır. [m] grubun son mesajıysa `true`.
bool isGroupTail(ChatMessage m, ChatMessage? next) =>
    next == null || next.senderId != m.senderId || startsTimeSection(m.createdAt, next.createdAt);

/// iMessage düzeninde sohbet balonu. Benim mesajlarım sağda ve vurgu
/// renginde, karşı tarafınkiler solda ve gri. [tail] grubun son balonudur:
/// gönderen tarafındaki alt köşe küçülür ve altından grup aralığı bırakılır.
class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.isMine,
    this.tail = true,
    this.showStatus = false,
    this.onRetry,
  });

  final ChatMessage message;
  final bool isMine;
  final bool tail;

  /// Benim son mesajımsa altında "Gönderiliyor…" durumu gösterilir.
  /// Gönderilemeyen mesajın durumu her zaman gösterilir.
  final bool showStatus;

  /// Gönderilemeyen mesaj için "Tekrar deneyin".
  final VoidCallback? onRetry;

  static const double radius = 18;
  static const double tailRadius = 6;

  /// Grup içindeki balonlar arası boşluk.
  static const double runGap = 2;

  /// Gruplar arası boşluk.
  static const double groupGap = 10;

  // iOS Mesajlar'daki gelen balon grileri.
  static const Color _incomingLight = Color(0xFFE9E9EB);
  static const Color _incomingDark = Color(0xFF26262A);

  /// Karşı tarafın balon rengi.
  static Color incomingColor(AppPalette p) => p.isDark ? _incomingDark : _incomingLight;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final bg = isMine ? p.tintFill : incomingColor(p);
    final fg = isMine ? p.onTint : p.label;
    const r = Radius.circular(radius);
    const small = Radius.circular(tailRadius);
    final shape = BorderRadius.only(
      topLeft: r,
      topRight: r,
      bottomLeft: tail && !isMine ? small : r,
      bottomRight: tail && isMine ? small : r,
    );
    final failed = isMine && message.syncStatus == SyncStatus.error;
    final pending = isMine && message.syncStatus == SyncStatus.pending;
    final maxWidth = MediaQuery.sizeOf(context).width * 0.75;

    final bubble = Semantics(
      label: '${isMine ? 'Siz' : 'Karşı taraf'}: ${message.text}, ${Fmt.time(message.createdAt)}'
          '${failed ? ', gönderilemedi' : pending ? ', gönderiliyor' : ''}',
      excludeSemantics: true,
      child: GestureDetector(
        onLongPress: () => _copy(context),
        onTap: failed ? onRetry : null,
        child: Container(
          constraints: BoxConstraints(maxWidth: maxWidth),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(color: bg, borderRadius: shape),
          child: Text(
            message.text,
            textWidthBasis: TextWidthBasis.longestLine,
            style: AppText.body.copyWith(color: fg),
          ),
        ),
      ),
    );

    Widget? status;
    if (failed) {
      status = _RetryButton(onTap: onRetry);
    } else if (pending && showStatus) {
      status = Padding(
        padding: const EdgeInsets.only(top: 3, right: Gap.xs),
        child: Text('Gönderiliyor…', style: AppText.caption1.copyWith(color: p.secondaryLabel)),
      );
    }

    return Padding(
      // Tekrar deneme satırı zaten 44 pt yüksekliğinde; ek boşluk bırakılmaz.
      padding: EdgeInsets.only(bottom: failed ? 0 : (tail ? groupGap : runGap)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [bubble, ?status],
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

/// "Gönderilemedi · Tekrar deneyin": kırmızı, dokunulabilir durum satırı.
class _RetryButton extends StatelessWidget {
  const _RetryButton({required this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Semantics(
      button: true,
      label: 'Gönderilemedi. Tekrar deneyin',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Gap.minTap, minWidth: Gap.minTap),
          child: Padding(
            padding: const EdgeInsets.only(top: 3, right: Gap.xs, left: Gap.xs),
            child: Text(
              'Gönderilemedi · Tekrar deneyin',
              style: AppText.caption1.copyWith(color: p.danger, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }
}
