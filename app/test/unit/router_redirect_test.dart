import 'package:bul_getir/core/router/app_router.dart';
import 'package:flutter_test/flutter_test.dart';

String? r({bool ready = true, bool loggedIn = false, bool onboarded = true, required String to}) {
  final uri = Uri.parse(to);
  return AppRouter.resolveRedirect(
    ready: ready,
    loggedIn: loggedIn,
    onboarded: onboarded,
    matchedLocation: uri.path,
    uri: uri,
  );
}

void main() {
  test('oturum durumu belirlenmeden açılış ekranı gösterilir, hedef korunur', () {
    expect(r(ready: false, to: '/lost'), '/splash');
    expect(r(ready: false, to: '/tag/abc'), '/splash?from=%2Ftag%2Fabc');
    expect(r(ready: false, to: '/splash'), isNull);
  });

  test('ilk açılışta tanıtım, sonra giriş', () {
    expect(r(onboarded: false, to: '/lost'), '/onboarding');
    expect(r(onboarded: false, to: '/onboarding'), isNull);
    expect(r(to: '/onboarding'), '/login');
  });

  test('oturum yokken korumalı sayfa girişe yönlenir ve hedef taşınır', () {
    expect(r(to: '/lost'), '/login');
    expect(r(to: '/tag/abc'), '/login?from=%2Ftag%2Fabc');
    expect(r(to: '/splash?from=%2Ftag%2Fabc'), '/login?from=%2Ftag%2Fabc');
    expect(r(to: '/login'), isNull);
    expect(r(to: '/register'), isNull);
  });

  test('girişten sonra hedef sayfaya dönülür', () {
    expect(r(loggedIn: true, to: '/login?from=%2Ftag%2Fabc'), '/tag/abc');
    expect(r(loggedIn: true, to: '/login'), '/lost');
    expect(r(loggedIn: true, to: '/splash'), '/lost');
    expect(r(loggedIn: true, to: '/items/1'), isNull);
  });

  test('güvensiz veya döngüsel hedefler yok sayılır', () {
    expect(r(loggedIn: true, to: '/login?from=https%3A%2F%2Fornek.com'), '/lost');
    expect(r(loggedIn: true, to: '/login?from=%2F%2Fornek.com'), '/lost');
    expect(r(loggedIn: true, to: '/login?from=%2Flogin'), '/lost');
  });
}
