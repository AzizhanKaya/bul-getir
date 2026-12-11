import 'package:bul_getir/core/theme/app_theme.dart';
import 'package:bul_getir/features/items/location_pick.dart';
import 'package:bul_getir/features/items/location_picker_screen.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoTextField;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() => initializeDateFormatting('tr_TR'));

  testWidgets('kampüs yeri çipiyle konum seçilip geri döndürülür', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    LocationPick? result;
    final router = GoRouter(
      initialLocation: '/start',
      routes: [
        GoRoute(
          path: '/start',
          builder: (_, _) => Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () async {
                    result = await context.push<LocationPick>('/location-picker');
                  },
                  child: const Text('Haritayı aç'),
                ),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/location-picker',
          builder: (_, state) => LocationPickerScreen(initial: state.extra as LocationPick?),
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(
      theme: AppTheme.light(),
      routerConfig: router,
      builder: (context, child) => MaterialUiCompatibilityBridge(child: child!),
    ));
    await tester.tap(find.text('Haritayı aç'));
    await tester.pumpAndSettle();

    expect(find.text('Bu konumu seçin'), findsOneWidget);
    expect(find.byTooltip('Konumum'), findsOneWidget);
    expect(find.byTooltip('Kampüse dönün'), findsOneWidget);

    // Kampüs merkezine en yakın yer otomatik yazılır.
    expect(find.widgetWithText(CupertinoTextField, 'Yemekhane'), findsOneWidget);

    await tester.tap(find.text('Merkez Kütüphane'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(CupertinoTextField, 'Merkez Kütüphane'), findsOneWidget);

    await tester.tap(find.text('Bu konumu seçin'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.name, 'Merkez Kütüphane');
    expect(result!.position.latitude, closeTo(40.98638, 0.0001));
    expect(result!.position.longitude, closeTo(28.72801, 0.0001));
  });

  testWidgets('elle yazılan yer adı korunur', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark(),
      builder: (context, child) => MaterialUiCompatibilityBridge(child: child!),
      home: const LocationPickerScreen(
        initial: LocationPick(position: LatLng(40.98638, 28.72801), name: 'Kütüphane 2. kat'),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(CupertinoTextField, 'Kütüphane 2. kat'), findsOneWidget);
    expect(find.textContaining('Yakın: Merkez Kütüphane'), findsOneWidget);
    expect(find.text('Adı kullanın'), findsOneWidget);

    await tester.tap(find.text('Adı kullanın'));
    await tester.pump();
    expect(find.widgetWithText(CupertinoTextField, 'Merkez Kütüphane'), findsOneWidget);
    expect(find.text('Adı kullanın'), findsNothing);
  });
}
