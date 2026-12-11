import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/category.dart';
import 'item_form_rules.dart';
import 'location_pick.dart';
import 'location_utils.dart';
import '../map/map_pins.dart';
import 'widgets/mini_map.dart';

/// Haritadan konum seçme. Harita sabit iğnenin altında kaydırılır; haritaya
/// dokunmak da o noktaya götürür. Sonuç `context.pop(LocationPick)` ile döner.
class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({super.key, this.initial});

  final LocationPick? initial;

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> with TickerProviderStateMixin {
  final _map = MapController();
  final _nameCtrl = TextEditingController();
  late final ValueNotifier<LatLng> _center;
  final _moving = ValueNotifier<bool>(false);

  /// Kullanıcı yer adını kendisi yazdıysa otomatik doldurma yapılmaz.
  bool _nameEdited = false;
  bool _settingName = false;
  bool _locating = false;
  Timer? _movingTimer;
  AnimationController? _anim;

  @override
  void initState() {
    super.initState();
    final start = widget.initial?.position ?? AppConfig.campusCenter;
    _center = ValueNotifier(start);
    final nearest = LocationUtils.nearestPlace(start);
    final initialName = widget.initial?.name.trim() ?? '';
    if (initialName.isNotEmpty) {
      _setName(initialName);
      // Yalnızca otomatik gelen bir kampüs yeri adıysa, harita kaydıkça güncellensin.
      _nameEdited = nearest?.place.name != initialName;
    } else if (nearest != null) {
      _setName(nearest.place.name);
    }
    _nameCtrl.addListener(_onNameChanged);
  }

  @override
  void dispose() {
    _movingTimer?.cancel();
    _anim?.dispose();
    _nameCtrl.dispose();
    _center.dispose();
    _moving.dispose();
    _map.dispose();
    super.dispose();
  }

  void _setName(String name) {
    if (_nameCtrl.text == name) return;
    _settingName = true;
    _nameCtrl.value = TextEditingValue(
      text: name,
      selection: TextSelection.collapsed(offset: name.length),
    );
    _settingName = false;
  }

  void _onNameChanged() {
    if (_settingName) return;
    // Alan temizlenirse otomatik doldurma yeniden başlar.
    _nameEdited = _nameCtrl.text.trim().isNotEmpty;
  }

  void _onPositionChanged(MapCamera camera, bool hasGesture) {
    _center.value = camera.center;
    if (hasGesture) {
      _moving.value = true;
      _movingTimer?.cancel();
      _movingTimer = Timer(const Duration(milliseconds: 180), () => _moving.value = false);
    }
    if (!_nameEdited) {
      _setName(LocationUtils.nearestPlace(camera.center)?.place.name ?? '');
    }
  }

  void _animateTo(LatLng dest, {double? zoom}) {
    final camera = _map.camera;
    final targetZoom = zoom ?? camera.zoom;
    _anim?.dispose();
    _anim = null;
    if (MediaQuery.disableAnimationsOf(context)) {
      _map.move(dest, targetZoom);
      return;
    }
    final lat = Tween<double>(begin: camera.center.latitude, end: dest.latitude);
    final lng = Tween<double>(begin: camera.center.longitude, end: dest.longitude);
    final z = Tween<double>(begin: camera.zoom, end: targetZoom);
    final controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 450));
    final curve = CurvedAnimation(parent: controller, curve: Curves.easeInOutCubic);
    controller.addListener(() {
      _map.move(LatLng(lat.evaluate(curve), lng.evaluate(curve)), z.evaluate(curve));
    });
    _anim = controller;
    controller.forward();
  }

  void _jumpToPlace(CampusPlace place) {
    FocusScope.of(context).unfocus();
    _nameEdited = false;
    _setName(place.name);
    _animateTo(place.position, zoom: _map.camera.zoom < 17.5 ? 17.5 : null);
  }

  Future<void> _useMyLocation() async {
    if (_locating) return;
    FocusScope.of(context).unfocus();
    setState(() => _locating = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _snack('Konum servisleri kapalı. Ayarlardan açabilirsiniz.',
            action: const SnackBarAction(label: 'Ayarlar', onPressed: Geolocator.openLocationSettings));
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        _snack('Konum izni verilmedi. İğneyi haritada kendiniz taşıyabilirsiniz.');
        return;
      }
      if (permission == LocationPermission.deniedForever || permission == LocationPermission.unableToDetermine) {
        _snack('Konum izni kapalı. Ayarlardan izin verebilirsiniz.',
            action: const SnackBarAction(label: 'Ayarlar', onPressed: Geolocator.openAppSettings));
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (!mounted) return;
      final point = LatLng(pos.latitude, pos.longitude);
      _animateTo(point, zoom: 17.5);
      if (!LocationUtils.isOnCampus(point)) {
        _snack('Konumunuz kampüsün dışında görünüyor. İğneyi kampüste bir yere taşıyabilirsiniz.');
      }
    } on TimeoutException {
      _snack('Konum alınamadı. Açık bir alanda tekrar deneyin.');
    } on LocationServiceDisabledException {
      _snack('Konum servisleri kapalı. Ayarlardan açabilirsiniz.');
    } on PermissionDeniedException {
      _snack('Konum izni verilmedi.');
    } catch (e) {
      debugPrint('Konum alınamadı: $e');
      _snack('Konum alınamadı. Tekrar deneyin.');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _snack(String message, {SnackBarAction? action}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  void _confirm() {
    context.pop(LocationPick(position: _center.value, name: _nameCtrl.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final initial = widget.initial;
    return Scaffold(
      appBar: AppBar(title: const Text('Konum seç')),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _map,
                  options: MapOptions(
                    initialCenter: _center.value,
                    initialZoom: initial != null ? 17.5 : AppConfig.campusZoom,
                    minZoom: 12,
                    maxZoom: 19,
                    backgroundColor: scheme.surfaceContainerHigh,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                    ),
                    onTap: (_, point) {
                      FocusScope.of(context).unfocus();
                      _animateTo(point);
                    },
                    onPositionChanged: _onPositionChanged,
                  ),
                  children: const [
                    OsmTileLayer(),
                    OsmAttribution(alignment: Alignment.bottomLeft),
                  ],
                ),
                IgnorePointer(
                  child: Center(
                    child: ValueListenableBuilder<bool>(
                      valueListenable: _moving,
                      builder: (context, moving, _) => _CenterPin(lifted: moving, color: scheme.primary),
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: _PlaceChips(onSelected: _jumpToPlace),
                ),
                Positioned(
                  right: Gap.lg,
                  bottom: Gap.lg,
                  child: _MyLocationButton(busy: _locating, onPressed: _useMyLocation),
                ),
              ],
            ),
          ),
          _BottomPanel(
            nameController: _nameCtrl,
            center: _center,
            onUseNearest: (name) {
              _nameEdited = false;
              _setName(name);
            },
            onConfirm: _confirm,
          ),
        ],
      ),
    );
  }
}

