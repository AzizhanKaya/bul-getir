import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoTextField, OverlayVisibilityMode;
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_icons.dart';
import '../../data/models/category.dart';
import '../map/map_controls.dart';
import '../map/map_pins.dart';
import 'item_form_rules.dart';
import 'location_pick.dart';
import 'location_utils.dart';
import 'widgets/ios_controls.dart';
import 'widgets/mini_map.dart';

/// Haritadan konum seçme (tam ekran). Harita ortadaki sabit iğnenin altında
/// kaydırılır; haritaya dokunmak da o noktaya götürür. Sonuç
/// `context.pop(LocationPick)` ile döner.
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
    final controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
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

  void _backToCampus() {
    FocusScope.of(context).unfocus();
    _animateTo(AppConfig.campusCenter, zoom: AppConfig.campusZoom);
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
      _snack('Konum izni verilmedi. İğneyi haritada kendiniz taşıyabilirsiniz.');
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
    final p = AppPalette.of(context);
    final initial = widget.initial;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: p.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: p.groupedBackground,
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
                      backgroundColor: p.groupedBackground,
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
                        builder: (context, moving, _) => _CenterPin(lifted: moving, color: p.tint),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.only(top: Gap.sm),
                        child: Row(
                          children: [
                            const SizedBox(width: Gap.page),
                            MapRoundButton(icon: AppIcons.back, tooltip: 'Geri', onPressed: () => context.pop()),
                            Expanded(child: _PlaceChips(onSelected: _jumpToPlace)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: Gap.page,
                    bottom: Gap.page,
                    child: Column(
                      children: [
                        MapRoundButton(icon: AppIcons.campus, tooltip: 'Kampüse dönün', onPressed: _backToCampus),
                        const SizedBox(height: Gap.sm),
                        MapRoundButton(
                          icon: AppIcons.myLocation,
                          tooltip: 'Konumum',
                          busy: _locating,
                          onPressed: _useMyLocation,
                        ),
                      ],
                    ),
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
      ),
    );
  }
}

/// Ortadaki sabit iğne. Ucu tam harita merkezine denk gelir; harita
/// kaydırılırken hafifçe yukarı kalkar (hareket azaltıldıysa kalkmaz).
class _CenterPin extends StatelessWidget {
  const _CenterPin({required this.lifted, required this.color});

  final bool lifted;
  final Color color;

  static const double _width = 36;
  static const double _lift = 10;

  @override
  Widget build(BuildContext context) {
    final height = _width * PinBalloon.aspect;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    // Kutunun ortası harita merkezidir; iğnenin ucu oraya oturur.
    final box = 2 * (height + _lift + 2);
    return SizedBox(
      width: _width,
      height: box,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1.5),
            ),
          ),
          AnimatedPositioned(
            duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 150),
            curve: Curves.easeOut,
            top: box / 2 - height - (lifted && !reduceMotion ? _lift : 0),
            child: PinBalloon(color: color, glyph: placeGlyph, width: _width),
          ),
        ],
      ),
    );
  }
}

/// Kampüs yerlerine hızlı atlama kapsülleri (harita üzerinde okunur zemin).
class _PlaceChips extends StatelessWidget {
  const _PlaceChips({required this.onSelected});

  final ValueChanged<CampusPlace> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: CapsuleChip.extent,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Gap.sm),
        itemCount: CampusPlace.all.length,
        separatorBuilder: (_, _) => const SizedBox(width: Gap.sm),
        itemBuilder: (context, i) {
          final place = CampusPlace.all[i];
          return CapsuleChip(
            label: place.name,
            onMap: true,
            semanticLabel: '${place.name} konumuna gidin',
            onTap: () => onSelected(place),
          );
        },
      ),
    );
  }
}

/// Alttaki panel: yer adı, en yakın kampüs yeri önerisi ve seçim düğmesi.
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
    final p = AppPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.groupedBackground,
        border: Border(top: BorderSide(color: p.separator, width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: Gap.sm),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Gap.page, Gap.md, Gap.page, 0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CupertinoTextField(
                controller: nameController,
                maxLength: ItemFormRules.placeMax,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                placeholder: 'Yer adı, örn. Kütüphane 2. kat',
                clearButtonMode: OverlayVisibilityMode.editing,
                style: AppText.body.copyWith(color: p.label),
                placeholderStyle: AppText.body.copyWith(color: p.placeholder),
                padding: const EdgeInsets.symmetric(horizontal: Gap.sm, vertical: 11),
                prefix: Padding(
                  padding: const EdgeInsets.only(left: Gap.md),
                  child: Icon(AppIcons.place, size: 18, color: p.secondaryLabel),
                ),
                decoration: BoxDecoration(color: p.cell, borderRadius: BorderRadius.circular(Gap.radius)),
              ),
              ListenableBuilder(
                listenable: Listenable.merge([center, nameController]),
                builder: (context, _) => _hint(context, center.value),
              ),
              FilledButton(onPressed: onConfirm, child: const Text('Bu konumu seçin')),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hint(BuildContext context, LatLng point) {
    final p = AppPalette.of(context);
    final nearest = LocationUtils.nearestPlace(point);
    final IconData icon;
    final String text;
    Widget? action;
    if (nearest != null) {
      icon = AppIcons.campus;
      text = 'Yakın: ${nearest.place.name} · ${Fmt.distance(nearest.meters)}';
      if (nameController.text.trim() != nearest.place.name) {
        action = TextButton(
          onPressed: () => onUseNearest(nearest.place.name),
          style: TextButton.styleFrom(textStyle: AppText.subheadline.copyWith(fontWeight: FontWeight.w600)),
          child: const Text('Adı kullanın'),
        );
      }
    } else if (!LocationUtils.isOnCampus(point)) {
      icon = AppIcons.info;
      text = 'Kampüs dışında bir nokta';
    } else {
      icon = AppIcons.place;
      text = LocationUtils.format(point);
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: Gap.minTap + Gap.xs),
      child: Row(
        children: [
          const SizedBox(width: Gap.xs),
          Icon(icon, size: 15, color: p.secondaryLabel),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.footnote.copyWith(color: p.secondaryLabel),
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}
