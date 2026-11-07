import 'package:bul_getir/core/theme/app_theme.dart';
import 'package:bul_getir/features/auth/onboarding_screen.dart';
import 'package:bul_getir/features/auth/splash_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'auth_profile_fakes.dart';

void main() {
  testWidgets('açılış ekranı adı ve sloganı gösterir', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: const SplashScreen()));
    expect(find.text('Bul-Getir'), findsOneWidget);
    expect(find.text('Kampüs kayıp eşya ilan uygulaması'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('tanıtım üç adımda ilerler ve girişe geçer', (tester) async {
    final h = TestHarness(auth: FakeAuthController());
    await h.pump(tester, location: '/onboarding', screens: {'/onboarding': () => const OnboardingScreen()});

    expect(find.text('Kaybeden ilan açar'), findsOneWidget);
    await tester.tap(find.text('Devam'));
    await tester.pumpAndSettle();
    expect(find.text('Bulan ilan girer'), findsOneWidget);
    await tester.tap(find.text('Devam'));
    await tester.pumpAndSettle();
    expect(find.text('Eşleşme ve teslim'), findsOneWidget);

    expect(h.settings.onboarded, isFalse);
    await tester.tap(find.text('Başlayalım'));
    await tester.pumpAndSettle();

    expect(h.settings.onboarded, isTrue);
    expect(find.text('route:/login'), findsOneWidget);
  });

  testWidgets('"Atla" tanıtımı bitirir', (tester) async {
    final h = TestHarness(auth: FakeAuthController());
    await h.pump(
      tester,
      location: '/onboarding',
      screens: {'/onboarding': () => const OnboardingScreen()},
      theme: AppTheme.dark(),
    );

    await tester.tap(find.text('Atla'));
    await tester.pumpAndSettle();

    expect(h.settings.onboarded, isTrue);
    expect(find.text('route:/login'), findsOneWidget);
  });

  testWidgets('küçük ekranda ve büyük yazıda taşma olmaz', (tester) async {
    final h = TestHarness(auth: FakeAuthController());
    await h.pump(
      tester,
      location: '/onboarding',
      screens: {'/onboarding': () => const OnboardingScreen()},
      size: const Size(320, 568),
      textScale: 1.4,
    );
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Devam'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Başlayalım'), findsOneWidget);
  });
}
