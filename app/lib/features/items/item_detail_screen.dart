import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/badges.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/glyph_icon.dart';
import '../../core/widgets/grouped.dart';
import '../../core/widgets/ios_dialogs.dart';
import '../../core/widgets/ios_page.dart';
import '../../core/widgets/item_card.dart';
import '../../core/widgets/item_photo.dart';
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

/// İlan detayı: saydam gezinme çubuğu altında tam genişlikte 4:3 fotoğraf,
/// başlık ve etiketler, gruplu bilgi satırları, açıklama, konum ve benzer
/// ilanlar. SQLite'taki kaydı canlı izler; yerelde yoksa sunucudan getirir.
class ItemDetailScreen extends StatefulWidget {
  const ItemDetailScreen({super.key, required this.itemId});

  final String itemId;

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

enum _OwnerAction { edit, delete }

enum _OtherAction { report }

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

  /// Gezinme çubuğunun dolu görünmeye başladığı kaydırma miktarı.
  double _collapseAt = 240;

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
    final collapsed = _scroll.hasClients && _scroll.offset > _collapseAt;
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
      _snack('İlan paylaşılamadı. Tekrar deneyin.');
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

  Future<void> _ownerMenu(Item item) async {
    final action = await showIosActionSheet<_OwnerAction>(
      context,
      actions: const [
        SheetAction(label: 'Düzenle', value: _OwnerAction.edit),
        SheetAction(label: 'Sil', value: _OwnerAction.delete, destructive: true),
      ],
    );
    if (!mounted) return;
    switch (action) {
      case _OwnerAction.edit:
        context.push('/items/${item.id}/edit');
      case _OwnerAction.delete:
        await _confirmDelete(item);
      case null:
        break;
    }
  }

  Future<void> _otherMenu(Item item) async {
    final action = await showIosActionSheet<_OtherAction>(
      context,
      actions: const [SheetAction(label: 'Şikâyet edin', value: _OtherAction.report, destructive: true)],
    );
    if (action == _OtherAction.report && mounted) await _report(item);
  }

  Future<void> _confirmDelete(Item item) async {
    final ok = await showIosConfirm(
      context,
      title: item.isDraft ? 'Taslak silinsin mi?' : 'İlan silinsin mi?',
      message: item.isDraft
          ? 'Taslak bu cihazdan kalıcı olarak silinecek.'
          : 'İlan herkes için kaldırılacak. Bu işlem geri alınamaz.',
      confirmLabel: 'Sil',
      destructive: true,
    );
    if (!ok || !mounted) return;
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
    final sent = await ReportFlow.start(
      context,
      onSubmit: (reason, note) => reports.reportItem(itemId: item.id, reason: reason.value, note: note),
    );
    if (sent) _snack('Şikâyetiniz alındı. Teşekkürler.');
  }

