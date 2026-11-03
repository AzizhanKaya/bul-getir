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
    apiKey: 'demo-api-key',
    appId: '1:000000000000:android:0000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'demo-bul-getir',
    storageBucket: 'demo-bul-getir.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'demo-api-key',
    appId: '1:000000000000:ios:0000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'demo-bul-getir',
    storageBucket: 'demo-bul-getir.appspot.com',
    iosBundleId: 'com.azizhankaya.bulGetir',
  );
}
