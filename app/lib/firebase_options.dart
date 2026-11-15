// Firebase proje ayarları (bul-getir-app).
// `firebase apps:sdkconfig` çıktısından üretildi. İstemci API anahtarları
// gizli değildir; erişim Firestore/Storage güvenlik kurallarıyla korunur.
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  /// Gerçek proje ayarları.
  static FirebaseOptions get currentPlatform {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError('Bu platform desteklenmiyor.');
    }
  }

  /// Firebase Emulator Suite için demo projesi (`demo-bul-getir`).
  /// `--dart-define=USE_EMULATOR=true` ile çalıştırınca kullanılır.
  static FirebaseOptions get emulator {
    final android = defaultTargetPlatform == TargetPlatform.android;
    return FirebaseOptions(
      apiKey: 'AIzaSyDemoBulGetirEmulatorOnly000000000',
      appId: android
          ? '1:123456789012:android:0123456789abcdef012345'
          : '1:123456789012:ios:0123456789abcdef012345',
      messagingSenderId: '123456789012',
      projectId: 'demo-bul-getir',
      storageBucket: 'demo-bul-getir.appspot.com',
      iosBundleId: android ? null : 'com.azizhankaya.bulGetir',
    );
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDp8uEKeeecflQh9DFbJ6rqed8g9V8jEWg',
    appId: '1:699507473791:android:cb5e41cba9a6c1344bee4a',
    messagingSenderId: '699507473791',
    projectId: 'bul-getir-app',
    storageBucket: 'bul-getir-app.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBc9TcPdwyQXYH1yHYYNOA8dzQHEOnYB3c',
    appId: '1:699507473791:ios:dc1867bfed3f0eb24bee4a',
    messagingSenderId: '699507473791',
    projectId: 'bul-getir-app',
    storageBucket: 'bul-getir-app.firebasestorage.app',
    iosBundleId: 'com.azizhankaya.bulGetir',
  );
}
