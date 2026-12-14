import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/illustration.dart';
import '../../core/widgets/ios_page.dart';
import '../../core/widgets/item_card.dart';
import '../../core/widgets/match_banner.dart';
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
import 'unread_matches.dart';

/// Kayıp / Bulundu sekmesi: büyük başlık, altında açık ilan sayısı, arama,
/// kategori kapsülleri, varsa eşleşme bandı ve fotoğraflı yoğun ilan satırları.
///
/// Kabuk sekmeleri `IndexedStack` içinde tuttuğu için filtreler ve kaydırma
/// konumu sekme değişince korunur.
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
  late final NotificationRepository _notifications;
  late Stream<List<Item>> _items;
  late Stream<int> _openCount;
  late final Stream<int> _unread;
  late final Stream<List<String>> _recentSearches;
  late final Stream<UnreadMatches> _matches;

  ItemFilter _filter = ItemFilter.none;

  @override
  void initState() {
    super.initState();
    _repo = context.read<ItemRepository>();
    _notifications = context.read<NotificationRepository>();
    _unread = _notifications.watchUnreadCount();
    _recentSearches = _repo.watchRecentSearches();
    _matches = UnreadMatches.watch(_notifications, _repo);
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
      messenger.showSnackBar(const SnackBar(
        content: Text('Çevrimdışısınız. İlanlar cihazdaki kayıtlardan gösteriliyor.'),
      ));
      return;
    }
    try {
      await _repo.refresh();
    } catch (_) {
      messenger.showSnackBar(const SnackBar(
        content: Text('İlanlar yenilenemedi. Bağlantınızı kontrol edip tekrar deneyin.'),
      ));
    }
    // "Son 7 gün" gibi göreli aralıklar yenileme anına göre tazelenir.
    if (mounted && _filter.isRelativeToNow) setState(_bindItems);
  }

  void _create() => context.push('/items/new?type=${widget.type.value}');

  void _openMatch(UnreadMatch match) {
    context.push(match.route);
    _notifications.markRead(match.notification.id);
  }

  @override
  Widget build(BuildContext context) {
    final type = widget.type;
    final lost = type == ItemType.lost;

    return NotificationListener<UserScrollNotification>(
      // Kaydırmaya başlayınca klavye kapanır (iOS arama davranışı).
      onNotification: (_) {
        if (_searchFocus.hasFocus) _searchFocus.unfocus();
        return false;
      },
      child: StreamBuilder<UnreadMatches>(
        stream: _matches,
        initialData: UnreadMatches.empty,
        builder: (context, matchSnap) {
          final matches = matchSnap.data ?? UnreadMatches.empty;
          return LargeTitlePage(
            title: type.label,
            grouped: false,
            controller: _scroll,
            onRefresh: _refresh,
            trailing: [
              NavIconButton(
                icon: AppIcons.map,
                tooltip: 'Haritada gösterin',
                onPressed: () => context.push('/map?type=${type.value}'),
              ),
              StreamBuilder<int>(
                stream: _unread,
                initialData: 0,
                builder: (context, snap) => NavIconButton(
                  icon: AppIcons.bell,
                  tooltip: 'Bildirimler',
                  badge: snap.data ?? 0,
                  onPressed: () => context.push('/notifications'),
                ),
              ),
              NavIconButton(
                icon: AppIcons.add,
                tooltip: lost ? 'Kayıp ilanı verin' : 'Bulunan eşya ilanı verin',
                onPressed: _create,
              ),
            ],
            slivers: [
              SliverToBoxAdapter(child: _CountLine(openCount: _openCount)),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(Gap.page, Gap.xs, Gap.page, Gap.xs),
                  child: ItemSearchField(
                    controller: _search,
                    focusNode: _searchFocus,
                    recentSearches: _recentSearches,
                    placeholder: lost ? 'Kayıp ilanlarda arayın' : 'Bulunan eşyalarda arayın',
                    onChanged: (text) => _setFilter(_filter.copyWith(text: text)),
                    onSave: _repo.addSearch,
                    onClearRecent: _repo.clearSearches,
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: CategoryFilterBar(
                  filter: _filter,
                  onToggleCategory: (id) => _setFilter(_filter.toggleCategory(id)),
                  onOpenFilters: _openFilters,
                ),
              ),
              const SliverToBoxAdapter(child: OfflineBanner()),
              SliverToBoxAdapter(
                child: AnimatedSize(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  alignment: Alignment.topCenter,
                  child: matches.latest == null
                      ? const SizedBox(width: double.infinity)
                      : MatchBanner(
                          key: ValueKey(matches.latest!.notification.id),
                          theirs: matches.latest!.theirs,
                          mine: matches.latest!.mine,
                          percent: matches.latest!.percent,
                          count: matches.count,
                          onTap: () => _openMatch(matches.latest!),
                        ),
                ),
              ),
              StreamBuilder<List<Item>>(
                stream: _items,
                builder: (context, snap) => _buildResults(context, snap, matches.theirIds),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildResults(BuildContext context, AsyncSnapshot<List<Item>> snap, Set<String> highlight) {
    final p = AppPalette.of(context);
    if (snap.hasError && !snap.hasData) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: EmptyState(
          icon: AppIcons.warning,
          color: p.danger,
          title: 'İlanlar yüklenemedi',
          message: 'Bir sorun oluştu. Aşağı çekerek yeniden deneyin.',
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
    final list = SliverList.builder(
      itemCount: items.length,
      itemBuilder: (context, i) {
        final item = items[i];
        return ItemCard(
          key: ValueKey(item.id),
          item: item,
          // Sekme türü zaten söylüyor; satırda tekrar edilmez.
          showType: false,
          highlight: highlight.contains(item.id),
          separator: i < items.length - 1,
          onTap: () => context.push('/items/${item.id}'),
        );
      },
    );
    return SliverMainAxisGroup(
      slivers: [
        if (_filter.narrowsResults) SliverToBoxAdapter(child: _ResultsBar(count: items.length, onClear: _clearAll)),
        SliverPadding(padding: const EdgeInsets.only(top: Gap.xs, bottom: Gap.xxl), sliver: list),
      ],
    );
  }
}

/// "12 açık ilan · Eşitleniyor"
class _CountLine extends StatelessWidget {
  const _CountLine({required this.openCount});

  final Stream<int> openCount;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final style = AppText.footnote.copyWith(color: p.secondaryLabel);
    final sync = context.read<SyncService>();

    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.page, Gap.xxs, Gap.page, Gap.xs),
      child: StreamBuilder<int>(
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
                  const CupertinoActivityIndicator(radius: 6),
                  const SizedBox(width: 6),
                  Flexible(child: Text('Eşitleniyor', maxLines: 1, overflow: TextOverflow.ellipsis, style: style)),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

/// "5 sonuç · Filtreleri temizleyin"
class _ResultsBar extends StatelessWidget {
  const _ResultsBar({required this.count, required this.onClear});

  final int count;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.xs, 0),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text('$count sonuç', style: AppText.footnote.copyWith(color: p.secondaryLabel)),
            ),
          ),
          TextButton(
            onPressed: onClear,
            style: TextButton.styleFrom(textStyle: AppText.subheadline),
            child: const Text('Filtreleri temizleyin'),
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
      icon: AppIcons.search,
      illustration: Illustrations.emptySearch,
      color: AppPalette.of(context).secondaryLabel,
      title: 'Sonuç bulunamadı',
      message: 'Aramanızı ya da filtreleri değiştirip tekrar deneyin.',
      action: OutlinedButton(onPressed: onClear, child: const Text('Filtreleri temizleyin')),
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
    return EmptyState(
      icon: lost ? AppIcons.lost : AppIcons.found,
      illustration: lost ? Illustrations.emptyLost : Illustrations.emptyFound,
      color: AppPalette.of(context).forType(type),
      title: lost ? 'Henüz kayıp ilanı yok' : 'Henüz bulunan eşya ilanı yok',
      message: lost
          ? 'Bir eşyanızı kaybettiyseniz ilan verin; bulan kişi size ulaşsın.'
          : 'Kampüste bir eşya bulduysanız ilan verin; sahibi size ulaşsın.',
      action: FilledButton(
        onPressed: onCreate,
        child: Text(lost ? 'Kayıp ilanı verin' : 'Bulunan eşya ilanı verin'),
      ),
    );
  }
}
