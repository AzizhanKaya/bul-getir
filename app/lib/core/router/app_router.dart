import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/item.dart';
import '../../data/repositories/auth_controller.dart';
import '../../data/repositories/settings_controller.dart';
import '../../features/auth/forgot_password_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/onboarding_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/auth/splash_screen.dart';
import '../../features/chat/chat_screen.dart';
import '../../features/chat/conversations_screen.dart';
import '../../features/items/item_detail_screen.dart';
import '../../features/items/item_form_screen.dart';
import '../../features/items/location_pick.dart';
import '../../features/items/location_picker_screen.dart';
import '../../features/list/item_list_screen.dart';
import '../../features/map/items_map_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/profile/drafts_screen.dart';
import '../../features/profile/favorites_screen.dart';
import '../../features/profile/my_items_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/profile/settings_screen.dart';
import '../../features/shell/home_shell.dart';
import '../../features/tags/scan_screen.dart';
import '../../features/tags/tag_detail_screen.dart';
import '../../features/tags/tag_form_screen.dart';
import '../../features/tags/tag_found_screen.dart';
import '../../features/tags/tags_screen.dart';

/// Uygulama rotaları.
///
/// | Rota | Ekran |
/// | --- | --- |
/// | `/lost`, `/found`, `/profile` | Alt sekmeler (Kayıp, Bulundu, Profil) |
/// | `/items/new?type=lost` | Yeni ilan (taslaktan devam: `?draft=<id>`) |
/// | `/items/:id`, `/items/:id/edit` | İlan detayı / düzenleme |
/// | `/location-picker` | Haritadan konum seçme (`extra`: [LocationPick]) |
/// | `/map?type=lost` | İlanlar haritası |
/// | `/chats`, `/chats/:id` | Mesajlar / sohbet |
/// | `/notifications` | Bildirim merkezi |
/// | `/my-items`, `/favorites`, `/drafts`, `/settings` | Profil alt sayfaları |
/// | `/tags`, `/tags/new`, `/tags/:id`, `/tags/:id/edit` | QR etiketler |
/// | `/scan`, `/tag/:id` | QR okutma ve okutulan etiket |
class AppRouter {
  AppRouter({required this.auth, required this.settings});

  final AuthController auth;
  final SettingsController settings;

  static final rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

  static const _publicRoutes = {'/login', '/register', '/forgot-password', '/onboarding'};

  late final GoRouter router = GoRouter(
    navigatorKey: rootKey,
    initialLocation: '/lost',
    refreshListenable: Listenable.merge([auth, settings]),
    redirect: _redirect,
    routes: [
      GoRoute(path: '/', redirect: (_, _) => '/lost'),
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
      GoRoute(path: '/forgot-password', builder: (_, _) => const ForgotPasswordScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/lost', builder: (_, _) => const ItemListScreen(type: ItemType.lost)),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/found', builder: (_, _) => const ItemListScreen(type: ItemType.found)),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
          ]),
        ],
      ),
      GoRoute(
        path: '/items/new',
        builder: (_, state) => ItemFormScreen(
          type: ItemType.fromValue(state.uri.queryParameters['type']),
          itemId: state.uri.queryParameters['draft'],
        ),
      ),
      GoRoute(
        path: '/items/:id',
        builder: (_, state) => ItemDetailScreen(itemId: state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'edit',
            builder: (_, state) => ItemFormScreen(itemId: state.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: '/location-picker',
        builder: (_, state) => LocationPickerScreen(initial: state.extra as LocationPick?),
      ),
      GoRoute(
        path: '/map',
        builder: (_, state) {
          final t = state.uri.queryParameters['type'];
          return ItemsMapScreen(type: t == null ? null : ItemType.fromValue(t));
        },
      ),
      GoRoute(path: '/chats', builder: (_, _) => const ConversationsScreen()),
      GoRoute(
        path: '/chats/:id',
        builder: (_, state) => ChatScreen(conversationId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/notifications', builder: (_, _) => const NotificationsScreen()),
      GoRoute(path: '/my-items', builder: (_, _) => const MyItemsScreen()),
      GoRoute(path: '/favorites', builder: (_, _) => const FavoritesScreen()),
      GoRoute(path: '/drafts', builder: (_, _) => const DraftsScreen()),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
      GoRoute(path: '/tags', builder: (_, _) => const TagsScreen()),
      GoRoute(path: '/tags/new', builder: (_, _) => const TagFormScreen()),
      GoRoute(
        path: '/tags/:id',
        builder: (_, state) => TagDetailScreen(tagId: state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'edit',
            builder: (_, state) => TagFormScreen(tagId: state.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(path: '/scan', builder: (_, _) => const ScanScreen()),
      GoRoute(
        path: '/tag/:id',
        builder: (_, state) => TagFoundScreen(tagId: state.pathParameters['id']!),
      ),
    ],
  );

  String? _redirect(BuildContext context, GoRouterState state) {
    final loc = state.matchedLocation;
    if (!auth.isReady) return loc == '/splash' ? null : '/splash';
    final loggedIn = auth.isLoggedIn;
    final isPublic = _publicRoutes.contains(loc);

    if (!loggedIn) {
      if (!settings.onboarded && loc != '/onboarding') return '/onboarding';
      if (settings.onboarded && loc == '/onboarding') return '/login';
      return isPublic ? null : '/login';
    }
    if (isPublic || loc == '/splash') return '/lost';
    return null;
  }
}
