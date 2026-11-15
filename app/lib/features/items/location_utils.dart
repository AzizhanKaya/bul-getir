import 'package:latlong2/latlong.dart';

import '../../core/config/app_config.dart';
import '../../data/models/category.dart';

/// Konumla ilgili saf yardımcılar (birim testleri: `test/unit/location_utils_test.dart`).
class LocationUtils {
  LocationUtils._();

  static const Distance _distance = Distance();

  /// Bir yerin kampüs yeri sayılması için en fazla uzaklık.
  static const double nearbyMeters = 120;

  /// Bu uzaklıktan sonrası "kampüs dışı" sayılır.
  static const double campusRadiusMeters = 2000;

  static double metersBetween(LatLng a, LatLng b) => _distance.as(LengthUnit.Meter, a, b);

  /// [point] noktasına [maxMeters] içindeki en yakın kampüs yeri.
  static ({CampusPlace place, double meters})? nearestPlace(
    LatLng point, {
    double maxMeters = nearbyMeters,
    List<CampusPlace> places = CampusPlace.all,
  }) {
    ({CampusPlace place, double meters})? best;
    for (final p in places) {
      final m = metersBetween(point, p.position);
      if (m <= maxMeters && (best == null || m < best.meters)) best = (place: p, meters: m);
    }
    return best;
  }

  static bool isOnCampus(LatLng point) =>
      metersBetween(point, AppConfig.campusCenter) <= campusRadiusMeters;

  /// "40.99031, 28.72760"
  static String format(LatLng p) => '${p.latitude.toStringAsFixed(5)}, ${p.longitude.toStringAsFixed(5)}';
}