  void _openMap(Item item) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ItemLocationPage(
        position: LatLng(item.lat!, item.lng!),
        markerColor: AppPalette.of(context).forType(item.type),
        markerGlyph: Category.glyphForItem(item),
        title: item.locationName.isNotEmpty ? item.locationName : 'Konum',
      ),
    ));
  }

  void _openSimilar(Item item, Item other, bool isOwner) {
    if (isOwner) {
      context.push(Uri(path: '/match', queryParameters: {'mine': item.id, 'theirs': other.id}).toString());
    } else {
      context.push('/items/${other.id}');
    }
  }

  // ------------------------------------------------------------- Arayüz

  @override
  Widget build(BuildContext context) {
    final item = _item;
    if (item == null || item.isDeleted) return _buildPlaceholder(context, item);

    final p = AppPalette.of(context);
    final uid = context.select<AuthController, String>((a) => a.uid);
    final isOwner = uid.isNotEmpty && item.ownerId == uid;
    final media = MediaQuery.of(context);
    final headerHeight = media.size.width * (item.hasPhoto ? 3 / 4 : 1 / 2);
    _collapseAt = headerHeight - media.padding.top - Gap.minTap - Gap.sm;

    // Fotoğraf üstündeyken durum çubuğu beyaz; başlık küçülünce görünüme uyar.
    return ValueListenableBuilder<bool>(
      valueListenable: _collapsed,
      builder: (context, collapsed, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: (item.hasPhoto && !collapsed) || p.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: child!,
      ),
      child: Scaffold(
      backgroundColor: p.groupedBackground,
      body: Stack(
        children: [
          CustomScrollView(
            controller: _scroll,
            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
            slivers: [
              SliverToBoxAdapter(
                child: _PhotoHeader(
                  item: item,
                  height: headerHeight,
                  onTap: item.hasPhoto ? () => PhotoViewerPage.open(context, item) : null,
                ),
              ),
              SliverList.list(children: _sections(context, item, isOwner)),
              const SliverPadding(padding: EdgeInsets.only(bottom: Gap.xl)),
            ],
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _DetailNavBar(
              collapsed: _collapsed,
              title: item.title,
              onBack: _back,
              trailing: _navActions(item, isOwner),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildActionBar(context, item, isOwner),
      ),
    );
  }

  Widget _buildPlaceholder(BuildContext context, Item? item) {
    final p = AppPalette.of(context);
    Widget body;
    if (item != null && item.isDeleted) {
      body = const EmptyState(
        icon: AppIcons.delete,
        title: 'Bu ilan kaldırıldı',
        message: 'İlan sahibi tarafından silinmiş.',
      );
    } else if (_error != null && !_fetching) {
      body = EmptyState(
        icon: AppIcons.offline,
        title: 'İlan yüklenemedi',
        message: 'İnternet bağlantınızı kontrol edip tekrar deneyin.',
        action: FilledButton(onPressed: _retryFetch, child: const Text('Tekrar deneyin')),
      );
    } else if (!_loaded || _fetching || !_fetched) {
      body = const Center(child: CupertinoActivityIndicator(radius: 12));
    } else {
      body = EmptyState(
        icon: AppIcons.search,
        color: p.secondaryLabel,
        title: 'İlan bulunamadı',
        message: 'Kaldırılmış ya da hiç var olmamış olabilir.',
      );
    }
    return InlinePage(title: 'İlan', body: body);
  }

  List<Widget> _navActions(Item item, bool isOwner) {
    return [
      if (!isOwner && !item.isDraft)
        _RoundNavButton(
          icon: _isFavorite ? AppIcons.favoriteFill : AppIcons.favorite,
          tooltip: _isFavorite ? 'Favorilerden çıkarın' : 'Favorilere ekleyin',
          onPressed: _toggleFavorite,
        ),
      if (!item.isDraft)
        Builder(
          builder: (buttonContext) => _RoundNavButton(
            icon: AppIcons.share,
            tooltip: 'Paylaşın',
            onPressed: () => _share(item, buttonContext),
          ),
        ),
      if (isOwner || !item.isDraft)
        _RoundNavButton(
          icon: AppIcons.ellipsis,
          tooltip: 'Diğer seçenekler',
          onPressed: () => isOwner ? _ownerMenu(item) : _otherMenu(item),
        ),
    ];
  }

  List<Widget> _sections(BuildContext context, Item item, bool isOwner) {
    final p = AppPalette.of(context);
    final category = Category.byId(item.category);
    final owner = isOwner ? 'Siz' : (item.ownerName.isNotEmpty ? item.ownerName : 'Kullanıcı');

    final notes = <Widget>[
      if (item.isDraft)
        const _NoteRow(icon: AppIcons.draft, text: 'Bu ilan taslak; henüz yayınlanmadı.')
      else if (isOwner && item.syncStatus != SyncStatus.synced)
        _NoteRow(
          icon: AppIcons.pending,
          text: item.syncStatus == SyncStatus.error
              ? 'Gönderilemedi. Bağlantı gelince tekrar denenecek.'
              : 'Eşitleme bekliyor. İnternet gelince gönderilecek.',
        ),
      if (!item.isOpen)
        _NoteRow(
          icon: AppIcons.resolved,
          color: p.resolved,
          text: isOwner ? 'Bu ilanı teslim edildi olarak işaretlediniz.' : 'Bu eşya sahibine ulaştı.',
        ),
    ];

    return [
      _TitleBlock(item: item),
      if (notes.isNotEmpty) GroupedSection(children: notes),
      GroupedSection(
        children: [
          _InfoRow(
            leading: GlyphIcon(category.glyph, size: 22, color: p.secondaryLabel),
            label: 'Kategori',
            value: category.name,
          ),
          _InfoRow(
            leading: Icon(AppIcons.date, size: 22, color: p.secondaryLabel),
            label: ItemFormRules.eventDateLabel(item.type),
            value: Fmt.date(item.eventDate),
          ),
          _InfoRow(
            leading: Icon(AppIcons.place, size: 22, color: p.secondaryLabel),
            label: 'Yer',
            value: item.locationName.isNotEmpty ? item.locationName : 'Belirtilmedi',
            muted: item.locationName.isEmpty,
          ),
          _InfoRow(
            leading: UserAvatar(name: isOwner ? item.ownerName : owner, size: 30),
            label: 'İlanı veren',
            value: owner,
          ),
        ],
      ),
      if (item.description.isNotEmpty)
        GroupedSection(
          header: 'Açıklama',
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.md, Gap.lg, Gap.md),
              child: SelectableText(item.description, style: AppText.body.copyWith(color: p.label)),
            ),
          ],
        ),
      if (item.hasLocation)
        GroupedSection(
          header: 'Konum',
          footer: 'Büyük haritada açmak için dokunun.',
          children: [
            MiniMap(
              position: LatLng(item.lat!, item.lng!),
              markerColor: p.forType(item.type),
              markerGlyph: Category.glyphForItem(item),
              borderRadius: 0,
              onTap: () => _openMap(item),
              semanticLabel: 'İlanın konumu. Büyük haritada açmak için dokunun.',
            ),
          ],
        ),
      if (item.isOpen && !item.isDraft)
        GroupedSection(
          header: 'Benzer ilanlar',
          footer: item.type == ItemType.lost
              ? 'Bulunan eşyalar arasından, benzerliğe göre.'
              : 'Kayıp ilanları arasından, benzerliğe göre.',
          children: [
            _SimilarItems(
              future: _matches,
              emptyText: isOwner
                  ? 'Şimdilik benzer ilan yok. Yeni bir eşleşme olursa bildirim alırsınız.'
                  : 'Şimdilik benzer ilan yok.',
              onOpen: (other) => _openSimilar(item, other, isOwner),
            ),
          ],
        ),
    ];
  }

  Widget? _buildActionBar(BuildContext context, Item item, bool isOwner) {
    final p = AppPalette.of(context);
    Widget busy() => CupertinoActivityIndicator(color: p.secondaryLabel);

    Widget child;
    if (_deleting) {
      child = const SizedBox(height: 50, child: Center(child: CupertinoActivityIndicator()));
    } else if (isOwner) {
      if (item.isDraft) {
        child = FilledButton(
          onPressed: () => context.push('/items/${item.id}/edit'),
          child: const Text('Düzenlemeye devam edin'),
        );
      } else if (item.isOpen) {
        child = FilledButton(
          onPressed: _statusBusy ? null : () => _setStatus(item, ItemStatus.resolved),
          child: _statusBusy
              ? busy()
              : const FittedBox(fit: BoxFit.scaleDown, child: Text('Teslim edildi olarak işaretleyin')),
        );
      } else {
        child = OutlinedButton(
          onPressed: _statusBusy ? null : () => _setStatus(item, ItemStatus.open),
          child: _statusBusy ? busy() : const Text('Yeniden açın'),
        );
      }
    } else {
      child = FilledButton(
        onPressed: _openingChat || item.ownerId.isEmpty ? null : () => _openChat(item),
        child: _openingChat ? busy() : const Text('Mesaj gönderin'),
      );
    }
    return BottomActionBar(child: child);
  }
}

