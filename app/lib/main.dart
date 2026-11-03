import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'app_services.dart';
import 'core/config/app_config.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await initializeDateFormatting('tr_TR');
  Intl.defaultLocale = 'tr_TR';

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await _configureFirebase();

  final services = await AppServices.create();
  runApp(BulGetirApp(services: services));
}

/// Emülatör bağlantısı ve Firestore ayarları.
///
/// Uygulama SQLite'ı kendi önbelleği olarak kullandığı için Firestore'un
/// çevrimdışı kalıcılığı kapatılır; tek doğru kaynak SQLite + sunucudur.
Future<void> _configureFirebase() async {
  final useEmulator = AppConfig.useEmulator || DefaultFirebaseOptions.isPlaceholder;
  if (useEmulator) {
    final host = AppConfig.emulatorHost;
    debugPrint('Firebase Emulator Suite kullanılıyor ($host)');
    await FirebaseAuth.instance.useAuthEmulator(host, 9099);
    FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
    await FirebaseStorage.instance.useStorageEmulator(host, 9199);
  }
  FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: false);
}
