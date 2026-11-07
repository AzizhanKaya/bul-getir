import 'package:bul_getir/core/theme/app_theme.dart';
import 'package:bul_getir/features/profile/settings_screen.dart';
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

    expect(h.settings.themeMode, ThemeMode.system);
    await _tapVisible(tester, find.text('Koyu'));
    expect(h.settings.themeMode, ThemeMode.dark);

    expect(h.settings.notifyMatches, isTrue);
    await _tapVisible(tester, find.text('Eşleşme bildirimleri'));
    expect(h.settings.notifyMatches, isFalse);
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

    await _tapVisible(tester, find.text('Ad soyad'));
    await tester.enterText(find.byType(TextFormField), 'Ayşe Kaya');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    expect(auth.calls, ['updateName:Ayşe Kaya']);
    expect(find.text('Ayşe Kaya'), findsOneWidget);
    expect(find.text('Adın güncellendi'), findsOneWidget);
  });

  testWidgets('ad soyad kaydedilemezse pencerede hata gösterilir', (tester) async {
    final auth = FakeAuthController(user: testUser, failWith: 'İnternet bağlantısı yok.');
    await open(tester, auth: auth);

    await _tapVisible(tester, find.text('Ad soyad'));
    await tester.enterText(find.byType(TextFormField), 'Ayşe Kaya');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    expect(find.text('İnternet bağlantısı yok.'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('çıkış onay penceresinden sonra yapılır', (tester) async {
    final auth = FakeAuthController(user: testUser);
    await open(tester, auth: auth);

    await _tapVisible(tester, find.byIcon(Icons.logout_rounded));
    expect(find.text('Çıkış yapılsın mı?'), findsOneWidget);
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(auth.calls, isEmpty);

    await _tapVisible(tester, find.byIcon(Icons.logout_rounded));
    await tester.tap(find.widgetWithText(TextButton, 'Çıkış yap'));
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

  testWidgets('küçük ekranda ve büyük yazıda taşma olmaz', (tester) async {
    final h = TestHarness(auth: FakeAuthController(user: testUser));
    await h.pump(tester,
        location: '/settings',
        screens: {'/settings': () => const SettingsScreen()},
        size: const Size(320, 568),
        textScale: 1.4);
    await tester.scrollUntilVisible(find.byIcon(Icons.logout_rounded), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
  });
}
