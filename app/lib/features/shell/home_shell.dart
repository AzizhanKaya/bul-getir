import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/repositories/chat_repository.dart';
import '../../data/repositories/notification_repository.dart';

/// Üç sekmeli ana kabuk (sunumdaki taslak): Kayıp, Bulundu, Profil.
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
    final index = widget.navigationShell.currentIndex;
    return Scaffold(
      body: widget.navigationShell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
        ),
        child: StreamBuilder<int>(
          stream: _unreadMessages,
          initialData: 0,
          builder: (context, msgSnap) => StreamBuilder<int>(
            stream: _unreadNotifications,
            initialData: 0,
            builder: (context, notifSnap) {
              final badge = (msgSnap.data ?? 0) + (notifSnap.data ?? 0);
              return NavigationBar(
                selectedIndex: index,
                onDestinationSelected: _onTap,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                destinations: [
                  const NavigationDestination(
                    icon: Icon(Icons.search_rounded),
                    selectedIcon: Icon(Icons.search_rounded, color: AppColors.lost),
                    label: 'Kayıp',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.volunteer_activism_outlined),
                    selectedIcon: Icon(Icons.volunteer_activism_rounded, color: AppColors.found),
                    label: 'Bulundu',
                  ),
                  NavigationDestination(
                    icon: Badge(
                      isLabelVisible: badge > 0,
                      label: Text(badge > 99 ? '99+' : '$badge'),
                      child: const Icon(Icons.person_outline_rounded),
                    ),
                    selectedIcon: Badge(
                      isLabelVisible: badge > 0,
                      label: Text(badge > 99 ? '99+' : '$badge'),
                      child: const Icon(Icons.person_rounded),
                    ),
                    label: 'Profil',
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
