import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/user_avatar.dart';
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

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.sm, Gap.lg, Gap.xl),
        children: [
          _ProfileHeader(user: user, stats: stats),
          if (_pending > 0) ...[
            const SizedBox(height: Gap.md),
            _PendingHint(count: _pending),
          ],
          const GroupHeader('İlanlar'),
          ProfileGroup(children: [
            ProfileTile(
              icon: Icons.inventory_2_outlined,
              title: 'İlanlarım',
              trailing: CountLabel(_mine.length),
              onTap: () => context.push('/my-items'),
            ),
            ProfileTile(
              icon: Icons.favorite_border_rounded,
              title: 'Favoriler',
              trailing: CountLabel(_favorites.length),
              onTap: () => context.push('/favorites'),
            ),
            ProfileTile(
              icon: Icons.edit_note_rounded,
              title: 'Taslaklar',
              trailing: CountLabel(_drafts),
              onTap: () => context.push('/drafts'),
            ),
          ]),
          const GroupHeader('İletişim'),
          ProfileGroup(children: [
            ProfileTile(
              icon: Icons.forum_outlined,
              title: 'Mesajlar',
              trailing: CountLabel(_unreadMessages, highlight: true),
              onTap: () => context.push('/chats'),
            ),
            ProfileTile(
              icon: Icons.notifications_none_rounded,
              title: 'Bildirimler',
              trailing: CountLabel(_unreadNotifications, highlight: true),
              onTap: () => context.push('/notifications'),
            ),
          ]),
          const GroupHeader('QR etiket'),
          ProfileGroup(children: [
            ProfileTile(
              icon: Icons.qr_code_2_rounded,
              title: 'QR etiketlerim',
              subtitle: 'Eşyana yapıştır, bulan sana ulaşsın',
              onTap: () => context.push('/tags'),
            ),
            ProfileTile(
              icon: Icons.qr_code_scanner_rounded,
              title: 'QR okut',
              subtitle: 'Bulduğun eşyadaki etiketi tara',
              onTap: () => context.push('/scan'),
            ),
          ]),
          const GroupHeader('Uygulama'),
          ProfileGroup(children: [
            ProfileTile(
              icon: Icons.settings_outlined,
              title: 'Ayarlar',
              subtitle: 'Görünüm, bildirimler ve hesap',
              onTap: () => context.push('/settings'),
            ),
          ]),
        ],
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.user, required this.stats});

  final AppUser? user;
  final ProfileStats stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = user?.name ?? '';
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(Gap.lg),
            child: Row(
              children: [
                UserAvatar(name: name.isEmpty ? (user?.email ?? '?') : name, size: 60),
                const SizedBox(width: Gap.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name.isEmpty ? 'Adsız kullanıcı' : name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user?.email ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Stat(value: stats.open, label: 'Açık ilanlarım', onTap: () => context.push('/my-items')),
                const VerticalDivider(width: 1),
                _Stat(
                  value: stats.resolved,
                  label: 'Teslim edilen',
                  color: stats.resolved > 0 ? AppColors.resolved : null,
                  onTap: () => context.push('/my-items'),
                ),
                const VerticalDivider(width: 1),
                _Stat(value: stats.favorites, label: 'Favoriler', onTap: () => context.push('/favorites')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, this.onTap, this.color});

  final int value;
  final String label;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Semantics(
        button: true,
        label: '$label: $value',
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Gap.md, horizontal: Gap.xs),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$value',
                  style: theme.textTheme.headlineSmall?.copyWith(color: color),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PendingHint extends StatelessWidget {
  const _PendingHint({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(Gap.md),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(Gap.radius),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_upload_outlined, color: scheme.onSurfaceVariant),
          const SizedBox(width: Gap.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$count değişiklik gönderilmeyi bekliyor', style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                Text('İnternet gelince otomatik gönderilecek.', style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
