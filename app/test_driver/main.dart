// Dart MCP sunucusunun flutter_driver araçlarıyla (dokunma, yazma, widget
// bulma) test için giriş noktası. Normal derlemeye girmez.
//
//   flutter run -t test_driver/main.dart --dart-define=USE_EMULATOR=true
import 'package:bul_getir/main.dart' as app;
import 'package:flutter_driver/driver_extension.dart';

Future<void> main() async {
  enableFlutterDriverExtension();
  await app.main();
}
