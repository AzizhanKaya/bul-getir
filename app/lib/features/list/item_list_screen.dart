import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/item_card.dart';
import '../../core/widgets/offline_banner.dart';
import '../../data/local/item_dao.dart';
import '../../data/models/item.dart';
import '../../data/repositories/item_repository.dart';
import '../../data/repositories/notification_repository.dart';
import '../../data/sync/sync_service.dart';

/// Kayıp / Bulundu sekmesi (sunumdaki taslak): büyük başlık, sağda tür
/// renginde yuvarlak "+" düğmesi, altında alt alta fotoğraflı ilan kartları.
///
/// Kabuk sekmeleri `IndexedStack` içinde tuttuğu için bu ekranın durumu
/// (kaydırma konumu) sekme değişince korunur.
class ItemListScreen extends StatefulWidget {
  const ItemListScreen({super.key, required this.type});

  final ItemType type;

  @override
  State<ItemListScreen> createState() => _ItemListScreenState();
}

class _ItemListScreenState extends State<ItemListScreen> {
  final ScrollController _scroll = ScrollController();

  late final ItemRepository _repo;
  late Stream<List<Item>> _items;
  late Stream<int> _openCount;
  late final Stream<int> _unread;

  @override
  void initState() {
    super.initState();
    _repo = context.read<ItemRepository>();
    _unread = context.read<NotificationRepository>().watchUnreadCount();
    _bindStreams();
  }

  @override
  void didUpdateWidget(covariant ItemListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.type != widget.type) _bindStreams();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Akışlar yalnızca sorgu değişince yeniden oluşturulur (her build'de değil).
  void _bindStreams() {
    final open = ItemQuery(type: widget.type, status: ItemStatus.open);
    _items = _repo.watchItems(open);
    _openCount = _repo.watchItems(open).map((list) => list.length);
  }

  Future<void> _refresh() async {
    final messenger = ScaffoldMessenger.of(context);
    if (!context.read<SyncService>().isOnline) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Çevrimdışısın. İlanlar cihazdaki kayıtlardan gösteriliyor.')));
      return;
    }
    try {
      await _repo.refresh();
    } catch (_) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Yenilenemedi. Bağlantını kontrol edip tekrar dene.')));
    }
  }

  void _create() => context.push('/items/new?type=${widget.type.value}');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = widget.type;
    final accent = AppColors.forType(type);
    final dark = theme.brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const OfflineBanner(),
              _ListHeader(
                type: type,
                openCount: _openCount,
                unread: _unread,
                onMap: () => context.push('/map?type=${type.value}'),
                onNotifications: () => context.push('/notifications'),
                onCreate: _create,
              ),
              Expanded(
                child: RefreshIndicator(
                  color: accent,
                  onRefresh: _refresh,
                  child: CustomScrollView(
                    key: PageStorageKey('item-list-${type.value}'),
                    controller: _scroll,
                    physics: const AlwaysScrollableScrollPhysics(),
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    slivers: [
                      const SliverToBoxAdapter(child: SizedBox(height: Gap.sm)),
                      StreamBuilder<List<Item>>(
                        stream: _items,
                        builder: (context, snap) => _buildResults(context, snap),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResults(BuildContext context, AsyncSnapshot<List<Item>> snap) {
    if (snap.hasError && !snap.hasData) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: EmptyState(
          icon: Icons.error_outline_rounded,
          color: AppColors.danger,
          title: 'İlanlar yüklenemedi',
          message: 'Bir sorun oluştu. Aşağı çekerek yeniden dene.',
        ),
      );
    }
    final items = snap.data;
    // Yerel sorgu milisaniyeler sürer; boş bir an göstermek titreşimden iyidir.
    if (items == null) return const SliverToBoxAdapter(child: SizedBox.shrink());
    if (items.isEmpty) {
      return SliverFillRemaining(hasScrollBody: false, child: _NoItems(type: widget.type, onCreate: _create));
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.xs, Gap.lg, Gap.xl),
      sliver: SliverList.separated(
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: Gap.md),
        itemBuilder: (context, i) {
          final item = items[i];
          return ItemCard(
            key: ValueKey(item.id),
            item: item,
            onTap: () => context.push('/items/${item.id}'),
          );
        },
      ),
    );
  }
}

