import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/illustration.dart';
import '../../core/widgets/ios_page.dart';
import '../../core/widgets/section_header.dart';
import '../../data/models/app_notification.dart';
import '../../data/repositories/notification_repository.dart';
import '../chat/widgets/chat_day.dart';
import '../chat/widgets/conversation_tile.dart' show kUnreadGutter;
import 'widgets/notification_tile.dart';

/// Bildirim merkezi: eşleşmeler, mesajlar ve QR etiket bildirimleri, güne göre gruplu.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final NotificationRepository _repo = context.read<NotificationRepository>();
  late final Stream<List<AppNotification>> _notifications = _repo.watchAll();

  /// Kaydırılarak silinen ve akıştan henüz düşmemiş kayıtlar.
  final Set<String> _dismissed = {};

  void _open(AppNotification n) {
    if (!n.isRead) unawaited(_repo.markRead(n.id));
    final route = NotificationRepository.routeFor(n);
    if (route == '/notifications') return;
    context.push(route);
  }

  void _delete(AppNotification n) {
    setState(() => _dismissed.add(n.id));
    unawaited(_repo.delete(n.id));
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return StreamBuilder<List<AppNotification>>(
      stream: _notifications,
      builder: (context, snap) {
        final list = snap.data?.where((n) => !_dismissed.contains(n.id)).toList();
        final hasUnread = list?.any((n) => !n.isRead) ?? false;
        return LargeTitlePage(
          title: 'Bildirimler',
          grouped: false,
          trailing: [
            if (list != null && list.isNotEmpty)
              TextButton(
                onPressed: hasUnread ? () => unawaited(_repo.markAllRead()) : null,
                style: TextButton.styleFrom(
                  foregroundColor: p.tint,
                  disabledForegroundColor: p.tertiaryLabel,
                  padding: const EdgeInsets.symmetric(horizontal: Gap.sm),
                ),
                child: const Text('Tümünü okundu sayın'),
              ),
          ],
          slivers: [_body(snap, list)],
        );
      },
    );
  }

  Widget _body(AsyncSnapshot<List<AppNotification>> snap, List<AppNotification>? list) {
    if (snap.hasError) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: EmptyState(
          icon: AppIcons.warning,
          title: 'Bildirimler yüklenemedi',
          message: 'Bağlantınızı kontrol edip biraz sonra tekrar deneyin.',
        ),
      );
    }
    if (list == null) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: CupertinoActivityIndicator()),
      );
    }
    if (list.isEmpty) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: EmptyState(
          icon: AppIcons.bell,
          illustration: Illustrations.emptyNotifications,
          title: 'Henüz bildirim yok',
          message: 'Benzer bir ilan eklendiğinde, yeni mesaj geldiğinde ya da QR etiketiniz '
              'okutulduğunda burada görürsünüz.',
        ),
      );
    }

    final children = <Widget>[];
    for (var i = 0; i < list.length; i++) {
      final n = list[i];
      final prev = i > 0 ? list[i - 1] : null;
      final next = i + 1 < list.length ? list[i + 1] : null;
      if (prev == null || !isSameDay(prev.createdAt, n.createdAt)) {
        // Gün başlığı, satırdaki yuvarlak ikonla aynı hizadan başlar.
        children.add(SectionHeader(
          chatDayLabel(n.createdAt),
          key: ValueKey('day_${n.createdAt.year}_${n.createdAt.month}_${n.createdAt.day}'),
          padding: EdgeInsets.fromLTRB(kUnreadGutter, prev == null ? Gap.sm : Gap.xl, Gap.page, 6),
        ));
      }
      final lastOfDay = next == null || !isSameDay(next.createdAt, n.createdAt);
      children.add(_dismissible(n, separator: !lastOfDay));
    }
    return SliverPadding(
      padding: const EdgeInsets.only(bottom: Gap.xl),
      sliver: SliverList.list(children: children),
    );
  }

  Widget _dismissible(AppNotification n, {required bool separator}) {
    final p = AppPalette.of(context);
    return Dismissible(
      key: ValueKey('notification_${n.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _delete(n),
      background: ColoredBox(
        color: p.danger,
        child: Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(AppIcons.delete, size: 22, color: Colors.white),
                const SizedBox(height: 2),
                Text('Sil', style: AppText.footnote.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
      child: NotificationTile(
        notification: n,
        separator: separator,
        onTap: () => _open(n),
        onDelete: () => _delete(n),
      ),
    );
  }
}
