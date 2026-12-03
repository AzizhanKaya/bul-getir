import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/badges.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/item_card.dart';
import '../../core/widgets/item_photo.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/user_avatar.dart';
import '../../data/models/category.dart';
import '../../data/models/item.dart';
import '../../data/repositories/auth_controller.dart';
import '../../data/repositories/chat_repository.dart';
import '../../data/repositories/item_repository.dart';
import '../../data/repositories/report_repository.dart';
import '../matching/matcher.dart';
import 'item_form_rules.dart';
import 'item_texts.dart';
import 'widgets/mini_map.dart';
import 'widgets/photo_viewer.dart';
import 'widgets/report_sheet.dart';
import '../../core/widgets/glyph_icon.dart';

/// İlan detayı. SQLite'taki kaydı canlı izler; yerelde yoksa sunucudan getirir.
class ItemDetailScreen extends StatefulWidget {
  const ItemDetailScreen({super.key, required this.itemId});

  final String itemId;

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

enum _MenuAction { edit, delete, report }

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  late final ItemRepository _repo = context.read<ItemRepository>();
  final _scroll = ScrollController();
  final _collapsed = ValueNotifier<bool>(false);

  StreamSubscription<Item?>? _itemSub;
  StreamSubscription<bool>? _favSub;

  Item? _item;
  bool _loaded = false;
  bool _fetching = false;
  bool _fetched = false;
  Object? _error;
  bool _isFavorite = false;

  Future<List<MatchResult>>? _matches;
  String? _matchesKey;

  bool _statusBusy = false;
  bool _openingChat = false;
  bool _deleting = false;

