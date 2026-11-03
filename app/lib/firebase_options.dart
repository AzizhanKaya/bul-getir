// Bu dosya `flutterfire configure` ile gerçek proje ayarlarıyla yeniden
// üretilir. Şu anki değerler Firebase Emulator Suite içindir (demo projesi).
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  /// Gerçek Firebase projesi yapılandırılmadıysa `true` (emülatör zorunlu).
  static const bool isPlaceholder = true;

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

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDemoBulGetirEmulatorOnly000000000',
    appId: '1:123456789012:android:0123456789abcdef012345',
    messagingSenderId: '123456789012',
    projectId: 'demo-bul-getir',
    storageBucket: 'demo-bul-getir.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDemoBulGetirEmulatorOnly000000000',
    appId: '1:123456789012:ios:0123456789abcdef012345',
    messagingSenderId: '123456789012',
    projectId: 'demo-bul-getir',
    storageBucket: 'demo-bul-getir.appspot.com',
    iosBundleId: 'com.azizhankaya.bulGetir',
  );
}
