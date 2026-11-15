import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/item_card.dart';
import '../../data/local/item_dao.dart';
import '../../data/models/item.dart';
import '../../data/repositories/item_repository.dart';
import 'map_pins.dart';
import 'pin_layout.dart';

/// Haritadaki tür filtresi.
enum _MapFilter {
  all('Tümü', null),
  lost('Kayıp', ItemType.lost),
  found('Bulundu', ItemType.found);

  const _MapFilter(this.label, this.type);
  final String label;
  final ItemType? type;

  static _MapFilter of(ItemType? type) => switch (type) {
        ItemType.lost => lost,
        ItemType.found => found,
        null => all,
      };
}

/// Açık ilanların haritası (OpenStreetMap).
///
/// İğneler türe göre renklidir; dokunulan iğnenin ilan kartı altta açılır.
/// Konumu olmayan ilanlar haritada gösterilmez.
class ItemsMapScreen extends StatefulWidget {
  const ItemsMapScreen({super.key, this.type});

  /// Başlangıç filtresi; `null` ise iki tür birlikte gösterilir.
  final ItemType? type;

  @override
  State<ItemsMapScreen> createState() => _ItemsMapScreenState();
}

class _ItemsMapScreenState extends State<ItemsMapScreen> with SingleTickerProviderStateMixin {
  final MapController _map = MapController();
  late final AnimationController _camera =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 550));
  VoidCallback? _cameraStep;

  late final ItemRepository _repo;
  late _MapFilter _filter;
  late Stream<List<Item>> _items;

  String? _selectedId;
  LatLng? _me;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _repo = context.read<ItemRepository>();
    _filter = _MapFilter.of(widget.type);
    _bindItems();
  }

  @override
  void dispose() {
    _camera.dispose();
    _map.dispose();
    super.dispose();
  }

  /// Akış yalnızca filtre değişince yeniden oluşturulur.
  void _bindItems() {
    _items = _repo.watchItems(ItemQuery(type: _filter.type, status: ItemStatus.open));
  }

  void _setFilter(_MapFilter f) {
    if (f == _filter) return;
    setState(() {
      _filter = f;
      _selectedId = null;
      _bindItems();
    });
  }

  void _select(Item? item) {
    if (item?.id == _selectedId) return;
    setState(() => _selectedId = item?.id);
    if (item != null) _flyTo(LatLng(item.lat!, item.lng!));
  }

  /// Kamerayı yumuşakça [target] noktasına taşır.
  void _flyTo(LatLng target, {double? zoom}) {
    final start = _map.camera;
    final from = start.center;
    final z0 = start.zoom;
    final z1 = zoom ?? z0;
    if (_cameraStep != null) _camera.removeListener(_cameraStep!);
    void step() {
      final t = Curves.easeInOutCubic.transform(_camera.value);
      _map.move(
        LatLng(
          from.latitude + (target.latitude - from.latitude) * t,
          from.longitude + (target.longitude - from.longitude) * t,
        ),
        z0 + (z1 - z0) * t,
      );
    }

    _cameraStep = step;
    _camera
      ..addListener(step)
      ..forward(from: 0);
  }

  void _backToCampus() => _flyTo(AppConfig.campusCenter, zoom: AppConfig.campusZoom);

  Future<void> _locateMe() async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      final pos = await _currentPosition();
      if (pos == null || !mounted) return;
      final me = LatLng(pos.latitude, pos.longitude);
      setState(() => _me = me);
      _flyTo(me, zoom: math.max(_map.camera.zoom, 17));
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  /// İzinleri sırasıyla kontrol eder; sorun varsa kullanıcıya söyleyip `null` döner.
  Future<Position?> _currentPosition() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _snack('Konum servisleri kapalı.',
            action: SnackBarAction(label: 'Ayarlar', onPressed: () => Geolocator.openLocationSettings()));
        return null;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        _snack('Konum izni kapalı. Ayarlardan izin verebilirsin.',
            action: SnackBarAction(label: 'Ayarlar', onPressed: () => Geolocator.openAppSettings()));
        return null;
      }
      if (permission != LocationPermission.whileInUse && permission != LocationPermission.always) {
        _snack('Konumunu göstermek için konum izni gerekiyor.');
        return null;
      }
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
    } on TimeoutException {
      final last = await Geolocator.getLastKnownPosition().catchError((_) => null);
      if (last != null) return last;
      _snack('Konum alınamadı. Açık bir alanda tekrar dene.');
    } on LocationServiceDisabledException {
      _snack('Konum servisleri kapalı.');
    } on PermissionDeniedException {
      _snack('Konumunu göstermek için konum izni gerekiyor.');
    } catch (_) {
      _snack('Konum alınamadı.');
    }
    return null;
  }

  void _snack(String message, {SnackBarAction? action}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/${_filter.type?.value ?? ItemType.lost.value}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: StreamBuilder<List<Item>>(
          stream: _items,
          builder: (context, snap) {
            final items = snap.data;
            final located = [...?items?.where((i) => i.hasLocation)];
            Item? selected;
            for (final it in located) {
              if (it.id == _selectedId) selected = it;
            }
            return Stack(
              children: [
                Positioned.fill(child: _buildMap(context, located, selected)),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: _TopBar(
                    filter: _filter,
                    onFilter: _setFilter,
                    onBack: _back,
                    info: items == null ? null : _infoFor(items.length, located.length),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _BottomPanel(
                    selected: selected,
                    locating: _locating,
                    onLocate: _locateMe,
                    onCampus: _backToCampus,
                    onOpen: (item) => context.push('/items/${item.id}'),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  ({IconData icon, String text}) _infoFor(int total, int located) {
    if (total == 0) return (icon: Icons.info_outline_rounded, text: 'Haritada gösterilecek açık ilan yok');
    if (located == 0) return (icon: Icons.location_off_outlined, text: 'Açık ilanlarda konum bilgisi yok');
    return (icon: Icons.place_outlined, text: '$located ilan haritada');
  }

  Widget _buildMap(BuildContext context, List<Item> located, Item? selected) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final tiles = TileLayer(
      urlTemplate: AppConfig.mapTileUrl,
      userAgentPackageName: AppConfig.mapUserAgent,
      maxNativeZoom: 19,
    );
    final offsets = PinLayout.offsetsFor(located);
    // Seçili iğne en üstte çizilir; diğerlerinin sırası sabit kalır.
    final ordered = [...located.where((i) => i.id != selected?.id), ?selected];

    return FlutterMap(
      mapController: _map,
      options: MapOptions(
        initialCenter: AppConfig.campusCenter,
        initialZoom: AppConfig.campusZoom,
        minZoom: 4,
        maxZoom: 19,
        backgroundColor: dark ? AppColors.darkBg : theme.colorScheme.surfaceContainerHighest,
        interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
        onTap: (_, _) => _select(null),
        onPointerDown: (_, _) => _camera.stop(),
      ),
      children: [
        // Karanlık temada karolar renk tersine çevrilerek koyulaştırılır.
        dark ? darkModeTilesContainerBuilder(context, tiles) : tiles,
        if (_me != null)
          MarkerLayer(
            markers: [
              Marker(
                point: _me!,
                width: MyLocationDot.size,
                height: MyLocationDot.size,
                child: const MyLocationDot(),
              ),
            ],
          ),
        MarkerLayer(
          markers: [
            for (final it in ordered)
              Marker(
                key: ValueKey('pin-${it.id}'),
                point: LatLng(it.lat!, it.lng!),
                width: ItemPin.markerSize.width,
                height: ItemPin.markerSize.height,
                alignment: PinLayout.alignmentFor(offsets[it.id] ?? Offset.zero, ItemPin.markerSize),
                child: ItemPin(item: it, selected: it.id == selected?.id, onTap: () => _select(it)),
              ),
          ],
        ),
      ],
    );
  }
}

/// Geri düğmesi, tür filtresi ve bilgi hapı.
class _TopBar extends StatelessWidget {
  const _TopBar({required this.filter, required this.onFilter, required this.onBack, required this.info});

  final _MapFilter filter;
  final ValueChanged<_MapFilter> onFilter;
  final VoidCallback onBack;
  final ({IconData icon, String text})? info;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final selectedBg = switch (filter) {
      _MapFilter.all => dark ? AppColors.navySoft : AppColors.navy,
      _MapFilter.lost => AppColors.lost,
      _MapFilter.found => AppColors.found,
    };
    final selectedFg = filter == _MapFilter.all && dark ? AppColors.darkInk : Colors.white;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.sm, Gap.lg, 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _MapButton(icon: Icons.arrow_back_rounded, tooltip: 'Geri', onPressed: onBack),
                const SizedBox(width: Gap.sm),
                Expanded(
                  child: SegmentedButton<_MapFilter>(
                    segments: [
                      for (final f in _MapFilter.values) ButtonSegment(value: f, label: Text(f.label)),
                    ],
                    selected: {filter},
                    showSelectedIcon: false,
                    expandedInsets: EdgeInsets.zero,
                    onSelectionChanged: (s) => onFilter(s.first),
                    style: SegmentedButton.styleFrom(
                      backgroundColor: scheme.surface,
                      foregroundColor: scheme.onSurface,
                      selectedBackgroundColor: selectedBg,
                      selectedForegroundColor: selectedFg,
                      side: BorderSide(color: scheme.outlineVariant),
                      textStyle: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: info == null
                  ? const SizedBox(key: ValueKey('none'), height: 0)
                  : Padding(
                      key: ValueKey(info!.text),
                      padding: const EdgeInsets.only(top: Gap.sm),
                      child: _InfoChip(icon: info!.icon, text: info!.text),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: 6),
        decoration: ShapeDecoration(
          color: scheme.surface,
          shape: StadiumBorder(side: BorderSide(color: scheme.outlineVariant)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: scheme.onSurfaceVariant),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(color: scheme.onSurface),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Atıf, harita düğmeleri ve seçili ilanın kartı.
class _BottomPanel extends StatelessWidget {
  const _BottomPanel({
    required this.selected,
    required this.locating,
    required this.onLocate,
    required this.onCampus,
    required this.onOpen,
  });

  final Item? selected;
  final bool locating;
  final VoidCallback onLocate;
  final VoidCallback onCampus;
  final ValueChanged<Item> onOpen;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final item = selected;

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(Gap.lg, 0, Gap.lg, Gap.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: SimpleAttributionLayer.singleLink(
                  text: '© OpenStreetMap katkıcıları',
                  alignment: Alignment.bottomLeft,
                  backgroundColor: scheme.surface.withValues(alpha: 0.85),
                  foregroundColor: scheme.onSurfaceVariant,
                  textStyle: const TextStyle(fontSize: 11),
                ),
              ),
              const SizedBox(width: Gap.md),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _MapButton(icon: Icons.school_outlined, tooltip: 'Kampüse dön', onPressed: onCampus),
                  const SizedBox(height: Gap.md),
                  _MapButton(
                    icon: Icons.my_location_rounded,
                    tooltip: 'Konumum',
                    onPressed: locating ? null : onLocate,
                    busy: locating,
                    iconColor: scheme.primary,
                  ),
                ],
              ),
            ],
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.bottomCenter,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween(begin: const Offset(0, 0.15), end: Offset.zero).animate(animation),
                  child: child,
                ),
              ),
              child: item == null
                  ? const SizedBox(key: ValueKey('none'), width: double.infinity)
                  : Padding(
                      key: ValueKey(item.id),
                      padding: const EdgeInsets.only(top: Gap.md),
                      child: ItemCard(item: item, showType: true, onTap: () => onOpen(item)),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Harita üzerindeki yuvarlak düğme (yüzey rengi, 1 px kenarlık, 48 px).
class _MapButton extends StatelessWidget {
  const _MapButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.busy = false,
    this.iconColor,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool busy;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: scheme.surface,
        disabledBackgroundColor: scheme.surface,
        foregroundColor: iconColor ?? scheme.onSurface,
        side: BorderSide(color: scheme.outlineVariant),
        fixedSize: const Size.square(48),
      ),
      icon: busy
          ? SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: iconColor ?? scheme.onSurface),
            )
          : Icon(icon),
    );
  }
}