  double _headerHeight = 300;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _subscribe();
  }

  @override
  void didUpdateWidget(covariant ItemDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.itemId != widget.itemId) {
      _item = null;
      _loaded = _fetched = _fetching = false;
      _error = null;
      _matches = null;
      _matchesKey = null;
      _subscribe();
    }
  }

  @override
  void dispose() {
    _itemSub?.cancel();
    _favSub?.cancel();
    _scroll.dispose();
    _collapsed.dispose();
    super.dispose();
  }

  void _subscribe() {
    _itemSub?.cancel();
    _favSub?.cancel();
    _itemSub = _repo.watchItem(widget.itemId).listen(_onItem, onError: (Object e) {
      if (mounted) setState(() => _error = e);
    });
    _favSub = _repo.watchIsFavorite(widget.itemId).listen((fav) {
      if (mounted) setState(() => _isFavorite = fav);
    }, onError: (_) {});
  }

  void _onItem(Item? item) {
    if (!mounted || _deleting) return;
    setState(() {
      _item = item;
      _loaded = true;
      _error = null;
    });
    if (item == null) {
      _fetchRemote();
    } else if (item.isOpen && !item.isDraft && !item.isDeleted) {
      final key = '${item.id}:${item.updatedAt.millisecondsSinceEpoch}:${item.status.value}';
      if (key != _matchesKey) {
        _matchesKey = key;
        _matches = _repo.findMatches(item);
      }
    }
  }

  /// Yerel önbellekte olmayan ilan (bildirim veya bağlantıdan gelindiğinde).
  Future<void> _fetchRemote() async {
    if (_fetching || _fetched) return;
    setState(() {
      _fetching = true;
      _error = null;
    });
    try {
      // Bulunursa SQLite'a yazılır ve akış ilanı yayınlar.
      await _repo.getItem(widget.itemId);
      if (mounted) setState(() => _fetched = true);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _fetching = false);
    }
  }

  void _retryFetch() {
    setState(() => _fetched = false);
    _fetchRemote();
  }

  void _onScroll() {
    final threshold = _headerHeight - kToolbarHeight - 24;
    final collapsed = _scroll.hasClients && _scroll.offset > threshold;
    if (collapsed != _collapsed.value) _collapsed.value = collapsed;
  }

  void _back() {
    final router = GoRouter.of(context);
    if (router.canPop()) {
      router.pop();
    } else {
      router.go('/${_item?.type.value ?? 'lost'}');
    }
  }

  void _snack(String message, {SnackBarAction? action}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  // ------------------------------------------------------------- Eylemler

  Future<void> _toggleFavorite() async {
    try {
      final now = await _repo.toggleFavorite(widget.itemId);
      _snack(now ? 'Favorilere eklendi' : 'Favorilerden çıkarıldı');
    } catch (e) {
      _snack('İşlem tamamlanamadı. Tekrar deneyin.');
    }
  }

  Future<void> _share(Item item, BuildContext buttonContext) async {
    final box = buttonContext.findRenderObject() as RenderBox?;
    final origin = box != null && box.hasSize ? box.localToGlobal(Offset.zero) & box.size : null;
    try {
      await SharePlus.instance.share(ShareParams(
        text: ItemTexts.shareText(item),
        subject: '${item.type.label}: ${item.title}',
        sharePositionOrigin: origin,
      ));
    } catch (e) {
      debugPrint('Paylaşılamadı: $e');
      _snack('Paylaşılamadı. Tekrar deneyin.');
    }
  }

  Future<void> _setStatus(Item item, ItemStatus status) async {
    if (_statusBusy) return;
    setState(() => _statusBusy = true);
    try {
      await _repo.setStatus(item, status);
      _snack(
        status == ItemStatus.resolved ? 'İlan teslim edildi olarak işaretlendi' : 'İlan yeniden açıldı',
        action: SnackBarAction(label: 'Geri al', onPressed: () => _repo.setStatus(item, item.status)),
      );
    } catch (e) {
      _snack('İşlem tamamlanamadı. Tekrar deneyin.');
    } finally {
      if (mounted) setState(() => _statusBusy = false);
    }
  }

  Future<void> _confirmDelete(Item item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(item.isDraft ? 'Taslak silinsin mi?' : 'İlan silinsin mi?'),
        content: Text(item.isDraft
            ? 'Taslak bu cihazdan kalıcı olarak silinecek.'
            : 'İlan herkes için kaldırılacak. Bu işlem geri alınamaz.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Vazgeç')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _deleting = true);
    try {
      await _repo.delete(item);
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('İlan silindi')));
      if (router.canPop()) {
        router.pop();
      } else {
        router.go('/${item.type.value}');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _deleting = false);
      _snack('İlan silinemedi. Tekrar deneyin.');
    }
  }

  Future<void> _openChat(Item item) async {
    if (_openingChat) return;
    final chat = context.read<ChatRepository>();
    final router = GoRouter.of(context);
    setState(() => _openingChat = true);
    try {
      final cid = await chat.openConversation(
        subjectId: item.id,
        subjectType: 'item',
        subjectTitle: item.title,
        otherUserId: item.ownerId,
        otherUserName: item.ownerName,
      );
      if (!mounted) return;
      router.push('/chats/$cid');
    } catch (e) {
      debugPrint('Sohbet açılamadı: $e');
      _snack('Sohbet açılamadı. İnternet bağlantınızı kontrol edip tekrar deneyin.');
    } finally {
      if (mounted) setState(() => _openingChat = false);
    }
  }

  Future<void> _report(Item item) async {
    final reports = context.read<ReportRepository>();
    final sent = await ReportSheet.show(
      context,
      onSubmit: (reason, note) => reports.reportItem(itemId: item.id, reason: reason.value, note: note),
    );
    if (sent == true) _snack('Şikâyetiniz alındı. Teşekkürler.');
  }

  void _openMap(Item item) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ItemLocationPage(
        position: LatLng(item.lat!, item.lng!),
        markerColor: AppColors.forType(item.type),
        title: item.locationName.isNotEmpty ? item.locationName : 'Konum',
      ),
    ));
  }

  // ------------------------------------------------------------- Arayüz

  @override
  Widget build(BuildContext context) {
    final item = _item;
    if (item == null || item.isDeleted) return _buildPlaceholder(context, item);

    final uid = context.select<AuthController, String>((a) => a.uid);
    final isOwner = uid.isNotEmpty && item.ownerId == uid;
    final theme = Theme.of(context);
    _headerHeight = item.hasPhoto ? 320 : 200;

    return Scaffold(
      body: CustomScrollView(
        controller: _scroll,
        slivers: [
          SliverAppBar(
            pinned: true,
            stretch: true,
            expandedHeight: _headerHeight,
            backgroundColor: theme.scaffoldBackgroundColor,
            surfaceTintColor: Colors.transparent,
            leading: Center(
              child: _RoundIconButton(icon: Icons.arrow_back_rounded, tooltip: 'Geri', onPressed: _back),
            ),
            title: ValueListenableBuilder<bool>(
              valueListenable: _collapsed,
              builder: (context, collapsed, _) => AnimatedOpacity(
                opacity: collapsed ? 1 : 0,
                duration: const Duration(milliseconds: 150),
                child: Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            actions: _appBarActions(item, isOwner),
            flexibleSpace: FlexibleSpaceBar(
              stretchModes: const [StretchMode.zoomBackground],
              background: _PhotoHeader(
                item: item,
                onTap: item.hasPhoto ? () => PhotoViewerPage.open(context, item) : null,
              ),
            ),
          ),
          SliverToBoxAdapter(child: _buildBody(context, item, isOwner)),
        ],
      ),
      bottomNavigationBar: _buildActionBar(context, item, isOwner),
    );
  }

  Widget _buildPlaceholder(BuildContext context, Item? item) {
    Widget body;
    if (item != null && item.isDeleted) {
      body = const EmptyState(
        icon: Icons.delete_outline_rounded,
        title: 'Bu ilan kaldırıldı',
        message: 'İlan sahibi tarafından silinmiş.',
      );
    } else if (_error != null && !_fetching) {
      body = EmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'İlan yüklenemedi',
        message: 'İnternet bağlantınızı kontrol edip tekrar deneyin.',
        action: FilledButton(onPressed: _retryFetch, child: const Text('Tekrar dene')),
      );
    } else if (!_loaded || _fetching || !_fetched) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      body = const EmptyState(
        icon: Icons.search_off_rounded,
        title: 'İlan bulunamadı',
        message: 'Kaldırılmış ya da hiç var olmamış olabilir.',
      );
    }
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(tooltip: 'Geri', icon: const Icon(Icons.arrow_back_rounded), onPressed: _back),
        title: const Text('İlan'),
      ),
      body: body,
    );
  }

  List<Widget> _appBarActions(Item item, bool isOwner) {
    return [
      if (!isOwner && !item.isDraft)
        _RoundIconButton(
          icon: _isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          color: _isFavorite ? AppColors.danger : null,
          tooltip: _isFavorite ? 'Favorilerden çıkar' : 'Favorilere ekle',
          onPressed: _toggleFavorite,
        ),
      if (!item.isDraft)
        Builder(
          builder: (buttonContext) => _RoundIconButton(
            icon: Icons.ios_share_rounded,
            tooltip: 'Paylaş',
            onPressed: () => _share(item, buttonContext),
          ),
        ),
      if (isOwner || !item.isDraft)
        MenuAnchor(
          builder: (context, controller, _) => _RoundIconButton(
            icon: Icons.more_vert_rounded,
            tooltip: 'Diğer',
            onPressed: () => controller.isOpen ? controller.close() : controller.open(),
          ),
          menuChildren: [
            if (isOwner) ...[
              MenuItemButton(
                leadingIcon: const Icon(Icons.edit_outlined),
                onPressed: () => _onMenu(_MenuAction.edit, item),
                child: const Text('Düzenle'),
              ),
              MenuItemButton(
                leadingIcon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                onPressed: () => _onMenu(_MenuAction.delete, item),
                child: const Text('Sil', style: TextStyle(color: AppColors.danger)),
              ),
            ] else
              MenuItemButton(
                leadingIcon: const Icon(Icons.flag_outlined),
                onPressed: () => _onMenu(_MenuAction.report, item),
                child: const Text('Şikâyet et'),
              ),
          ],
        ),
      const SizedBox(width: Gap.sm),
    ];
  }

  void _onMenu(_MenuAction action, Item item) {
    switch (action) {
      case _MenuAction.edit:
        context.push('/items/${item.id}/edit');
      case _MenuAction.delete:
        _confirmDelete(item);
      case _MenuAction.report:
        _report(item);
    }
  }

  Widget _buildBody(BuildContext context, Item item, bool isOwner) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final category = Category.byId(item.category);
    final owner = isOwner ? 'Siz' : (item.ownerName.isNotEmpty ? item.ownerName : 'Kullanıcı');

    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.lg, Gap.lg, Gap.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: Gap.sm,
            runSpacing: Gap.xs,
            children: [TypeBadge(item.type), StatusBadge(item.status)],
          ),
          const SizedBox(height: Gap.md),
          Text(item.title, style: theme.textTheme.headlineSmall),
          if (item.isDraft) ...[
            const SizedBox(height: Gap.md),
            const _Note(icon: Icons.edit_note_rounded, text: 'Bu ilan taslak. Henüz yayınlanmadı.'),
          ] else if (isOwner && item.syncStatus != SyncStatus.synced) ...[
            const SizedBox(height: Gap.md),
            _Note(
              icon: Icons.cloud_upload_outlined,
              text: item.syncStatus == SyncStatus.error
                  ? 'Gönderilemedi. Bağlantı gelince tekrar denenecek.'
                  : 'Eşitleme bekliyor. İnternet gelince gönderilecek.',
            ),
          ],
          if (!item.isOpen) ...[
            const SizedBox(height: Gap.md),
            _Note(
              icon: Icons.check_circle_outline_rounded,
              color: AppColors.resolved,
              text: isOwner ? 'Bu ilanı teslim edildi olarak işaretlediniz.' : 'Bu eşya sahibine ulaştı.',
            ),
          ],
          const SizedBox(height: Gap.lg),
          Card(
            child: Column(
              children: [
                _InfoRow(
                  leading: _IconBox(
                    icon: category.glyph,
                    color: AppColors.forType(item.type),
                    background: AppColors.softForType(item.type, theme.brightness),
                  ),
                  label: 'Kategori',
                  value: category.name,
                ),
                const Divider(indent: 64),
                _InfoRow(
                  leading: const _IconBox(icon: AppGlyph.icon(Icons.event_outlined)),
                  label: ItemFormRules.eventDateLabel(item.type),
                  value: Fmt.date(item.eventDate),
                ),
                const Divider(indent: 64),
                _InfoRow(
                  leading: const _IconBox(icon: AppGlyph.icon(Icons.place_outlined)),
                  label: 'Yer',
                  value: item.locationName.isNotEmpty ? item.locationName : 'Belirtilmedi',
                  muted: item.locationName.isEmpty,
                ),
                const Divider(indent: 64),
                _InfoRow(
                  leading: UserAvatar(name: owner == 'Siz' ? item.ownerName : owner, size: 36),
                  label: 'İlanı veren',
                  value: '$owner · ${ItemTexts.relativeTime(item.createdAt)}',
                ),
              ],
            ),
          ),
          if (item.description.isNotEmpty) ...[
            const SectionHeader('Açıklama', padding: EdgeInsets.fromLTRB(0, Gap.xl, 0, Gap.sm)),
            SelectableText(item.description, style: theme.textTheme.bodyLarge?.copyWith(height: 1.45)),
          ],
          if (item.hasLocation) ...[
            const SectionHeader('Konum', padding: EdgeInsets.fromLTRB(0, Gap.xl, 0, Gap.sm)),
            MiniMap(
              position: LatLng(item.lat!, item.lng!),
              markerColor: AppColors.forType(item.type),
              onTap: () => _openMap(item),
              semanticLabel: 'İlanın konumu. Büyük haritada açmak için dokunun.',
            ),
          ],
          if (item.isOpen && !item.isDraft) ...[
            SectionHeader(
              // SectionHeader büyük harfe çevirir; Türkçe "İ" için baştan büyük yazılır.
              'Benzer ilanlar',
              padding: const EdgeInsets.fromLTRB(0, Gap.xl, 0, Gap.sm),
              action: Text(
                item.type == ItemType.lost ? 'Bulunan eşyalar' : 'Kayıp ilanları',
                style: theme.textTheme.labelSmall,
              ),
            ),
            _Matches(
              future: _matches,
              onOpen: (id) => context.push('/items/$id'),
              emptyColor: scheme.onSurfaceVariant,
              emptyText: isOwner
                  ? 'Şimdilik benzer ilan yok. Yeni bir eşleşme olursa bildirim alırsınız.'
                  : 'Şimdilik benzer ilan yok.',
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionBar(BuildContext context, Item item, bool isOwner) {
    final scheme = Theme.of(context).colorScheme;
    Widget spinner(Color color) => SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(strokeWidth: 2.4, color: color),
        );

    Widget child;
    if (_deleting) {
      child = const Center(child: Padding(padding: EdgeInsets.all(Gap.md), child: CircularProgressIndicator()));
    } else if (isOwner) {
      final edit = _SquareButton(
        icon: Icons.edit_outlined,
        tooltip: 'Düzenle',
        onPressed: () => context.push('/items/${item.id}/edit'),
      );
      if (item.isDraft) {
        child = FilledButton.icon(
          onPressed: () => context.push('/items/${item.id}/edit'),
          icon: const Icon(Icons.edit_rounded),
          label: const Text('Düzenlemeye devam et'),
        );
      } else if (item.isOpen) {
        child = Row(
          children: [
            edit,
            const SizedBox(width: Gap.md),
            Expanded(
              child: FilledButton(
                onPressed: _statusBusy ? null : () => _setStatus(item, ItemStatus.resolved),
                child: _statusBusy
                    ? spinner(scheme.onPrimary)
                    : const FittedBox(fit: BoxFit.scaleDown, child: Text('Teslim edildi olarak işaretle')),
              ),
            ),
          ],
        );
      } else {
        child = Row(
          children: [
            edit,
            const SizedBox(width: Gap.md),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _statusBusy ? null : () => _setStatus(item, ItemStatus.open),
                icon: _statusBusy ? spinner(scheme.onSurface) : const Icon(Icons.replay_rounded),
                label: const Text('Yeniden aç'),
              ),
            ),
          ],
        );
      }
    } else {
      child = FilledButton.icon(
        onPressed: _openingChat || item.ownerId.isEmpty ? null : () => _openChat(item),
        icon: _openingChat ? spinner(scheme.onPrimary) : const Icon(Icons.chat_bubble_outline_rounded),
        label: const Text('Mesaj gönder'),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.md, Gap.lg, Gap.md),
          child: child,
        ),
      ),
    );
  }
}

