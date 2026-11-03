import 'package:latlong2/latlong.dart';

/// Konum seçici ekranın döndürdüğü sonuç.
class LocationPick {
  const LocationPick({required this.position, this.name = ''});

  final LatLng position;

  /// Kullanıcının seçtiği/yazdığı yer adı (ör. "Kütüphane 2. kat").
  final String name;
}
