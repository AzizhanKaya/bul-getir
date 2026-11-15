import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_theme.dart';

/// OpenStreetMap karo katmanı. Koyu temada karolar koyulaştırılır.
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

/// Küçük "© OpenStreetMap" etiketi (OSM kullanım koşulu).
class OsmAttribution extends StatelessWidget {
  const OsmAttribution({super.key, this.alignment = Alignment.bottomRight});

  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: alignment,
      child: Container(
        margin: const EdgeInsets.all(Gap.xs),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: scheme.surface.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          '© OpenStreetMap katkıcıları',
          style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
        ),
      ),
    );
  }
}

/// Damla biçimli harita iğnesi. Ucu widget'ın alt ortasındadır.
class MapPin extends StatelessWidget {
  const MapPin({super.key, required this.color, this.size = 44});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final outline = Theme.of(context).colorScheme.surface;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.location_on, size: size, color: outline),
          Icon(Icons.location_on, size: size - 6, color: color),
          Positioned(
            top: size * 0.24,
            child: Container(
              width: size * 0.26,
              height: size * 0.26,
              decoration: BoxDecoration(color: outline, shape: BoxShape.circle),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bir noktayı gösteren iğne (haritaya eklenecek [Marker]).
Marker pinMarker(LatLng point, Color color, {double size = 44}) => Marker(
      point: point,
      width: size,
      height: size,
      alignment: Alignment.topCenter,
      child: MapPin(color: color, size: size),
    );

/// Etkileşimsiz küçük harita önizlemesi. Dokununca [onTap] çağrılır.
class MiniMap extends StatelessWidget {
  const MiniMap({
    super.key,
    required this.position,
    required this.markerColor,
    this.height = 160,
    this.zoom = 17,
    this.onTap,
    this.semanticLabel = 'Konum haritası',
    this.overlay,
  });

  final LatLng position;
  final Color markerColor;
  final double height;
  final double zoom;
  final VoidCallback? onTap;
  final String semanticLabel;

  /// Haritanın üstüne konan ek düğmeler (ör. konumu kaldır).
  final Widget? overlay;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: semanticLabel,
      button: onTap != null,
      child: Container(
        height: height,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(Gap.radius),
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Gap.radius),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              child: FlutterMap(
                key: ValueKey(position),
                options: MapOptions(
                  initialCenter: position,
                  initialZoom: zoom,
                  backgroundColor: scheme.surfaceContainerHigh,
                  interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                ),
                children: [
                  const OsmTileLayer(),
                  MarkerLayer(markers: [pinMarker(position, markerColor, size: 40)]),
                ],
              ),
            ),
            const IgnorePointer(child: OsmAttribution()),
            if (onTap != null)
              Material(
                type: MaterialType.transparency,
                child: InkWell(onTap: onTap),
              ),
            ?overlay,
          ],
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
    this.title = 'Konum',
  });

  final LatLng position;
  final Color markerColor;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: FlutterMap(
        options: MapOptions(
          initialCenter: position,
          initialZoom: 17.5,
          minZoom: 12,
          maxZoom: 19,
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
          interactionOptions: const InteractionOptions(
            flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
          ),
        ),
        children: [
          const OsmTileLayer(),
          MarkerLayer(markers: [pinMarker(position, markerColor, size: 48)]),
          const SafeArea(top: false, child: OsmAttribution()),
        ],
      ),
    );
  }
}
