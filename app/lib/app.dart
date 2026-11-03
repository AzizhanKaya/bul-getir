import 'dart:async';

import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app_services.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/settings_controller.dart';

/// Kök widget: servis sağlayıcıları, tema ve yönlendirme.
class BulGetirApp extends StatefulWidget {
  const BulGetirApp({super.key, required this.services});

  final AppServices services;

  @override
  State<BulGetirApp> createState() => _BulGetirAppState();
}

class _BulGetirAppState extends State<BulGetirApp> {
  late final AppRouter _router =
      AppRouter(auth: widget.services.auth, settings: widget.services.settings);
  StreamSubscription<String>? _tapSub;

  @override
  void initState() {
    super.initState();
    // Bildirime dokunulunca ilgili ekranı aç.
    _tapSub = widget.services.notifications.taps.listen((route) {
      if (widget.services.auth.isLoggedIn) _router.router.push(route);
    });
  }

  @override
  void dispose() {
    _tapSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: widget.services.providers,
      child: Consumer<SettingsController>(
        builder: (context, settings, _) => MaterialApp.router(
          title: 'Bul-Getir',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: settings.themeMode,
          locale: const Locale('tr', 'TR'),
          supportedLocales: const [Locale('tr', 'TR'), Locale('en', 'US')],
          localizationsDelegates: const [
            ...GlobalMaterialLocalizations.delegates,
            GlobalWidgetsLocalizations.delegate,
          ],
          routerConfig: _router.router,
          builder: (context, child) => MaterialUiCompatibilityBridge(child: child!),
        ),
      ),
    );
  }
}
