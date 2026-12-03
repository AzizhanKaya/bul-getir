import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/config/app_config.dart';
import '../local/app_database.dart';
import '../models/app_user.dart';

/// Kullanıcıya gösterilebilir kimlik doğrulama hatası.
class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Oturum durumu. Firebase Authentication ile giriş/kayıt yapar,
/// profil bilgisini Firestore `users/{uid}` ve SQLite `users` tablosunda tutar.
class AuthController extends ChangeNotifier {
  AuthController({
    required FirebaseAuth auth,
    required FirebaseFirestore firestore,
    required AppDatabase db,
  })  : _auth = auth,
        _firestore = firestore,
        _db = db;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final AppDatabase _db;

  StreamSubscription<User?>? _sub;
  AppUser? _user;
  bool _ready = false;
  bool _busy = false;

  /// Kayıt sürerken profil belgesini yalnızca [register] yazar; oturum
  /// dinleyicisi e-posta önekiyle eksik profil tamamlamaz.
  bool _registering = false;

  AppUser? get user => _user;
  bool get isLoggedIn => _user != null;

  /// İlk oturum durumu belirlendi mi (açılış ekranı bunu bekler).
  bool get isReady => _ready;
  bool get isBusy => _busy;

  /// Oturum açan kullanıcının id'si; oturum yoksa boş metin.
  String get uid => _user?.id ?? '';

  bool get emailVerified => _auth.currentUser?.emailVerified ?? false;

  Future<void> init() async {
    // Çevrimdışı açılış: önce SQLite'taki kullanıcıyı yükle.
    final current = _auth.currentUser;
    if (current != null) {
      final rows = await _db.db.query(Tables.users, where: 'id = ?', whereArgs: [current.uid], limit: 1);
      _user = rows.isNotEmpty ? AppUser.fromDb(rows.first) : _fromFirebase(current);
    }
    _ready = true;
    notifyListeners();
    _sub = _auth.authStateChanges().listen(_onAuthChanged);
  }

  Future<void> _onAuthChanged(User? fbUser) async {
    if (fbUser == null) {
      if (_user != null) {
        _user = null;
        notifyListeners();
      }
      return;
    }
    if (_user?.id == fbUser.uid) {
      unawaited(_refreshProfile(fbUser));
      return;
    }
    _user = _fromFirebase(fbUser);
    await _cacheUser(_user!);
    notifyListeners();
    unawaited(_refreshProfile(fbUser));
  }

  AppUser _fromFirebase(User u) => AppUser(
        id: u.uid,
        name: (u.displayName?.trim().isNotEmpty ?? false) ? u.displayName!.trim() : (u.email ?? '').split('@').first,
        email: u.email ?? '',
        photoUrl: u.photoURL,
      );

  /// Firestore'daki profil (ad değişmiş olabilir) yerel önbelleğe alınır.
  /// Profil belgesi yoksa (eski hesap) yalnızca hâlâ yoksa oluşturulur; kayıt
  /// sırasında [register]'ın yazdığı asıl adın üzerine yazılmasın diye.
  Future<void> _refreshProfile(User fbUser) async {
    try {
      final snap = await _firestore.collection('users').doc(fbUser.uid).get();
      if (snap.exists && snap.data() != null) {
        final remote = AppUser.fromFirestore(snap.data()!);
        if (_user?.id == remote.id && (remote.name != _user?.name)) {
          _user = remote;
          await _cacheUser(remote);
          notifyListeners();
        }
      } else if (_user?.id == fbUser.uid && !_registering) {
        final ref = _firestore.collection('users').doc(fbUser.uid);
        final data = _user!.toFirestore();
        await _firestore.runTransaction((tx) async {
          final current = await tx.get(ref);
          if (!current.exists) tx.set(ref, data);
        });
      }
    } catch (e) {
      debugPrint('Profil yenilenemedi: $e');
    }
  }

  Future<void> _cacheUser(AppUser u) async {
    await _db.db.insert(Tables.users, u.toDb(), conflictAlgorithm: ConflictAlgorithm.replace);
    _db.notify({Tables.users});
  }

  // --------------------------------------------------------------- İşlemler