/// Ortadaki sabit iğne. Ucu tam harita merkezine denk gelir; harita
/// kaydırılırken hafifçe yukarı kalkar.
class _CenterPin extends StatelessWidget {
  const _CenterPin({required this.lifted, required this.color});

  final bool lifted;
  final Color color;

  static const double _size = 52;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: _size,
      height: _size * 2,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Tam merkez noktası
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: scheme.surface, width: 1.5),
            ),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOut,
            // İkonun ucu kutunun ~%92'sindedir; uç merkeze otursun.
            top: _size - _size * 0.92 - (lifted ? 10 : 0),
            child: PinBalloon(color: color, glyph: placeGlyph, width: _size * 0.66),
          ),
        ],
      ),
    );
  }
}

class _PlaceChips extends StatelessWidget {
  const _PlaceChips({required this.onSelected});

  final ValueChanged<CampusPlace> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: Gap.sm),
        itemCount: CampusPlace.all.length,
        separatorBuilder: (_, _) => const SizedBox(width: Gap.sm),
        itemBuilder: (context, i) {
          final place = CampusPlace.all[i];
          return ActionChip(
            avatar: Icon(Icons.place_outlined, size: 18, color: scheme.onSurfaceVariant),
            label: Text(place.name),
            onPressed: () => onSelected(place),
            backgroundColor: scheme.surface,
            side: BorderSide(color: scheme.outlineVariant),
            shape: const StadiumBorder(),
            labelStyle: theme.textTheme.labelLarge?.copyWith(color: scheme.onSurface),
          );
        },
      ),
    );
  }
}

class _MyLocationButton extends StatelessWidget {
  const _MyLocationButton({required this.busy, required this.onPressed});

  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FilledButton.icon(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        disabledBackgroundColor: scheme.surface,
        disabledForegroundColor: scheme.onSurfaceVariant,
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: Gap.lg),
        side: BorderSide(color: scheme.outlineVariant),
        shape: const StadiumBorder(),
        textStyle: Theme.of(context).textTheme.labelLarge,
      ),
      icon: busy
          ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.my_location_rounded, size: 20),
      label: const Text('Konumumu kullan'),
    );
  }
}

class _BottomPanel extends StatelessWidget {
  const _BottomPanel({
    required this.nameController,
    required this.center,
    required this.onUseNearest,
    required this.onConfirm,
  });

  final TextEditingController nameController;
  final ValueListenable<LatLng> center;
  final ValueChanged<String> onUseNearest;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.lg, Gap.lg, Gap.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: nameController,
                maxLength: ItemFormRules.placeMax,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Yer adı',
                  hintText: 'Örn. Kütüphane 2. kat',
                  prefixIcon: Icon(Icons.place_outlined),
                  counterText: '',
                ),
              ),
              const SizedBox(height: Gap.sm),
              ListenableBuilder(
                listenable: Listenable.merge([center, nameController]),
                builder: (context, _) => _hint(context, center.value),
              ),
              const SizedBox(height: Gap.sm),
              FilledButton.icon(
                onPressed: onConfirm,
                icon: const Icon(Icons.check_rounded),
                label: const Text('Bu konumu seç'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hint(BuildContext context, LatLng point) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final nearest = LocationUtils.nearestPlace(point);
    final IconData icon;
    final String text;
    Widget? action;
    if (nearest != null) {
      icon = Icons.near_me_outlined;
      text = 'Yakın: ${nearest.place.name} · ${Fmt.distance(nearest.meters)}';
      if (nameController.text.trim() != nearest.place.name) {
        action = TextButton(
          onPressed: () => onUseNearest(nearest.place.name),
          child: const Text('Adı kullan'),
        );
      }
    } else if (!LocationUtils.isOnCampus(point)) {
      icon = Icons.info_outline_rounded;
      text = 'Kampüs dışında bir nokta';
    } else {
      icon = Icons.my_location_rounded;
      text = LocationUtils.format(point);
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Row(
        children: [
          Icon(icon, size: 16, color: muted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}
