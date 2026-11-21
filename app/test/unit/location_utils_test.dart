import 'package:bul_getir/core/config/app_config.dart';
import 'package:bul_getir/data/models/category.dart';
import 'package:bul_getir/features/items/location_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

void main() {
  final library = CampusPlace.all.firstWhere((p) => p.name == 'Merkez Kütüphane');

  test('kampüs yerinin üstündeki nokta o yeri döndürür', () {
    final r = LocationUtils.nearestPlace(library.position);
    expect(r?.place, library);
    expect(r?.meters, closeTo(0, 0.5));
  });

  test('120 m içindeki en yakın yer seçilir', () {
    // Kütüphanenin ~30 m kuzeyi
    final r = LocationUtils.nearestPlace(const LatLng(40.98665, 28.72801));
    expect(r?.place, library);
    expect(r!.meters, lessThan(LocationUtils.nearbyMeters));
  });

  test('120 m dışında yer önerilmez', () {
    // Kampüsün ~1 km kuzeyi
    expect(LocationUtils.nearestPlace(const LatLng(41.0, 28.7276)), isNull);
  });

  test('sınır değiştirilebilir', () {
    expect(LocationUtils.nearestPlace(const LatLng(41.0, 28.7276), maxMeters: 5000), isNotNull);
  });

  test('kampüs içi / dışı', () {
    expect(LocationUtils.isOnCampus(AppConfig.campusCenter), isTrue);
    // Simülatörün varsayılan konumu (Cupertino)
    expect(LocationUtils.isOnCampus(const LatLng(37.3349, -122.0090)), isFalse);
  });

  test('koordinat biçimi', () {
    expect(LocationUtils.format(const LatLng(40.990312, 28.7276)), '40.99031, 28.72760');
  });
}
