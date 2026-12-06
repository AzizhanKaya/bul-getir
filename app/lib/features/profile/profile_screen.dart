import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/grouped.dart';
import '../../core/widgets/ios_page.dart';
import '../../data/models/app_user.dart';
import '../../data/models/item.dart';
import '../../data/repositories/auth_controller.dart';
import '../../data/repositories/chat_repository.dart';
import '../../data/repositories/item_repository.dart';
import '../../data/repositories/notification_repository.dart';
import 'profile_widgets.dart';

/// Profil başlığındaki sayılar.
class ProfileStats {
  const ProfileStats({this.open = 0, this.resolved = 0, this.favorites = 0});

  factory ProfileStats.from(List<Item> mine, List<Item> favorites) => ProfileStats(
        open: mine.where((i) => i.isOpen).length,
        resolved: mine.where((i) => !i.isOpen).length,
        favorites: favorites.length,
      );

  final int open;
  final int resolved;
  final int favorites;
}

/// Üçüncü sekme: kullanıcının kendi ilanları, mesajları ve hesap ayarları.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _subs = <StreamSubscription<Object?>>[];

  List<Item> _mine = const [];
  List<Item> _favorites = const [];
  int _drafts = 0;
  int _pending = 0;
  int _unreadMessages = 0;
  int _unreadNotifications = 0;

  @override
  void initState() {
    super.initState();
    final items = context.read<ItemRepository>();
    _listen<List<Item>>(items.watchMyItems(), (v) => _mine = v);
    _listen<List<Item>>(items.watchFavorites(), (v) => _favorites = v);
    _listen<List<Item>>(items.watchDrafts(), (v) => _drafts = v.length);
    _listen<int>(items.watchPendingCount(), (v) => _pending = v);
    _listen<int>(context.read<ChatRepository>().watchUnreadTotal(), (v) => _unreadMessages = v);
    _listen<int>(context.read<NotificationRepository>().watchUnreadCount(), (v) => _unreadNotifications = v);
  }

  /// Akışlar bir kez açılır; her yeni değerde ekran yenilenir.
  void _listen<T>(Stream<T> stream, void Function(T value) apply) {
    _subs.add(stream.listen(
      (v) {
        if (mounted) setState(() => apply(v));
      },
      onError: (Object e) => debugPrint('Profil verisi okunamadı: $e'),
    ));
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.select<AuthController, AppUser?>((a) => a.user);
    final stats = ProfileStats.from(_mine, _favorites);
    String? count(int n) => n > 0 ? '$n' : null;

    return LargeTitlePage(
      title: 'Profil',
      grouped: true,
      slivers: [
        SliverList.list(children: [
          ProfileCard(
            user: user,
            open: stats.open,
            resolved: stats.resolved,
            favorites: stats.favorites,
            onAccount: () => context.push('/settings'),
            onItems: () => context.push('/my-items'),
            onFavorites: () => context.push('/favorites'),
          ),
          _Section(
            footer: _pending > 0
                ? '$_pending değişiklik gönderilmeyi bekliyor. İnternet bağlantısı gelince otomatik olarak gönderilecek.'
                : null,
            children: [
              GroupedTile(
                leading: TileIcon.icon(AppIcons.list, color: const Color(0xFF007AFF)),
                title: 'İlanlarım',
                value: count(_mine.length),
                onTap: () => context.push('/my-items'),
              ),
              GroupedTile(
                leading: TileIcon.icon(AppIcons.favoriteFill, color: const Color(0xFFFF2D55)),
                title: 'Favoriler',
                value: count(_favorites.length),
                onTap: () => context.push('/favorites'),
              ),
              GroupedTile(
                leading: TileIcon.icon(AppIcons.draftsFill, color: const Color(0xFF8E8E93)),
                title: 'Taslaklar',
                value: count(_drafts),
                onTap: () => context.push('/drafts'),
              ),
            ],
          ),
          _Section(children: [
            GroupedTile(
              leading: TileIcon.icon(AppIcons.chatFill, color: const Color(0xFF34C759)),
              title: 'Mesajlar',
              badge: _unreadMessages,
              onTap: () => context.push('/chats'),
            ),
            GroupedTile(
              leading: TileIcon.icon(AppIcons.bellFill, color: const Color(0xFFFF3B30)),
              title: 'Bildirimler',
              badge: _unreadNotifications,
              onTap: () => context.push('/notifications'),
            ),
          ]),
          _Section(
            footer: 'Eşyanıza yapıştırdığınız QR etiket, bulan kişiyi doğrudan size ulaştırır.',
            children: [
              GroupedTile(
                leading: TileIcon.icon(AppIcons.qr, color: const Color(0xFF30B0C7)),
                title: 'QR etiketlerim',
                onTap: () => context.push('/tags'),
              ),
              GroupedTile(
                leading: TileIcon.icon(AppIcons.qrScan, color: const Color(0xFFFF9500)),
                title: 'QR okut',
                onTap: () => context.push('/scan'),
              ),
            ],
          ),
          _Section(children: [
            GroupedTile(
              leading: TileIcon.icon(AppIcons.settingsFill, color: const Color(0xFF8E8E93)),
              title: 'Ayarlar',
              onTap: () => context.push('/settings'),
            ),
          ]),
          const SizedBox(height: Gap.xl),
        ]),
      ],
    );
  }
}

/// Başlıksız gruplu bölüm. Alt açıklaması varsa açıklama gruba yakın durur,
/// sonraki bölümle arası açılır.
class _Section extends StatelessWidget {
  const _Section({required this.children, this.footer});

  final List<Widget> children;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    if (footer == null) return GroupedSection(children: children);
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.md),
      child: GroupedSection(
        margin: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, 6),
        footer: footer,
        children: children,
      ),
    );
  }
}
