import 'package:bul_getir/features/auth/forgot_password_screen.dart';
import 'package:bul_getir/features/auth/login_screen.dart';
import 'package:bul_getir/features/auth/register_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'auth_profile_fakes.dart';

Finder _field(String label) => find.widgetWithText(TextFormField, label);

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

    testWidgets('giriş hatası kutuda gösterilir', (tester) async {
      final auth = FakeAuthController(failWith: 'E-posta veya şifre hatalı.');
      final h = TestHarness(auth: auth);
      await h.pump(tester, location: '/login', screens: {'/login': () => const LoginScreen()});

      await tester.enterText(_field('Okul e-postası'), 'ayse.yilmaz@ogr.iuc.edu.tr');
      await tester.enterText(_field('Şifre'), 'gizli123');
      await _tapButton(tester, 'Giriş yap');
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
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

    testWidgets('küçük ekranda ve büyük yazıda taşma olmaz', (tester) async {
      final h = TestHarness(auth: FakeAuthController());
      await h.pump(tester,
          location: '/login',
          screens: {'/login': () => const LoginScreen()},
          size: const Size(320, 568),
          textScale: 1.4);
      await _tapButton(tester, 'Giriş yap');
      expect(find.text('E-posta gerekli'), findsOneWidget);
      });

    testWidgets('kayıt ve şifre sıfırlama bağlantıları', (tester) async {
      final h = TestHarness(auth: FakeAuthController());
      await h.pump(tester, location: '/login', screens: {
        '/login': () => const LoginScreen(),
        '/register': () => const RegisterScreen(),
      });

      await tester.tap(find.text('Kayıt ol'));
      await tester.pumpAndSettle();
      expect(find.text('Şifre tekrar'), findsOneWidget);
    });
  });

  group('Kayıt ekranı', () {
    test('ad soyad doğrulaması', () {
      expect(RegisterScreen.validateName(''), 'Ad soyad gerekli');
      expect(RegisterScreen.validateName('Al'), 'Adını ve soyadını yaz');
      expect(RegisterScreen.validateName('Ayşe Yılmaz'), isNull);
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
      expect(find.text('Devam etmek için onaylaman gerekiyor'), findsOneWidget);
      expect(auth.calls, isEmpty);

      await tester.enterText(_field('Şifre tekrar'), 'gizli123');
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      expect(find.text('Devam etmek için onaylaman gerekiyor'), findsNothing);

      await _tapButton(tester, 'Kayıt ol');
      await tester.pumpAndSettle();
      expect(auth.calls, ['register:Ayşe Yılmaz:ayse.yilmaz@ogr.iuc.edu.tr']);
    });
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
      expect(find.text('E-postanı kontrol et'), findsOneWidget);
    });

    testWidgets('hata kutuda gösterilir', (tester) async {
      final auth = FakeAuthController(failWith: 'İnternet bağlantısı yok. Bağlantınızı kontrol edin.');
      final h = TestHarness(auth: auth);
      await h.pump(tester, location: '/forgot-password', screens: {
        '/forgot-password': () => const ForgotPasswordScreen(),
      });

      await tester.enterText(_field('Okul e-postası'), 'ayse.yilmaz@ogr.iuc.edu.tr');
      await _tapButton(tester, 'Bağlantı gönder');
      await tester.pumpAndSettle();

      expect(find.text('İnternet bağlantısı yok. Bağlantınızı kontrol edin.'), findsOneWidget);
      expect(find.text('E-postanı kontrol et'), findsNothing);
    });
  });
}
