import 'package:bul_getir/core/theme/app_theme.dart';
import 'package:bul_getir/features/profile/settings_screen.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoAlertDialog, CupertinoDialogAction, CupertinoSwitch, CupertinoTextField;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'auth_profile_fakes.dart';

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  Future<TestHarness> open(WidgetTester tester, {FakeAuthController? auth, bool dark = false}) async {
    final h = TestHarness(auth: auth ?? FakeAuthController(user: testUser));
    await h.pump(
      tester,
      location: '/settings',
      screens: {'/settings': () => const SettingsScreen()},
      theme: dark ? AppTheme.dark() : AppTheme.light(),
    );
    return h;
  }

  testWidgets('tema ve bildirim tercihleri kaydedilir', (tester) async {
    final h = await open(tester, dark: true);

    // Varsayılan görünüm açık.
    expect(h.settings.themeMode, ThemeMode.light);
    await _tapVisible(tester, find.text('Koyu'));
    expect(h.settings.themeMode, ThemeMode.dark);
    await _tapVisible(tester, find.text('Sistem'));
    expect(h.settings.themeMode, ThemeMode.system);

    expect(h.settings.notifyMatches, isTrue);
    expect(h.settings.notifyMessages, isTrue);
    await _tapVisible(tester, find.byType(CupertinoSwitch).first);
    expect(h.settings.notifyMatches, isFalse);
    await _tapVisible(tester, find.byType(CupertinoSwitch).last);
    expect(h.settings.notifyMessages, isFalse);
  });

  testWidgets('hesap bilgileri ve sürüm gösterilir', (tester) async {
    await open(tester);
    expect(find.text('Ayşe Yılmaz'), findsOneWidget);
    expect(find.text('ayse.yilmaz@ogr.iuc.edu.tr'), findsOneWidget);
    await tester.scrollUntilVisible(find.text(SettingsScreen.appVersion), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text(SettingsScreen.appVersion), findsOneWidget);
  });

  testWidgets('doğrulanmamış e-posta için uyarı gösterilir', (tester) async {
    await open(tester);
    expect(find.textContaining('henüz doğrulanmadı'), findsOneWidget);
  });

  testWidgets('doğrulanmış hesapta uyarı yok', (tester) async {
    await open(tester, auth: FakeAuthController(user: testUser, verified: true));
    expect(find.textContaining('henüz doğrulanmadı'), findsNothing);
  });

  testWidgets('ad soyad düzenlenir', (tester) async {
    final auth = FakeAuthController(user: testUser);
    await open(tester, auth: auth);

    await _tapVisible(tester, find.text('Ad soyad').first);
    expect(find.byType(CupertinoAlertDialog), findsOneWidget);
    await tester.enterText(find.byType(CupertinoTextField), 'Ayşe Kaya');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    expect(auth.calls, ['updateName:Ayşe Kaya']);
    expect(find.byType(CupertinoAlertDialog), findsNothing);
    expect(find.text('Ayşe Kaya'), findsOneWidget);
    expect(find.text('Adınız güncellendi'), findsOneWidget);
  });

  testWidgets('boş ad kaydedilmez', (tester) async {
    final auth = FakeAuthController(user: testUser);
    await open(tester, auth: auth);

    await _tapVisible(tester, find.text('Ad soyad').first);
    await tester.enterText(find.byType(CupertinoTextField), '   ');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    expect(auth.calls, isEmpty);
    expect(find.text('Lütfen adınızı girin.'), findsOneWidget);
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoAlertDialog), findsNothing);
  });

  testWidgets('ad soyad kaydedilemezse pencerede hata gösterilir', (tester) async {
    final auth = FakeAuthController(user: testUser, failWith: 'İnternet bağlantısı yok.');
    await open(tester, auth: auth);

    await _tapVisible(tester, find.text('Ad soyad').first);
    await tester.enterText(find.byType(CupertinoTextField), 'Ayşe Kaya');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    expect(find.text('İnternet bağlantısı yok.'), findsOneWidget);
    expect(find.byType(CupertinoAlertDialog), findsOneWidget);
  });

  testWidgets('çıkış onay penceresinden sonra yapılır', (tester) async {
    final auth = FakeAuthController(user: testUser);
    await open(tester, auth: auth);

    await _tapVisible(tester, find.text('Çıkış yap'));
    expect(find.text('Çıkış yapılsın mı?'), findsOneWidget);
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(auth.calls, isEmpty);

    await _tapVisible(tester, find.text('Çıkış yap'));
    await tester.tap(find.widgetWithText(CupertinoDialogAction, 'Çıkış yap'));
    await tester.pumpAndSettle();
    expect(auth.calls, ['signOut']);
  });

  testWidgets('GitHub bağlantısı kopyalanır', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String?;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await open(tester);
    await _tapVisible(tester, find.text('GitHub'));
    expect(copied, SettingsScreen.githubUrl);
    expect(find.text('GitHub bağlantısı kopyalandı'), findsOneWidget);
  });

  for (final dark in [false, true]) {
    testWidgets('küçük ekranda ve büyük yazıda taşma olmaz (${dark ? 'koyu' : 'açık'})', (tester) async {
      final h = TestHarness(auth: FakeAuthController(user: testUser));
      await h.pump(tester,
          location: '/settings',
          screens: {'/settings': () => const SettingsScreen()},
          size: const Size(320, 568),
          textScale: 1.4,
          theme: dark ? AppTheme.dark() : AppTheme.light());
      await _tapVisible(tester, find.text('Ad soyad').first);
      expect(find.byType(CupertinoAlertDialog), findsOneWidget);
      await tester.tap(find.text('Vazgeç'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Çıkış yap'), 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      expect(find.text('Çıkış yap'), findsOneWidget);
    });
  }
}
