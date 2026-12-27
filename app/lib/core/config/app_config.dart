import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;
import 'package:latlong2/latlong.dart';

/// Uygulama genelindeki sabit ayarlar.
///
/// Derleme zamanı bayrakları `--dart-define` ile verilir:
/// * `USE_EMULATOR=true`  → Firebase Emulator Suite'e bağlanır (yerel test).
/// * `EMULATOR_HOST=...`  → Emülatör adresi (varsayılan iOS'ta 127.0.0.1, Android'de 10.0.2.2).
/// * `USE_STORAGE=true`   → Fotoğrafları Cloud Storage'a yükler. Varsayılan
///   olarak yalnızca emülatörde açıktır; ücretsiz Spark planında Storage
///   kovası açılamadığı için gerçek projede fotoğraflar sıkıştırılıp
///   Firestore'da saklanır.
class AppConfig {
  AppConfig._();

  static const String appName = 'Bul-Getir';
  static const String appTagline = 'Kampüs kayıp eşya ilan uygulaması';

  static const bool useEmulator =
      bool.fromEnvironment('USE_EMULATOR', defaultValue: false);
  static const String _emulatorHostOverride = String.fromEnvironment('EMULATOR_HOST');

  /// Emülatör adresi. `localhost` bazı sistemlerde IPv6'ya (::1) çözülüp
  /// yalnızca 127.0.0.1'i dinleyen Firestore emülatörüne ulaşamadığı için açık
  /// IPv4 kullanılır; Android emülatöründe bilgisayar 10.0.2.2'dir.
  static String get emulatorHost {
    if (_emulatorHostOverride.isNotEmpty) return _emulatorHostOverride;
    return defaultTargetPlatform == TargetPlatform.android ? '10.0.2.2' : '127.0.0.1';
  }
  static const bool useCloudStorage =
      bool.fromEnvironment('USE_STORAGE', defaultValue: useEmulator);

  /// Kampüs merkezi (İÜC Avcılar Yerleşkesi). Harita varsayılan olarak buraya açılır.
  static const LatLng campusCenter = LatLng(40.9882, 28.7260);
  static const double campusZoom = 16.2;

  /// OpenStreetMap karo sunucusu (API anahtarı gerektirmez).
  static const String mapTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String mapUserAgent = 'com.azizhankaya.bulgetir';

  /// Kayıt yalnızca okul e-postasıyla yapılabilir: `@...edu.tr` uzantılı adresler.
  static final RegExp schoolEmailPattern =
      RegExp(r'^[^@\s]+@([a-z0-9-]+\.)*edu\.tr$', caseSensitive: false);

  /// İnternet erişimi bu adreslere kısa bir TCP bağlantısıyla denenir.
  static const List<({String host, int port})> networkProbeTargets = [
    (host: 'firestore.googleapis.com', port: 443),
    (host: '1.1.1.1', port: 443),
  ];

  /// Erişim denemesi aralığı. Emülatörde (sunum ve test) değişiklik hemen
  /// görünsün diye sık, gerçek kullanımda pil için seyrektir.
  static const Duration networkProbeInterval = Duration(seconds: useEmulator ? 2 : 15);

  /// Fotoğraflar yüklenmeden önce bu boyuta küçültülür (kota için).
  static const double photoMaxWidth = 1280;
  static const int photoQuality = 70;

  /// Firestore'da saklanan satır içi fotoğraflar için daha küçük sınır.
  static const double inlinePhotoMaxWidth = 900;
  static const int inlinePhotoQuality = 55;

  /// Eşleştirme: bu puanın üstündeki ilanlar "benzer" sayılır (0–1).
  static const double matchThreshold = 0.55;

  /// Eşleştirmede dikkate alınan en uzun tarih farkı.
  static const Duration matchDateWindow = Duration(days: 30);

  /// QR etiket bağlantısı: `bulgetir://app/tag/<id>` (uygulamada `/tag/<id>` rotası).
  static const String tagScheme = 'bulgetir';
  static String tagUri(String tagId) => '$tagScheme://app/tag/$tagId';

  /// QR içeriğinden etiket id'sini çıkarır. Geçersizse `null`.
  static String? parseTagId(String raw) {
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || uri.scheme != tagScheme) return null;
    final segs = [if (uri.host.isNotEmpty && uri.host != 'app') uri.host, ...uri.pathSegments];
    final i = segs.indexOf('tag');
    if (i < 0 || i + 1 >= segs.length) return null;
    final id = segs[i + 1];
    return id.isEmpty ? null : id;
  }
}
