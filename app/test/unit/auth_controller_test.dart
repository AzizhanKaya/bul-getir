import 'package:bul_getir/data/repositories/auth_controller.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_env.dart';

class _RecordingAuth extends FakeAuth {
  _RecordingAuth(this.log, User user) : super(user);
  final List<String> log;

  @override
  Future<void> signOut() async => log.add('signOut');
}

void main() {
  group('çıkış', () {
    Future<(AuthController, List<String>)> signedIn() async {
      final env = await TestEnv.create();
      addTearDown(env.dispose);
      final log = <String>[];
      final auth = AuthController(
          auth: _RecordingAuth(log, FakeUser('u1', 'Ayşe Yılmaz')), firestore: FakeFirestore(), db: env.db);
      await auth.init();
      return (auth, log);
    }

    test('çıkış öncesi işlem Firebase çıkışından önce beklenir', () async {
      final (auth, log) = await signedIn();
      auth.beforeSignOut = () async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        log.add('jeton');
      };
      await auth.signOut();
      expect(log, ['jeton', 'signOut']);
      expect(auth.isLoggedIn, isFalse);
    });

    test('çıkış öncesi işlem hata verse de çıkış yapılır', () async {
      final (auth, log) = await signedIn();
      auth.beforeSignOut = () async => throw StateError('çevrimdışı');
      await auth.signOut();
      expect(log, ['signOut']);
      expect(auth.isLoggedIn, isFalse);
    });
  });

  group('ad doğrulaması', () {
    test('boş ve 80 karakterden uzun ad reddedilir', () {
      expect(AuthController.validateName('  '), isNotNull);
      expect(AuthController.validateName(null), isNotNull);
      expect(AuthController.validateName('x' * 81), contains('80'));
      expect(AuthController.validateName(' ${'x' * 80} '), isNull);
      expect(AuthController.validateName('Ayşe Yılmaz'), isNull);
    });

    test('kayıt, geçersiz adla hesap oluşturmadan durur', () async {
      final env = await TestEnv.create(uid: null);
      addTearDown(env.dispose);
      // Sahte FirebaseAuth hesap oluşturamaz; doğrulama önce çalışmazsa
      // "Beklenmeyen bir hata" mesajı gelirdi.
      await expectLater(
        env.auth.register(name: 'x' * 81, email: 'ayse@ogr.iuc.edu.tr', password: 'gizli123'),
        throwsA(isA<AuthFailure>().having((e) => e.message, 'message', contains('80'))),
      );
      await expectLater(
        env.auth.register(name: '   ', email: 'ayse@ogr.iuc.edu.tr', password: 'gizli123'),
        throwsA(isA<AuthFailure>().having((e) => e.message, 'message', AuthController.validateName(''))),
      );
    });

    test('ad değiştirme, geçersiz adı yazmaz', () async {
      final env = await TestEnv.create();
      addTearDown(env.dispose);
      await expectLater(env.auth.updateName('x' * 81), throwsA(isA<AuthFailure>()));
      await expectLater(env.auth.updateName(''), throwsA(isA<AuthFailure>()));
      expect(env.auth.user?.name, 'Ayşe Yılmaz');
    });
  });
}