class _PhotoHeader extends StatelessWidget {
  const _PhotoHeader({required this.item, this.onTap});

  final Item item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: item.hasPhoto,
      button: onTap != null,
      label: item.hasPhoto ? 'İlan fotoğrafı. Büyütmek için dokunun.' : null,
      child: GestureDetector(
        onTap: onTap,
        child: Hero(
          tag: 'item-photo-${item.id}',
          child: ItemPhoto(item: item, borderRadius: 0, iconSize: 64),
        ),
      ),
    );
  }
}

/// Fotoğraf üstünde de okunabilen yuvarlak simge düğmesi.
class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.tooltip, required this.onPressed, this.color});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          backgroundColor: scheme.surface.withValues(alpha: 0.9),
          foregroundColor: color ?? scheme.onSurface,
          side: BorderSide(color: scheme.outlineVariant),
          minimumSize: const Size(44, 44),
        ),
        icon: Icon(icon, size: 22),
      ),
    );
  }
}

class _SquareButton extends StatelessWidget {
  const _SquareButton({required this.icon, required this.tooltip, required this.onPressed});

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        label: tooltip,
        button: true,
        excludeSemantics: true,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(50, 50),
            padding: EdgeInsets.zero,
          ),
          child: Icon(icon),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text, this.color});

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = color ?? scheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(Gap.radiusSm),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: Gap.sm),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurface))),
        ],
      ),
    );
  }
}

