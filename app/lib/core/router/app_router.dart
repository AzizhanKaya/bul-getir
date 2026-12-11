import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPage;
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
import '../../features/matching/match_screen.dart';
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
/// | `/match?mine=<id>&theirs=<id>` | Eşleşme: kendi ilanınız ve benzer ilan yan yana |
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
      GoRoute(path: '/splash', pageBuilder: (_, s) => _page(s, 'Bul-Getir', const SplashScreen())),
      GoRoute(path: '/onboarding', pageBuilder: (_, s) => _page(s, 'Bul-Getir', const OnboardingScreen())),
      GoRoute(path: '/login', pageBuilder: (_, s) => _page(s, 'Giriş', const LoginScreen())),
      GoRoute(path: '/register', pageBuilder: (_, s) => _page(s, 'Kayıt ol', const RegisterScreen())),
      GoRoute(
        path: '/forgot-password',
        pageBuilder: (_, s) => _page(s, 'Şifremi unuttum', const ForgotPasswordScreen()),
      ),
      StatefulShellRoute.indexedStack(
        // Sekmelerin üstüne açılan sayfalarda geri düğmesi etkin sekmenin adını gösterir.
        pageBuilder: (context, state, shell) => CupertinoPage<void>(
          key: state.pageKey,
          title: _tabTitles[shell.currentIndex],
          child: HomeShell(navigationShell: shell),
        ),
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
        pageBuilder: (_, s) => _page(
          s,
          'Yeni ilan',
          ItemFormScreen(
            type: ItemType.fromValue(s.uri.queryParameters['type']),
            itemId: s.uri.queryParameters['draft'],
          ),
          modal: true,
        ),
      ),
      GoRoute(
        path: '/items/:id',
        pageBuilder: (_, s) => _page(s, 'İlan', ItemDetailScreen(itemId: s.pathParameters['id']!)),
        routes: [
          GoRoute(
            path: 'edit',
            pageBuilder: (_, s) =>
                _page(s, 'Düzenle', ItemFormScreen(itemId: s.pathParameters['id']!), modal: true),
          ),
        ],
      ),
      GoRoute(
        path: '/location-picker',
        pageBuilder: (_, s) => _page(s, 'Konum', LocationPickerScreen(initial: s.extra as LocationPick?)),
      ),
      GoRoute(
        path: '/map',
        pageBuilder: (_, s) {
          final t = s.uri.queryParameters['type'];
          return _page(s, 'Harita', ItemsMapScreen(type: t == null ? null : ItemType.fromValue(t)));
        },
      ),
      GoRoute(
        path: '/match',
        pageBuilder: (_, s) => _page(
          s,
          'Eşleşme',
          MatchScreen(
            mineId: s.uri.queryParameters['mine'] ?? '',
            theirsId: s.uri.queryParameters['theirs'] ?? '',
          ),
        ),
      ),
      GoRoute(path: '/chats', pageBuilder: (_, s) => _page(s, 'Mesajlar', const ConversationsScreen())),
      GoRoute(
        path: '/chats/:id',
        pageBuilder: (_, s) => _page(s, 'Sohbet', ChatScreen(conversationId: s.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/notifications',
        pageBuilder: (_, s) => _page(s, 'Bildirimler', const NotificationsScreen()),
      ),
      GoRoute(path: '/my-items', pageBuilder: (_, s) => _page(s, 'İlanlarım', const MyItemsScreen())),
      GoRoute(path: '/favorites', pageBuilder: (_, s) => _page(s, 'Favoriler', const FavoritesScreen())),
      GoRoute(path: '/drafts', pageBuilder: (_, s) => _page(s, 'Taslaklar', const DraftsScreen())),
      GoRoute(path: '/settings', pageBuilder: (_, s) => _page(s, 'Ayarlar', const SettingsScreen())),
      GoRoute(path: '/tags', pageBuilder: (_, s) => _page(s, 'Etiketler', const TagsScreen())),
      GoRoute(
        path: '/tags/new',
        pageBuilder: (_, s) => _page(s, 'Yeni etiket', const TagFormScreen(), modal: true),
      ),
      GoRoute(
        path: '/tags/:id',
        pageBuilder: (_, s) => _page(s, 'Etiket', TagDetailScreen(tagId: s.pathParameters['id']!)),
        routes: [
          GoRoute(
            path: 'edit',
            pageBuilder: (_, s) =>
                _page(s, 'Düzenle', TagFormScreen(tagId: s.pathParameters['id']!), modal: true),
          ),
        ],
      ),
      GoRoute(path: '/scan', pageBuilder: (_, s) => _page(s, 'QR okut', const ScanScreen())),
      GoRoute(
        path: '/tag/:id',
        pageBuilder: (_, s) => _page(s, 'Etiket', TagFoundScreen(tagId: s.pathParameters['id']!)),
      ),
    ],
  );

  static const _tabTitles = ['Kayıp', 'Bulundu', 'Profil'];

  /// iOS sayfa rotası: kenardan kaydırarak geri dönme ve geri düğmesinde
  /// önceki sayfanın adı. [modal] sayfalar (yeni ilan, düzenleme) alttan açılır.
  static Page<void> _page(GoRouterState s, String title, Widget child, {bool modal = false}) =>
      CupertinoPage<void>(key: s.pageKey, title: title, fullscreenDialog: modal, child: child);

  String? _redirect(BuildContext context, GoRouterState state) => resolveRedirect(
        ready: auth.isReady,
        loggedIn: auth.isLoggedIn,
        onboarded: settings.onboarded,
        matchedLocation: state.matchedLocation,
        uri: state.uri,
      );

  /// Yönlendirme kuralları (saf fonksiyon, birim testli).
  ///
  /// Oturum yokken korumalı bir sayfa (ör. QR bağlantısı `/tag/<id>`)
  /// açılırsa hedef `from` parametresinde taşınır ve girişten sonra oraya
  /// dönülür.
  @visibleForTesting
  static String? resolveRedirect({
    required bool ready,
    required bool loggedIn,
    required bool onboarded,
    required String matchedLocation,
    required Uri uri,
  }) {
    final loc = matchedLocation;
    final isPublic = _publicRoutes.contains(loc);
    final isGate = isPublic || loc == '/splash';
    // Asıl gidilmek istenen sayfa.
    final target = isGate ? _safeTarget(uri.queryParameters['from']) : uri.toString();

    String withTarget(String path) => (target == null || target == '/lost')
        ? path
        : Uri(path: path, queryParameters: {'from': target}).toString();

    if (!ready) return loc == '/splash' ? null : withTarget('/splash');

    if (!loggedIn) {
      if (!onboarded) return loc == '/onboarding' ? null : withTarget('/onboarding');
      if (loc == '/onboarding' || loc == '/splash') return withTarget('/login');
      return isPublic ? null : withTarget('/login');
    }
    if (isGate) return target ?? '/lost';
    return null;
  }

  static String? _safeTarget(String? from) {
    if (from == null || !from.startsWith('/') || from.startsWith('//')) return null;
    final path = Uri.tryParse(from)?.path ?? '';
    if (path == '/splash' || _publicRoutes.contains(path)) return null;
    return from;
  }
}
