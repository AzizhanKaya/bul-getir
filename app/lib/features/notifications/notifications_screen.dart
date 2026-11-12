import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/section_header.dart';
import '../../data/models/app_notification.dart';
import '../../data/models/item.dart';
import '../../data/repositories/item_repository.dart';
import '../../data/repositories/notification_repository.dart';
import '../chat/widgets/chat_day.dart';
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
  StreamSubscription<List<Item>>? _myItemsSub;

  /// Kullanıcının ilanlarının türü (eşleşme ikonunun rengi için).
  Map<String, ItemType> _myItemTypes = const {};

  /// Kaydırılarak silinen ve akıştan henüz düşmemiş kayıtlar.
  final Set<String> _dismissed = {};

  @override
  void initState() {
    super.initState();
    try {
      _myItemsSub = context.read<ItemRepository>().watchMyItems().listen((items) {
        if (mounted) setState(() => _myItemTypes = {for (final it in items) it.id: it.type});
      }, onError: (Object e) => debugPrint('İlanlar okunamadı: $e'));
    } on ProviderNotFoundException {
      _myItemsSub = null;
    }
  }

  @override
  void dispose() {
    _myItemsSub?.cancel();
    super.dispose();
  }

  void _open(AppNotification n) {
    if (!n.isRead) unawaited(_repo.markRead(n.id));
    final route = NotificationRepository.routeFor(n);
    if (route == '/notifications') return;
    context.push(route);
  }

  void _delete(AppNotification n) {
    setState(() => _dismissed.add(n.id));
    unawaited(_repo.delete(n.id));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Bildirim silindi')));
  }

  Future<void> _markAllRead() async {
    await _repo.markAllRead();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Tüm bildirimler okundu')));
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<AppNotification>>(
      stream: _notifications,
      builder: (context, snap) {
        final list = snap.data?.where((n) => !_dismissed.contains(n.id)).toList();
        final hasUnread = list?.any((n) => !n.isRead) ?? false;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Bildirimler'),
            actions: [
              if (list != null && list.isNotEmpty)
                TextButton(
                  onPressed: hasUnread ? _markAllRead : null,
                  child: const Text('Tümünü okundu say'),
                ),
              const SizedBox(width: Gap.sm),
            ],
          ),
          body: _body(snap, list),
        );
      },
    );
  }

  Widget _body(AsyncSnapshot<List<AppNotification>> snap, List<AppNotification>? list) {
    if (snap.hasError) {
      return const EmptyState(
        icon: Icons.error_outline_rounded,
        title: 'Bildirimler yüklenemedi',
        message: 'Biraz sonra tekrar dene.',
      );
    }
    if (list == null) return const Center(child: CircularProgressIndicator());
    if (list.isEmpty) {
      return const EmptyState(
        icon: Icons.notifications_none_rounded,
        title: 'Henüz bildirim yok',
        message: 'Benzer bir ilan eklendiğinde, yeni mesaj geldiğinde ya da QR etiketin okutulduğunda burada görürsün.',
      );
    }
    return _list(list, _myItemTypes);
  }

  Widget _list(List<AppNotification> list, Map<String, ItemType> myItemTypes) {
    final children = <Widget>[];
    DateTime? day;
    for (final n in list) {
      if (day == null || !isSameDay(day, n.createdAt)) {
        children.add(SectionHeader(
          upperTr(chatDayLabel(n.createdAt)),
          key: ValueKey('day_${n.createdAt.year}_${n.createdAt.month}_${n.createdAt.day}'),
          padding: EdgeInsets.fromLTRB(Gap.lg, day == null ? Gap.md : Gap.xl, Gap.lg, Gap.sm),
        ));
      } else {
        children.add(const Divider(indent: 68));
      }
      day = n.createdAt;
      children.add(_dismissible(n, _accentFor(n, myItemTypes)));
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: Gap.xl),
      itemCount: children.length,
      itemBuilder: (context, i) => children[i],
    );
  }

  /// Eşleşmede karşı ilanın türüne göre renk: kayıp ilanıma bulunan bir eşya
  /// benziyorsa mavi, bulduğum eşyaya bir kayıp ilanı benziyorsa turuncu.
  Color? _accentFor(AppNotification n, Map<String, ItemType> myItemTypes) {
    if (n.kind != NotificationKind.match) return null;
    final mine = myItemTypes[n.itemId];
    return mine == null ? null : AppColors.forType(mine.opposite);
  }

  Widget _dismissible(AppNotification n, Color? accent) {
    return Dismissible(
      key: ValueKey('notification_${n.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _delete(n),
      background: Container(
        color: AppColors.danger,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: Gap.xl),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Sil', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            SizedBox(width: Gap.sm),
            Icon(Icons.delete_outline_rounded, color: Colors.white),
          ],
        ),
      ),
      child: NotificationTile(notification: n, accent: accent, onTap: () => _open(n)),
    );
  }
}
