import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';

import '../models/item.dart';
import '../remote/photo_codec.dart';

/// Bekleyen bir yerel kayıt için yapılacak iş.
enum PushAction {
  /// İlan sunucuya yazılır (yeni ilan veya güncelleme).
  upsert,

  /// Sunucuya silme işareti yazılır, ardından yerel kayıt kaldırılır.
  deleteRemote,

  /// İlan sunucuya hiç ulaşmamış ya da zaten silinmiş: yalnızca yerelden kaldırılır.
  deleteLocalOnly,

  /// İlan başka bir cihazdan silinmiş: yerel değişiklik atılır, kayıt kaldırılır
  /// ("silme kazanır").
  discardLocal,
}

/// Çakışma kuralı. Yerelde gönderilmemiş değişiklik sunucudakinin üzerine
/// yazar (ilanı yalnızca sahibi düzenleyebilir); tek istisna sunucuda silinmiş
/// ilandır: silinen ilan yeniden canlandırılmaz.
PushAction decidePush(Item local, Item? remote) {
  if (local.isDeleted) {
    if (remote == null || remote.isDeleted) return PushAction.deleteLocalOnly;
    return PushAction.deleteRemote;
  }
  if (remote != null && remote.isDeleted) return PushAction.discardLocal;
  return PushAction.upsert;
}

/// Yerel fotoğraf henüz yüklenmemişse `true`.
bool needsPhotoUpload(Item item, {required bool localFileExists}) =>
    !item.isDeleted &&
    (item.photoUrl == null || item.photoUrl!.isEmpty) &&
    (item.localPhotoPath?.isNotEmpty ?? false) &&
    localFileExists;

/// İlan güncellenince artık kullanılmayan uzak fotoğraf (silinmesi gereken),
/// yoksa `null`.
///
/// Yeni fotoğraf eskisiyle aynı yere yazılır (`items/<id>.jpg` veya
/// `photos/<id>`), bu yüzden yalnızca fotoğraf kaldırıldığında ya da saklama
/// yeri değiştiğinde (Storage ⇄ Firestore) eskisi silinir.
String? orphanedRemotePhoto({required String? oldRef, required String? newRef}) {
  if (oldRef == null || oldRef.isEmpty) return null;
  if (newRef == null || newRef.isEmpty) return oldRef;
  if (oldRef == newRef) return null;
  return InlinePhotoRef.isInline(oldRef) == InlinePhotoRef.isInline(newRef) ? null : oldRef;
}

/// Listedeki en yeni `updatedAt` değeri (artımlı çekimin yeni başlangıcı).
DateTime? latestUpdate(Iterable<Item> items) {
  DateTime? latest;
  for (final item in items) {
    if (latest == null || item.updatedAt.isAfter(latest)) latest = item.updatedAt;
  }
  return latest;
}

const _transientCodes = {
  'unavailable',
  'deadline-exceeded',
  'network-request-failed',
  'aborted',
  'cancelled',
  'internal',
  'unknown',
  'resource-exhausted',
  'retry-limit-exceeded',
};

/// Geçici (ağ/zaman aşımı) hata mı? Geçici hatalarda gönderim turu durdurulur
/// ve artan aralıklarla yeniden denenir.
bool isTransientError(Object e) =>
    e is TimeoutException ||
    e is SocketException ||
    e is HttpException ||
    (e is FirebaseException && _transientCodes.contains(e.code));

/// Hatanın kullanıcıya gösterilecek Türkçe açıklaması.
String syncErrorMessage(Object e) {
  if (e is TimeoutException) {
    return 'Sunucu zamanında yanıt vermedi. Bağlantı düzelince tekrar denenecek.';
  }
  if (e is SocketException || e is HttpException) {
    return 'Sunucuya ulaşılamıyor. Bağlantı düzelince tekrar denenecek.';
  }
  if (e is FileSystemException) return 'Fotoğraf dosyası okunamadı.';
  if (e is FirebaseException) {
    switch (e.code) {
      case 'permission-denied':
      case 'unauthorized':
        return 'Sunucu bu değişikliği reddetti (yetki hatası).';
      case 'unauthenticated':
        return 'Oturumunuzun süresi doldu. Lütfen yeniden giriş yapın.';
      case 'unavailable':
      case 'network-request-failed':
        return 'Sunucuya ulaşılamıyor. Bağlantı düzelince tekrar denenecek.';
      case 'deadline-exceeded':
      case 'retry-limit-exceeded':
        return 'Sunucu zamanında yanıt vermedi. Bağlantı düzelince tekrar denenecek.';
      case 'resource-exhausted':
      case 'quota-exceeded':
        return 'Sunucu kotası doldu. Daha sonra tekrar denenecek.';
      case 'invalid-argument':
      case 'failed-precondition':
        return 'İlan bilgileri sunucu tarafından kabul edilmedi.';
      default:
        return 'Eşitleme başarısız oldu (${e.code}).';
    }
  }
  return 'Eşitleme başarısız oldu.';
}

/// Gönderim turunun özeti (durum şeridinde gösterilir).
String pushFailureMessage({required int failed, required String firstTitle, required Object firstError}) {
  final reason = syncErrorMessage(firstError);
  if (failed <= 1) {
    final title = firstTitle.trim().isEmpty ? 'İlan' : '"${firstTitle.trim()}"';
    return '$title gönderilemedi. $reason';
  }
  return '$failed ilan gönderilemedi. $reason';
}

/// Ağ işlemlerinin zaman aşımları. Firestore'un çevrimdışı kalıcılığı kapalı
/// olduğundan bağlantı yokken yazmalar sonsuza dek bekleyebilir; her uzak
/// işlem bu sürelerle sınırlandırılır.
class SyncTimeouts {
  const SyncTimeouts({
    this.read = const Duration(seconds: 15),
    this.write = const Duration(seconds: 20),
    this.fetch = const Duration(seconds: 30),
    this.upload = const Duration(seconds: 100),
    this.photoDelete = const Duration(seconds: 15),
  });

  final Duration read;
  final Duration write;
  final Duration fetch;
  final Duration upload;
  final Duration photoDelete;
}