/// Saydam gezinme çubuğu: fotoğraf üstünde yalnızca yuvarlak düğmeler,
/// kaydırınca zemin ve başlık belirir.
class _DetailNavBar extends StatelessWidget {
  const _DetailNavBar({
    required this.collapsed,
    required this.title,
    required this.onBack,
    required this.trailing,
  });

  final ValueListenable<bool> collapsed;
  final String title;
  final VoidCallback onBack;
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    const duration = Duration(milliseconds: 180);
    return ValueListenableBuilder<bool>(
      valueListenable: collapsed,
      builder: (context, solid, _) => AnimatedContainer(
        duration: duration,
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          // Bulanıklık yok: altından geçen içerik görünmesin diye dolu zemin.
          color: solid ? p.groupedBackground : p.groupedBackground.withValues(alpha: 0),
          border: Border(
            bottom: BorderSide(color: solid ? p.separator : p.separator.withValues(alpha: 0), width: 0.5),
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: SizedBox(
            height: Gap.minTap,
            child: Row(
              children: [
                const SizedBox(width: Gap.xs),
                _RoundNavButton(icon: AppIcons.back, tooltip: 'Geri', onPressed: onBack),
                Expanded(
                  child: AnimatedOpacity(
                    opacity: solid ? 1 : 0,
                    duration: duration,
                    child: ExcludeSemantics(
                      excluding: !solid,
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: AppText.headline.copyWith(color: p.label),
                      ),
                    ),
                  ),
                ),
                ...trailing,
                const SizedBox(width: Gap.xs),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Fotoğraf üstünde de okunan 32 pt yuvarlak düğme (dokunma alanı 44 pt).
class _RoundNavButton extends StatefulWidget {
  const _RoundNavButton({required this.icon, required this.tooltip, required this.onPressed});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  State<_RoundNavButton> createState() => _RoundNavButtonState();
}

class _RoundNavButtonState extends State<_RoundNavButton> {
  bool _pressed = false;

  void _set(bool v) {
    if (v != _pressed) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Tooltip(
      message: widget.tooltip,
      child: Semantics(
        button: true,
        label: widget.tooltip,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPressed,
          onTapDown: (_) => _set(true),
          onTapUp: (_) => _set(false),
          onTapCancel: () => _set(false),
          child: SizedBox.square(
            dimension: Gap.minTap,
            child: Center(
              child: AnimatedOpacity(
                opacity: _pressed ? 0.5 : 1,
                duration: const Duration(milliseconds: 100),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(color: p.cell, shape: BoxShape.circle),
                  child: Icon(widget.icon, size: 17, color: p.tint),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoHeader extends StatelessWidget {
  const _PhotoHeader({required this.item, required this.height, this.onTap});

  final Item item;
  final double height;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: item.hasPhoto,
      button: onTap != null,
      label: item.hasPhoto ? 'İlan fotoğrafı. Büyütmek için dokunun.' : null,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Hero(
                tag: 'item-photo-${item.id}',
                child: item.hasPhoto
                    ? ItemPhoto(item: item, borderRadius: 0, iconSize: 56)
                    // Fotoğraf yoksa ikon, üstteki düğmelerin altındaki alanda ortalanır.
                    : ColoredBox(
                        color: AppPalette.of(context).isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE9E9EE),
                        child: Padding(
                          padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + Gap.minTap),
                          child: ItemPhoto(item: item, borderRadius: 0, iconSize: 56),
                        ),
                      ),
              ),
              // İşlevsel karartma: durum çubuğu ve gezinme düğmeleri her
              // fotoğrafta okunur kalsın.
              if (item.hasPhoto)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: MediaQuery.paddingOf(context).top + 56,
                  child: const IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x59000000), Color(0x00000000)],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Başlık, tür/durum etiketi ve ilanın eklenme zamanı.
class _TitleBlock extends StatelessWidget {
  const _TitleBlock({required this.item});

  final Item item;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.page, Gap.lg, Gap.page, Gap.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(item.title, style: AppText.title2.copyWith(color: p.label)),
          ),
          const SizedBox(height: Gap.sm),
          Wrap(
            spacing: Gap.sm,
            runSpacing: Gap.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TypeBadge(item.type),
              if (!item.isOpen) StatusBadge(item.status),
              Text(
                item.isDraft ? 'Taslak' : '${ItemTexts.relativeTime(item.createdAt)} eklendi',
                style: AppText.footnote.copyWith(color: p.secondaryLabel),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Bilgi satırı (iOS Kişiler gibi): solda glif, üstte etiket, altta değer.
class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.leading, required this.label, required this.value, this.muted = false});

  final Widget leading;
  final String label;
  final String value;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Gap.lg, 10, Gap.lg, 10),
        child: Row(
          children: [
            SizedBox.square(dimension: 30, child: Center(child: leading)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppText.footnote.copyWith(color: p.secondaryLabel)),
                  const SizedBox(height: 1),
                  Text(value, style: AppText.body.copyWith(color: muted ? p.secondaryLabel : p.label)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoteRow extends StatelessWidget {
  const _NoteRow({required this.icon, required this.text, this.color});

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.md, Gap.lg, Gap.md),
      child: Row(
        children: [
          SizedBox.square(dimension: 30, child: Center(child: Icon(icon, size: 22, color: color ?? p.secondaryLabel))),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: AppText.subheadline.copyWith(color: p.label))),
        ],
      ),
    );
  }
}

/// Benzer ilanlar: yoğun satırlar, sağda benzerlik yüzdesi.
class _SimilarItems extends StatelessWidget {
  const _SimilarItems({required this.future, required this.emptyText, required this.onOpen});

  final Future<List<MatchResult>>? future;
  final String emptyText;
  final ValueChanged<Item> onOpen;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return FutureBuilder<List<MatchResult>>(
      future: future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const SizedBox(height: 64, child: Center(child: CupertinoActivityIndicator()));
        }
        final results = snap.data ?? const [];
        if (snap.hasError || results.isEmpty) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.md, Gap.lg, Gap.md),
            child: Text(
              snap.hasError ? 'Benzer ilanlar yüklenemedi.' : emptyText,
              style: AppText.subheadline.copyWith(color: p.secondaryLabel),
            ),
          );
        }
        return Column(
          children: [
            for (var i = 0; i < results.length; i++)
              ItemCard(
                item: results[i].item,
                trailing: MatchBadge(results[i].percent),
                separator: i < results.length - 1,
                onTap: () => onOpen(results[i].item),
              ),
          ],
        );
      },
    );
  }
}
