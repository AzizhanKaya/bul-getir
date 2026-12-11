import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glyph_icon.dart';
import '../../../core/widgets/ios_page.dart';
import '../../map/map_pins.dart';

/// OpenStreetMap karo katmanı. Koyu görünümde karolar ters çevrilerek koyulaşır.
///
/// Katman, tema değişmedikçe aynı nesne olarak döndürülür; böylece
/// ebeveyn yeniden çizildiğinde karolar yeniden yüklenmez.
class OsmTileLayer extends StatefulWidget {
  const OsmTileLayer({super.key});

  @override
  State<OsmTileLayer> createState() => _OsmTileLayerState();
}

class _OsmTileLayerState extends State<OsmTileLayer> {
  TileLayer? _layer;
  Brightness? _brightness;

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    if (_layer == null || b != _brightness) {
      _brightness = b;
      _layer = TileLayer(
        urlTemplate: AppConfig.mapTileUrl,
        userAgentPackageName: AppConfig.mapUserAgent,
        maxNativeZoom: 19,
        tileBuilder: b == Brightness.dark ? darkModeTileBuilder : null,
      );
    }
    return _layer!;
  }
}

/// Küçük "© OpenStreetMap katkıcıları" etiketi (OSM kullanım koşulu).
class OsmAttribution extends StatelessWidget {
  const OsmAttribution({super.key, this.alignment = Alignment.bottomRight});

  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Align(
      alignment: alignment,
      child: Container(
        margin: const EdgeInsets.all(Gap.xs),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        decoration: BoxDecoration(
          color: p.cell.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(Gap.xs),
        ),
        child: Text('© OpenStreetMap katkıcıları', style: AppText.caption2.copyWith(color: p.secondaryLabel)),
      ),
    );
  }
}

/// Bir noktayı gösteren balon (haritaya eklenecek [Marker]). Ucu noktadadır.
Marker pinMarker(LatLng point, Color color, {AppGlyph glyph = placeGlyph, double width = 34}) => Marker(
      point: point,
      width: width,
      height: width * PinBalloon.aspect,
      alignment: Alignment.topCenter,
      child: PinBalloon(color: color, glyph: glyph, width: width),
    );

/// Etkileşimsiz küçük harita önizlemesi. Dokununca [onTap] çağrılır.
class MiniMap extends StatelessWidget {
  const MiniMap({
    super.key,
    required this.position,
    required this.markerColor,
    this.markerGlyph = placeGlyph,
    this.height = 160,
    this.zoom = 17,
    this.onTap,
    this.semanticLabel = 'Konum haritası',
    this.borderRadius = Gap.radius,
  });

  final LatLng position;
  final Color markerColor;
  final AppGlyph markerGlyph;
  final double height;
  final double zoom;
  final VoidCallback? onTap;
  final String semanticLabel;

  /// Gruplu hücre içinde 0 verilir (hücre köşesi zaten kırpar).
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Semantics(
      label: semanticLabel,
      button: onTap != null,
      excludeSemantics: true,
      child: SizedBox(
        height: height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: Stack(
            fit: StackFit.expand,
            children: [
              IgnorePointer(
                child: FlutterMap(
                  key: ValueKey(position),
                  options: MapOptions(
                    initialCenter: position,
                    initialZoom: zoom,
                    backgroundColor: p.tertiaryFill,
                    interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                  ),
                  children: [
                    const OsmTileLayer(),
                    MarkerLayer(markers: [pinMarker(position, markerColor, glyph: markerGlyph)]),
                  ],
                ),
              ),
              const IgnorePointer(child: OsmAttribution()),
              if (onTap != null)
                GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, excludeFromSemantics: true),
            ],
          ),
        ),
      ),
    );
  }
}

/// İlanın konumunu tam ekran, kaydırılabilir haritada gösterir.
class ItemLocationPage extends StatelessWidget {
  const ItemLocationPage({
    super.key,
    required this.position,
    required this.markerColor,
    this.markerGlyph = placeGlyph,
    this.title = 'Konum',
  });

  final LatLng position;
  final Color markerColor;
  final AppGlyph markerGlyph;
  final String title;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return InlinePage(
      title: title,
      body: FlutterMap(
        options: MapOptions(
          initialCenter: position,
          initialZoom: 17.5,
          minZoom: 12,
          maxZoom: 19,
          backgroundColor: p.tertiaryFill,
          interactionOptions: const InteractionOptions(
            flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
          ),
        ),
        children: [
          const OsmTileLayer(),
          MarkerLayer(markers: [pinMarker(position, markerColor, glyph: markerGlyph, width: 40)]),
          const SafeArea(top: false, child: OsmAttribution()),
        ],
      ),
    );
  }
}
