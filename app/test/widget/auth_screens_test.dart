import 'package:bul_getir/core/theme/app_theme.dart';
import 'package:bul_getir/data/repositories/auth_controller.dart';
import 'package:bul_getir/features/auth/forgot_password_screen.dart';
import 'package:bul_getir/features/auth/login_screen.dart';
import 'package:bul_getir/features/auth/register_screen.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'auth_profile_fakes.dart';

/// Alanlar yer tutucu metinleriyle bulunur (yazı girilince de aynı alan).
Finder _field(String placeholder) =>
    find.byWidgetPredicate((w) => w is TextField && w.decoration?.hintText == placeholder);

Future<void> _tapButton(WidgetTester tester, String label) async {
  final button = find.widgetWithText(FilledButton, label);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pump();
}

void main() {
  group('Giriş ekranı', () {
    testWidgets('boş form Türkçe hata gösterir', (tester) async {
      final h = TestHarness(auth: FakeAuthController());
      await h.pump(tester, location: '/login', screens: {'/login': () => const LoginScreen()});

      await _tapButton(tester, 'Giriş yap');

      expect(find.text('E-posta gerekli'), findsOneWidget);
      expect(find.text('Şifre gerekli'), findsOneWidget);
      expect((h.auth as FakeAuthController).calls, isEmpty);
    });

    testWidgets('okul dışı e-posta ve kısa şifre reddedilir', (tester) async {
      final h = TestHarness(auth: FakeAuthController());
      await h.pump(tester, location: '/login', screens: {'/login': () => const LoginScreen()});

      await tester.enterText(_field('Okul e-postası'), 'ayse@gmail.com');
      await tester.enterText(_field('Şifre'), '123');
      await _tapButton(tester, 'Giriş yap');

      expect(find.text('Okul e-postanızı kullanın (…@ogr.iuc.edu.tr)'), findsOneWidget);
      expect(find.text('Şifre en az 6 karakter olmalı'), findsOneWidget);
    });

    testWidgets('giriş hatası formun altında gösterilir', (tester) async {
      final auth = FakeAuthController(failWith: 'E-posta veya şifre hatalı.');
      final h = TestHarness(auth: auth);
      await h.pump(tester, location: '/login', screens: {'/login': () => const LoginScreen()});

      await tester.enterText(_field('Okul e-postası'), 'ayse.yilmaz@ogr.iuc.edu.tr');
      await tester.enterText(_field('Şifre'), 'gizli123');
      await _tapButton(tester, 'Giriş yap');
      expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
      await tester.pumpAndSettle();

      expect(auth.calls, ['signIn:ayse.yilmaz@ogr.iuc.edu.tr']);
      expect(find.text('E-posta veya şifre hatalı.'), findsOneWidget);
    });

    testWidgets('şifre göster/gizle düğmesi çalışır', (tester) async {
      final h = TestHarness(auth: FakeAuthController());
      await h.pump(tester, location: '/login', screens: {'/login': () => const LoginScreen()});

      expect(find.byTooltip('Şifreyi göster'), findsOneWidget);
      await tester.tap(find.byTooltip('Şifreyi göster'));
      await tester.pump();
      expect(find.byTooltip('Şifreyi gizle'), findsOneWidget);
    });

    testWidgets('alan hataları yazdıkça güncellenir', (tester) async {
      final h = TestHarness(auth: FakeAuthController());
      await h.pump(tester, location: '/login', screens: {'/login': () => const LoginScreen()});

      expect(find.text('E-posta gerekli'), findsNothing);
      await _tapButton(tester, 'Giriş yap');
      expect(find.text('E-posta gerekli'), findsOneWidget);

      await tester.enterText(_field('Okul e-postası'), 'ayse.yilmaz@ogr.iuc.edu.tr');
      await tester.pump();
      expect(find.text('E-posta gerekli'), findsNothing);
      expect(find.text('Şifre gerekli'), findsOneWidget);
    });

    for (final dark in [false, true]) {
      testWidgets('küçük ekranda ve büyük yazıda taşma olmaz (${dark ? 'koyu' : 'açık'})', (tester) async {
        final h = TestHarness(auth: FakeAuthController());
        await h.pump(tester,
            location: '/login',
            screens: {'/login': () => const LoginScreen()},
            size: const Size(320, 568),
            textScale: 1.4,
            theme: dark ? AppTheme.dark() : AppTheme.light());
        await _tapButton(tester, 'Giriş yap');
        expect(find.text('E-posta gerekli'), findsOneWidget);
      });
    }

    testWidgets('kayıt ve şifre sıfırlama bağlantıları', (tester) async {
      final h = TestHarness(auth: FakeAuthController());
      await h.pump(tester, location: '/login', screens: {
        '/login': () => const LoginScreen(),
        '/register': () => const RegisterScreen(),
      });

      await tester.tap(find.text('Kayıt olun'));
      await tester.pumpAndSettle();
      expect(_field('Şifre tekrar'), findsOneWidget);
    });

    testWidgets('"Şifremi unuttum" sıfırlama ekranını açar', (tester) async {
      final h = TestHarness(auth: FakeAuthController());
      await h.pump(tester, location: '/login', screens: {
        '/login': () => const LoginScreen(),
        '/forgot-password': () => const ForgotPasswordScreen(),
      });

      await tester.tap(find.text('Şifremi unuttum'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(FilledButton, 'Bağlantı gönder'), findsOneWidget);
    });
  });

  group('Kayıt ekranı', () {
    test('ad soyad doğrulaması', () {
      expect(AuthController.validateName(''), 'Lütfen adınızı girin.');
      expect(AuthController.validateName('Ayşe Yılmaz'), isNull);
      expect(AuthController.validateName('a' * 81), isNotNull);
    });

    testWidgets('boş formda ad ve e-posta hataları gösterilir', (tester) async {
      final auth = FakeAuthController();
      final h = TestHarness(auth: auth);
      await h.pump(tester, location: '/register', screens: {'/register': () => const RegisterScreen()});

      await _tapButton(tester, 'Kayıt ol');
      expect(find.text('Lütfen adınızı girin.'), findsOneWidget);
      expect(find.text('E-posta gerekli'), findsOneWidget);
      expect(find.text('Şifre gerekli'), findsOneWidget);
      expect(auth.calls, isEmpty);
    });

    testWidgets('şifre tekrarı ve gizlilik onayı zorunlu', (tester) async {
      final auth = FakeAuthController();
      final h = TestHarness(auth: auth);
      await h.pump(tester, location: '/register', screens: {'/register': () => const RegisterScreen()});

      await tester.enterText(_field('Ad soyad'), 'Ayşe Yılmaz');
      await tester.enterText(_field('Okul e-postası'), 'ayse.yilmaz@ogr.iuc.edu.tr');
      await tester.enterText(_field('Şifre'), 'gizli123');
      await tester.enterText(_field('Şifre tekrar'), 'gizli124');
      await _tapButton(tester, 'Kayıt ol');

      expect(find.text('Şifreler eşleşmiyor'), findsOneWidget);
      expect(find.text('Devam etmek için onaylamanız gerekiyor'), findsOneWidget);
      expect(auth.calls, isEmpty);

      await tester.enterText(_field('Şifre tekrar'), 'gizli123');
      await tester.pump();
      expect(find.text('Şifreler eşleşmiyor'), findsNothing);
      final consent = find.bySemanticsLabel(RegisterScreen.consentText);
      await tester.ensureVisible(consent);
      await tester.tap(consent);
      await tester.pump();
      expect(find.text('Devam etmek için onaylamanız gerekiyor'), findsNothing);

      await _tapButton(tester, 'Kayıt ol');
      await tester.pumpAndSettle();
      expect(auth.calls, ['register:Ayşe Yılmaz:ayse.yilmaz@ogr.iuc.edu.tr']);
    });

    for (final dark in [false, true]) {
      testWidgets('küçük ekranda ve büyük yazıda taşma olmaz (${dark ? 'koyu' : 'açık'})', (tester) async {
        final h = TestHarness(auth: FakeAuthController(failWith: 'Bu e-posta ile zaten bir hesap var. Giriş yapmayı deneyin.'));
        await h.pump(tester,
            location: '/register',
            screens: {'/register': () => const RegisterScreen()},
            size: const Size(320, 568),
            textScale: 1.4,
            theme: dark ? AppTheme.dark() : AppTheme.light());
        await _tapButton(tester, 'Kayıt ol');
        expect(find.text('Lütfen adınızı girin.'), findsOneWidget);
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000));
        await tester.pumpAndSettle();
        expect(find.text('Giriş yapın'), findsOneWidget);
      });
    }
  });

  group('Şifremi unuttum', () {
    testWidgets('gönderim sonrası onay gösterilir', (tester) async {
      final auth = FakeAuthController();
      final h = TestHarness(auth: auth);
      await h.pump(tester, location: '/forgot-password', screens: {
        '/forgot-password': () => const ForgotPasswordScreen(),
      });

      await tester.enterText(_field('Okul e-postası'), 'ayse.yilmaz@ogr.iuc.edu.tr');
      await _tapButton(tester, 'Bağlantı gönder');
      await tester.pumpAndSettle();

      expect(auth.calls, ['reset:ayse.yilmaz@ogr.iuc.edu.tr']);
      expect(find.text('E-postanızı kontrol edin'), findsOneWidget);

      await tester.tap(find.text('Başka bir adres deneyin'));
      await tester.pumpAndSettle();
      expect(_field('Okul e-postası'), findsOneWidget);
    });

    testWidgets('hata formun altında gösterilir', (tester) async {
      final auth = FakeAuthController(failWith: 'İnternet bağlantısı yok. Bağlantınızı kontrol edin.');
      final h = TestHarness(auth: auth);
      await h.pump(tester, location: '/forgot-password', screens: {
        '/forgot-password': () => const ForgotPasswordScreen(),
      });

      await tester.enterText(_field('Okul e-postası'), 'ayse.yilmaz@ogr.iuc.edu.tr');
      await _tapButton(tester, 'Bağlantı gönder');
      await tester.pumpAndSettle();

      expect(find.text('İnternet bağlantısı yok. Bağlantınızı kontrol edin.'), findsOneWidget);
      expect(find.text('E-postanızı kontrol edin'), findsNothing);
    });

    testWidgets('okul dışı e-posta gönderilmez', (tester) async {
      final auth = FakeAuthController();
      final h = TestHarness(auth: auth);
      await h.pump(tester,
          location: '/forgot-password',
          screens: {'/forgot-password': () => const ForgotPasswordScreen()},
          size: const Size(320, 568),
          textScale: 1.4,
          theme: AppTheme.dark());

      await tester.enterText(_field('Okul e-postası'), 'ayse@gmail.com');
      await _tapButton(tester, 'Bağlantı gönder');
      await tester.pumpAndSettle();

      expect(auth.calls, isEmpty);
      expect(find.text('Okul e-postanızı kullanın (…@ogr.iuc.edu.tr)'), findsOneWidget);
    });
  });
}
