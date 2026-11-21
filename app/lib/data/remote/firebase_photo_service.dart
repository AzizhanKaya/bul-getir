import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import '../../core/config/app_config.dart';
import 'photo_codec.dart';
import 'photo_service.dart';

/// Cloud Storage + Firestore satır içi yedekli fotoğraf servisi.
///
/// 1. `AppConfig.useCloudStorage` açıksa fotoğraf küçültülüp
///    `items/<itemId>.jpg` yoluna yüklenir ve indirme adresi döner.
/// 2. Storage kapalıysa veya yükleme başarısız olursa (Spark planında kova
///    yok, yetki hatası, zaman aşımı) fotoğraf daha da küçültülüp base64
///    olarak `photos/<itemId>` belgesine yazılır ve
///    `firestore://photos/<itemId>?v=<sürüm>` döner.
///
/// Her iki yolda da fotoğraf yeniden kodlanır (EXIF/GPS silinir).
class FirebasePhotoService implements PhotoService {
  FirebasePhotoService({
    required FirebaseStorage storage,
    required FirebaseFirestore firestore,
    String? Function()? currentUid,
  })  : _storage = storage,
        _firestore = firestore,
        _currentUid = currentUid ?? (() => FirebaseAuth.instance.currentUser?.uid) {
    // Varsayılan yeniden deneme süreleri (10 dk / 2 dk) çevrimdışıyken
    // eşitlemeyi çok uzun bekletir.
    try {
      _storage.setMaxUploadRetryTime(storageTimeout);
      _storage.setMaxOperationRetryTime(const Duration(seconds: 20));
    } catch (e) {
      debugPrint('Storage ayarlanamadı: $e');
    }
  }

  final FirebaseStorage _storage;
  final FirebaseFirestore _firestore;
  final String? Function() _currentUid;

  static const String collection = 'photos';
  static const Duration storageTimeout = Duration(seconds: 40);
  static const Duration firestoreTimeout = Duration(seconds: 30);

  /// Satır içi fotoğrafın en büyük JPEG boyutu. Base64 karşılığı ≈ 600 KB,
  /// Firestore'un 1 MiB belge sınırının rahatça altında kalır.
  static const int inlineMaxBytes = 450 * 1024;

  /// Storage'a yüklenecek fotoğrafın en büyük boyutu (kurallar 5 MB'a izin verir).
  static const int storageMaxBytes = 2 * 1024 * 1024;

  /// Storage kalıcı olarak kullanılamıyorsa (kova yok vb.) oturum boyunca
  /// tekrar denenmez.
  bool _storageUnavailable = false;

  static const _permanentStorageErrors = {
    'bucket-not-found',
    'project-not-found',
    'unauthorized',
    'unauthenticated',
    'quota-exceeded',
    'no-default-bucket',
  };

  @override
  Future<String> upload({required Uint8List bytes, required String itemId}) async {
    if (AppConfig.useCloudStorage && !_storageUnavailable) {
      try {
        return await _uploadToStorage(bytes, itemId);
      } on FormatException {
        rethrow;
      } catch (e) {
        if (e is FirebaseException && _permanentStorageErrors.contains(e.code)) {
          _storageUnavailable = true;
        }
        debugPrint('Cloud Storage yüklemesi başarısız, Firestore\'a yazılıyor: $e');
      }
    }
    return _uploadInline(bytes, itemId);
  }

  Future<String> _uploadToStorage(Uint8List bytes, String itemId) async {
    final encoded = await PhotoCodec.shrinkInBackground(
      bytes,
      maxSide: AppConfig.photoMaxWidth.round(),
      quality: AppConfig.photoQuality,
      maxBytes: storageMaxBytes,
    );
    final ref = _storage.ref('items/$itemId.jpg');
    final task = ref.putData(
      encoded.bytes,
      SettableMetadata(
        contentType: 'image/jpeg',
        cacheControl: 'public, max-age=604800',
        customMetadata: {
          'ownerId': _currentUid() ?? '',
          'itemId': itemId,
          'width': '${encoded.width}',
          'height': '${encoded.height}',
        },
      ),
    );
    try {
      await task.timeout(storageTimeout);
    } on TimeoutException {
      unawaited(task.cancel().then((_) {}, onError: (_) {}));
      rethrow;
    }
    return ref.getDownloadURL().timeout(firestoreTimeout);
  }

  Future<String> _uploadInline(Uint8List bytes, String itemId) async {
    final uid = _currentUid();
    if (uid == null) throw StateError('Fotoğraf yüklemek için oturum gerekli');
    final encoded = await PhotoCodec.shrinkInBackground(
      bytes,
      maxSide: AppConfig.inlinePhotoMaxWidth.round(),
      quality: AppConfig.inlinePhotoQuality,
      maxBytes: inlineMaxBytes,
    );
    await _firestore.collection(collection).doc(itemId).set({
      'data': base64Encode(encoded.bytes),
      'contentType': 'image/jpeg',
      'width': encoded.width,
      'height': encoded.height,
      'ownerId': uid,
      'createdAt': FieldValue.serverTimestamp(),
    }).timeout(firestoreTimeout);
    return InlinePhotoRef.build(itemId, version: DateTime.now().millisecondsSinceEpoch);
  }

  @override
  Future<Uint8List?> loadInline(String ref) async {
    final id = InlinePhotoRef.docId(ref);
    if (id == null) return null;
    try {
      final snap = await _firestore.collection(collection).doc(id).get().timeout(firestoreTimeout);
      final data = snap.data()?['data'];
      if (data is! String || data.isEmpty) return null;
      return base64Decode(data);
    } catch (e) {
      debugPrint('Satır içi fotoğraf okunamadı ($ref): $e');
      return null;
    }
  }

  @override
  Future<void> delete(String? ref) async {
    if (ref == null || ref.isEmpty) return;
    try {
      final inlineId = InlinePhotoRef.docId(ref);
      if (inlineId != null) {
        await _firestore.collection(collection).doc(inlineId).delete().timeout(firestoreTimeout);
      } else if (ref.startsWith('http') || ref.startsWith('gs://')) {
        await _storage.refFromURL(ref).delete().timeout(firestoreTimeout);
      }
    } catch (e) {
      // En iyi çaba: fotoğraf zaten silinmiş veya erişilemiyor olabilir.
      debugPrint('Uzak fotoğraf silinemedi ($ref): $e');
    }
  }
}