/// Büyük başlık, açık ilan sayısı ve sağdaki eylemler.
class _ListHeader extends StatelessWidget {
  const _ListHeader({
    required this.type,
    required this.openCount,
    required this.unread,
    required this.onMap,
    required this.onNotifications,
    required this.onCreate,
  });

  final ItemType type;
  final Stream<int> openCount;
  final Stream<int> unread;
  final VoidCallback onMap;
  final VoidCallback onNotifications;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = AppColors.forType(type);
    final createLabel = type == ItemType.lost ? 'Kayıp ilanı ver' : 'Bulunan eşya ilanı ver';

    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.md, Gap.md, Gap.xs),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(type.label, style: theme.textTheme.headlineMedium),
                ),
                const SizedBox(height: 2),
                _HeaderSubtitle(openCount: openCount),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Haritada gör',
            onPressed: onMap,
            icon: const Icon(Icons.map_outlined),
          ),
          StreamBuilder<int>(
            stream: unread,
            initialData: 0,
            builder: (context, snap) {
              final n = snap.data ?? 0;
              return IconButton(
                tooltip: n > 0 ? 'Bildirimler, $n okunmamış' : 'Bildirimler',
                onPressed: onNotifications,
                icon: Badge(
                  isLabelVisible: n > 0,
                  label: Text(n > 99 ? '99+' : '$n'),
                  child: const Icon(Icons.notifications_none_rounded),
                ),
              );
            },
          ),
          const SizedBox(width: Gap.xs),
          IconButton.filled(
            tooltip: createLabel,
            onPressed: onCreate,
            style: IconButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: Colors.white,
              fixedSize: const Size.square(48),
            ),
            icon: const Icon(Icons.add_rounded, size: 28),
          ),
        ],
      ),
    );
  }
}

/// "12 açık ilan · Eşitleniyor…"
class _HeaderSubtitle extends StatelessWidget {
  const _HeaderSubtitle({required this.openCount});

  final Stream<int> openCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final style = theme.textTheme.bodyMedium?.copyWith(color: muted);
    final sync = context.read<SyncService>();

    return Row(
      children: [
        StreamBuilder<int>(
          stream: openCount,
          builder: (context, snap) {
            final n = snap.data;
            final text = n == null ? ' ' : (n == 0 ? 'Açık ilan yok' : '$n açık ilan');
            return Text(text, style: style);
          },
        ),
        ValueListenableBuilder<SyncState>(
          valueListenable: sync.state,
          builder: (context, state, _) => AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: !state.isSyncing
                ? const SizedBox.shrink()
                : Row(
                    key: const ValueKey('syncing'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('  ·  ', style: style),
                      SizedBox.square(
                        dimension: 10,
                        child: CircularProgressIndicator(strokeWidth: 1.6, color: muted),
                      ),
                      const SizedBox(width: 6),
                      Text('Eşitleniyor…', style: style),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

/// Bu türde hiç ilan yokken.
class _NoItems extends StatelessWidget {
  const _NoItems({required this.type, required this.onCreate});

  final ItemType type;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final lost = type == ItemType.lost;
    final accent = AppColors.forType(type);
    return EmptyState(
      icon: lost ? Icons.search_rounded : Icons.volunteer_activism_rounded,
      color: accent,
      title: lost ? 'Henüz kayıp ilanı yok' : 'Henüz bulunan eşya ilanı yok',
      message: lost
          ? 'Bir eşyanı kaybettiysen ilan ver, bulan kişi sana ulaşsın.'
          : 'Kampüste bir eşya bulduysan ilan ver, sahibi seni bulsun.',
      action: FilledButton.icon(
        onPressed: onCreate,
        style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.white),
        icon: const Icon(Icons.add_rounded),
        label: const Text('İlan ver'),
      ),
    );
  }
}
