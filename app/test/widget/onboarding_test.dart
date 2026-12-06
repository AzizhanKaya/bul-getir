import 'package:bul_getir/core/theme/app_theme.dart';
import 'package:bul_getir/core/widgets/app_logo.dart';
import 'package:bul_getir/features/auth/onboarding_screen.dart';
import 'package:bul_getir/features/auth/splash_screen.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'auth_profile_fakes.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets('açılış ekranı simgeyi, adı ve göstergeyi gösterir (${dark ? 'koyu' : 'açık'})', (tester) async {
      await tester.pumpWidget(MaterialApp(theme: dark ? AppTheme.dark() : AppTheme.light(), home: const SplashScreen()));
      await tester.pump();
      expect(find.byType(AppLogo), findsOneWidget);
      expect(find.text('Bul-Getir'), findsOneWidget);
      expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
    });
  }

  testWidgets('tanıtım üç adımda ilerler ve girişe geçer', (tester) async {
    final h = TestHarness(auth: FakeAuthController());
    await h.pump(tester, location: '/onboarding', screens: {'/onboarding': () => const OnboardingScreen()});

    expect(find.text('Eşyanızı mı kaybettiniz?'), findsOneWidget);
    expect(find.bySemanticsLabel('Sayfa 1 / 3'), findsOneWidget);
    await tester.tap(find.text('Devam'));
    await tester.pumpAndSettle();
    expect(find.text('Bir eşya mı buldunuz?'), findsOneWidget);
    await tester.tap(find.text('Devam'));
    await tester.pumpAndSettle();
    expect(find.text('Eşleşme ve teslim'), findsOneWidget);
    expect(find.bySemanticsLabel('Sayfa 3 / 3'), findsOneWidget);

    expect(h.settings.onboarded, isFalse);
    await tester.tap(find.text('Başlayın'));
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

  testWidgets('kaydırarak da ilerlenir', (tester) async {
    final h = TestHarness(auth: FakeAuthController());
    await h.pump(tester, location: '/onboarding', screens: {'/onboarding': () => const OnboardingScreen()});

    await tester.drag(find.byType(PageView), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(find.text('Bir eşya mı buldunuz?'), findsOneWidget);
  });

  testWidgets('küçük ekranda ve büyük yazıda taşma olmaz', (tester) async {
    final h = TestHarness(auth: FakeAuthController());
    await h.pump(
      tester,
      location: '/onboarding',
      screens: {'/onboarding': () => const OnboardingScreen()},
      size: const Size(320, 568),
      textScale: 1.4,
      theme: AppTheme.dark(),
    );
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Devam'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Başlayın'), findsOneWidget);
  });
}
