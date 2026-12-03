import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoTabBar;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icons.dart';
import '../../data/repositories/chat_repository.dart';
import '../../data/repositories/notification_repository.dart';

/// Üç sekmeli ana kabuk (sunumdaki taslak): Kayıp, Bulundu, Profil.
/// iOS sekme çubuğu: yarı saydam zemin, ince üst çizgi, seçili sekme vurgu renginde.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late final Stream<int> _unreadMessages;
  late final Stream<int> _unreadNotifications;

  @override
  void initState() {
    super.initState();
    _unreadMessages = context.read<ChatRepository>().watchUnreadTotal();
    // Mesaj bildirimleri sohbetlerin okunmamış sayısında zaten var; iki kez sayılmasın.
    _unreadNotifications =
        context.read<NotificationRepository>().watchUnreadCount(excludeMessages: true);
  }

  void _onTap(int index) {
    widget.navigationShell.goBranch(index, initialLocation: index == widget.navigationShell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Scaffold(
      body: widget.navigationShell,
      bottomNavigationBar: StreamBuilder<int>(
        stream: _unreadMessages,
        initialData: 0,
        builder: (context, msgSnap) => StreamBuilder<int>(
          stream: _unreadNotifications,
          initialData: 0,
          builder: (context, notifSnap) {
            final badge = (msgSnap.data ?? 0) + (notifSnap.data ?? 0);
            return CupertinoTabBar(
              currentIndex: widget.navigationShell.currentIndex,
              onTap: _onTap,
              activeColor: p.tint,
              inactiveColor: p.isDark ? const Color(0xFF8E8E93) : const Color(0xFF8A8A8E),
              backgroundColor: (p.isDark ? const Color(0xFF161618) : const Color(0xFFF9F9F9)).withValues(alpha: 0.94),
              border: Border(top: BorderSide(color: p.separator, width: 0.0)),
              iconSize: 26,
              items: [
                const BottomNavigationBarItem(icon: Icon(AppIcons.lostTab), label: 'Kayıp'),
                const BottomNavigationBarItem(
                  icon: Icon(AppIcons.foundTab),
                  activeIcon: Icon(AppIcons.foundTabFill),
                  label: 'Bulundu',
                ),
                BottomNavigationBarItem(
                  icon: _Badged(count: badge, child: const Icon(AppIcons.profileTab)),
                  activeIcon: _Badged(count: badge, child: const Icon(AppIcons.profileTabFill)),
                  label: 'Profil',
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Badged extends StatelessWidget {
  const _Badged({required this.count, required this.child});
  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Badge(
      isLabelVisible: count > 0,
      label: Text(count > 99 ? '99+' : '$count'),
      offset: const Offset(8, -4),
      child: child,
    );
  }
}