class _IconBox extends StatelessWidget {
  const _IconBox({required this.icon, this.color, this.background});

  final AppGlyph icon;
  final Color? color;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: background ?? scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(Gap.radiusSm),
      ),
      child: GlyphIcon(icon, size: 20, color: color ?? scheme.onSurfaceVariant),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.leading, required this.label, required this.value, this.muted = false});

  final Widget leading;
  final String label;
  final String value;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: Gap.md),
        child: Row(
          children: [
            leading,
            const SizedBox(width: Gap.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: theme.textTheme.labelSmall),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: muted ? theme.colorScheme.onSurfaceVariant : null,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Matches extends StatelessWidget {
  const _Matches({required this.future, required this.onOpen, required this.emptyColor, required this.emptyText});

  final Future<List<MatchResult>>? future;
  final ValueChanged<String> onOpen;
  final Color emptyColor;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<MatchResult>>(
      future: future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: Gap.lg),
            child: Center(child: SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2.4))),
          );
        }
        final results = snap.data ?? const [];
        if (snap.hasError || results.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: Gap.sm),
            child: Text(
              snap.hasError ? 'Benzer ilanlar yüklenemedi.' : emptyText,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: emptyColor),
            ),
          );
        }
        return Column(
          children: [
            for (final r in results) ...[
              ItemCard(
                item: r.item,
                showType: true,
                subtitle: ItemTexts.matchSubtitle(r),
                onTap: () => onOpen(r.item.id),
              ),
              const SizedBox(height: Gap.sm),
            ],
          ],
        );
      },
    );
  }
}