  static String? validateSchoolEmail(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'E-posta gerekli';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) return 'Geçerli bir e-posta girin';
    if (!AppConfig.schoolEmailPattern.hasMatch(v)) {
      return 'Okul e-postanızı kullanın (…@ogr.iuc.edu.tr)';
    }
    return null;
  }

  /// Ad uzunluğu sınırı (Firestore kurallarındaki `users.name` ile aynı).
  static const int maxNameLength = 80;

  /// Kayıt ve ad değiştirmede ad doğrulaması: boş olamaz, en çok [maxNameLength] karakter.
  static String? validateName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Lütfen adınızı girin.';
    if (v.length > maxNameLength) return 'Adınız en fazla $maxNameLength karakter olabilir.';
    return null;
  }

  static String? validatePassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Şifre gerekli';
    if (v.length < 6) return 'Şifre en az 6 karakter olmalı';
    return null;
  }

  Future<void> signIn({required String email, required String password}) =>
      _run(() async {
        await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
      });

  Future<void> register({required String name, required String email, required String password}) =>
      _run(() async {
        final nameError = validateName(name);
        if (nameError != null) throw AuthFailure(nameError);
        final emailError = validateSchoolEmail(email);
        if (emailError != null) throw AuthFailure(emailError);
        final User fbUser;
        _registering = true;
        try {
          final cred = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
          fbUser = cred.user!;
          await fbUser.updateDisplayName(name.trim());
          final profile = AppUser(id: fbUser.uid, name: name.trim(), email: email.trim(), createdAt: DateTime.now());
          await _firestore.collection('users').doc(fbUser.uid).set(profile.toFirestore());
          _user = profile;
          await _cacheUser(profile);
          notifyListeners();
        } finally {
          _registering = false;
        }
        try {
          await fbUser.sendEmailVerification();
        } catch (_) {
          // Doğrulama e-postası gönderilemezse kayıt yine tamamlanır.
        }
      });

  Future<void> sendPasswordReset(String email) =>
      _run(() => _auth.sendPasswordResetEmail(email: email.trim()));

  Future<void> updateName(String name) => _run(() async {
        final nameError = validateName(name);
        if (nameError != null) throw AuthFailure(nameError);
        final u = _user;
        if (u == null) return;
        final trimmed = name.trim();
        await _auth.currentUser?.updateDisplayName(trimmed);
        _user = u.copyWith(name: trimmed);
        await _cacheUser(_user!);
        notifyListeners();
        await _firestore.collection('users').doc(u.id).set({'name': trimmed}, SetOptions(merge: true));
      });

  /// Çıkıştan hemen önce, kimlik hâlâ geçerliyken beklenen iş (ör. bu
  /// cihazın FCM jetonunu kullanıcı belgesinden çıkarmak; `AppServices`
  /// bağlar). En çok [beforeSignOutTimeout] beklenir; çevrimdışıyken de
  /// çıkış yapılabilsin diye hata veya gecikme çıkışı engellemez.
  Future<void> Function()? beforeSignOut;

  static const Duration beforeSignOutTimeout = Duration(seconds: 4);

  /// Oturumu kapatır. Kullanıcıya ait yerel veriler `AppServices` tarafından temizlenir.
  Future<void> signOut() async {
    final hook = beforeSignOut;
    if (hook != null) {
      try {
        await hook().timeout(beforeSignOutTimeout);
      } catch (e) {
        debugPrint('Çıkış öncesi işlem tamamlanamadı: $e');
      }
    }
    await _auth.signOut();
    _user = null;
    notifyListeners();
  }

  Future<void> _run(Future<void> Function() action) async {
    _busy = true;
    notifyListeners();
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(messageFor(e));
    } on AuthFailure {
      rethrow;
    } catch (e) {
      throw AuthFailure('Beklenmeyen bir hata oluştu: $e');
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Firebase hata kodlarını Türkçe mesaja çevirir.
  static String messageFor(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'E-posta adresi geçersiz.';
      case 'user-disabled':
        return 'Bu hesap devre dışı bırakılmış.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'INVALID_LOGIN_CREDENTIALS':
        return 'E-posta veya şifre hatalı.';
      case 'email-already-in-use':
        return 'Bu e-posta ile zaten bir hesap var. Giriş yapmayı deneyin.';
      case 'weak-password':
        return 'Şifre çok zayıf. En az 6 karakter kullanın.';
      case 'too-many-requests':
        return 'Çok fazla deneme yapıldı. Biraz sonra tekrar deneyin.';
      case 'network-request-failed':
        return 'İnternet bağlantısı yok. Bağlantınızı kontrol edin.';
      case 'operation-not-allowed':
        return 'E-posta ile giriş Firebase projesinde etkin değil.';
      default:
        return e.message ?? 'Giriş yapılamadı (${e.code}).';
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
