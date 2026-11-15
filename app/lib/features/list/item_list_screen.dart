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
import 'filter_bar.dart';
import 'filter_sheet.dart';
import 'item_filter.dart';
import 'search_field.dart';

/// Kayıp / Bulundu sekmesi (sunumdaki taslak): büyük başlık, sağda tür
/// renginde yuvarlak "+" düğmesi, altında alt alta fotoğraflı ilan kartları.
///
/// Üstte arama kutusu ve kategori şeridi, "Filtre" sayfasında tarih aralığı,
/// durum ve sıralama vardır. Kabuk sekmeleri `IndexedStack` içinde tuttuğu
/// için filtreler ve kaydırma konumu sekme değişince korunur.
class ItemListScreen extends StatefulWidget {
  const ItemListScreen({super.key, required this.type});

  final ItemType type;

  @override
  State<ItemListScreen> createState() => _ItemListScreenState();
}

class _ItemListScreenState extends State<ItemListScreen> {
  final ScrollController _scroll = ScrollController();
  final TextEditingController _search = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  late final ItemRepository _repo;
  late Stream<List<Item>> _items;
  late Stream<int> _openCount;
  late final Stream<int> _unread;
  late final Stream<List<String>> _recentSearches;

  ItemFilter _filter = ItemFilter.none;

  @override
  void initState() {
    super.initState();
    _repo = context.read<ItemRepository>();
    _unread = context.read<NotificationRepository>().watchUnreadCount();
    _recentSearches = _repo.watchRecentSearches();
    _bindCount();
    _bindItems();
  }

  @override
  void didUpdateWidget(covariant ItemListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.type != widget.type) {
      _bindCount();
      _bindItems();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _bindCount() {
    _openCount = _repo
        .watchItems(ItemQuery(type: widget.type, status: ItemStatus.open))
        .map((list) => list.length);
  }

  /// Liste akışı yalnızca filtre değişince yeniden oluşturulur (her build'de değil).
  void _bindItems() {
    final now = DateTime.now();
    final filter = _filter;
    final stream = _repo.watchItems(filter.toQuery(widget.type, now: now));
    _items = filter.needsTimeWindow
        ? stream.map((list) => list.where((it) => filter.matchesTimeWindow(it, now)).toList())
        : stream;
  }

  void _setFilter(ItemFilter next) {
    if (next == _filter) return;
    setState(() {
      _filter = next;
      _bindItems();
    });
    // Sabitlenmiş şeritten filtre değişince sonuçların başı görünsün.
    if (_scroll.hasClients && _scroll.offset > 0) {
      _scroll.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOutCubic);
    }
  }

  void _clearAll() {
    _search.clear();
    _setFilter(ItemFilter.none);
  }

  Future<void> _openFilters() async {
    _searchFocus.unfocus();
    final next = await showItemFilterSheet(context, filter: _filter);
    if (next != null && mounted) _setFilter(next);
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
    // "Son 7 gün" gibi göreli aralıklar yenileme anına göre tazelenir.
    if (mounted && _filter.isRelativeToNow) setState(_bindItems);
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
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.sm, Gap.lg, Gap.xs),
                          child: ItemSearchField(
                            controller: _search,
                            focusNode: _searchFocus,
                            recentSearches: _recentSearches,
                            hintText: type == ItemType.lost ? 'Kayıp ilanlarda ara' : 'Bulunan eşyalarda ara',
                            onChanged: (text) => _setFilter(_filter.copyWith(text: text)),
                            onSave: _repo.addSearch,
                            onClearRecent: _repo.clearSearches,
                          ),
                        ),
                      ),
                      SliverPersistentHeader(
                        pinned: true,
                        delegate: _PinnedBarDelegate(
                          extent: CategoryFilterBar.extent,
                          child: CategoryFilterBar(
                            filter: _filter,
                            onToggleCategory: (id) => _setFilter(_filter.toggleCategory(id)),
                            onOpenFilters: _openFilters,
                          ),
                        ),
                      ),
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
      return SliverFillRemaining(
        hasScrollBody: false,
        child: _filter.narrowsResults
            ? _NoResults(onClear: _clearAll)
            : _NoItems(type: widget.type, onCreate: _create),
      );
    }
    final list = SliverPadding(
      padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.sm, Gap.lg, Gap.xl),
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
    if (!_filter.narrowsResults) return list;
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(child: _ResultsBar(count: items.length, onClear: _clearAll)),
        list,
      ],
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

    return StreamBuilder<int>(
      stream: openCount,
      builder: (context, snap) {
        final n = snap.data;
        final text = n == null ? ' ' : (n == 0 ? 'Açık ilan yok' : '$n açık ilan');
        return ValueListenableBuilder<SyncState>(
          valueListenable: sync.state,
          builder: (context, state, _) => Row(
            children: [
              Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style)),
              if (state.isSyncing) ...[
                Text('  ·  ', style: style),
                SizedBox.square(
                  dimension: 10,
                  child: CircularProgressIndicator(strokeWidth: 1.6, color: muted),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text('Eşitleniyor…', maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Sabitlenen kategori şeridi; altından içerik kayınca ince çizgi belirir.
class _PinnedBarDelegate extends SliverPersistentHeaderDelegate {
  _PinnedBarDelegate({required this.extent, required this.child});

  final double extent;
  final Widget child;

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final theme = Theme.of(context);
    final under = shrinkOffset > 0 || overlapsContent;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(
          bottom: BorderSide(color: under ? theme.colorScheme.outlineVariant : Colors.transparent),
        ),
      ),
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant _PinnedBarDelegate oldDelegate) =>
      oldDelegate.extent != extent || oldDelegate.child != child;
}

/// "5 sonuç · Filtreleri temizle"
class _ResultsBar extends StatelessWidget {
  const _ResultsBar({required this.count, required this.onClear});

  final int count;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.xs, Gap.xs, 0),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                '$count sonuç',
                style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
          ),
          TextButton(
            onPressed: onClear,
            style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
            child: const Text('Filtreleri temizle'),
          ),
        ],
      ),
    );
  }
}

/// Filtrelere uyan ilan yokken.
class _NoResults extends StatelessWidget {
  const _NoResults({required this.onClear});

  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.search_off_rounded,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      title: 'Sonuç bulunamadı',
      message: 'Aramanı ya da filtreleri değiştirip tekrar dene.',
      action: OutlinedButton.icon(
        onPressed: onClear,
        icon: const Icon(Icons.filter_alt_off_rounded),
        label: const Text('Filtreleri temizle'),
      ),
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
