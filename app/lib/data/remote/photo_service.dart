import 'dart:typed_data';

/// İlan fotoğraflarını uzak sunucuya yükler ve geri okur.
///
/// İki saklama yolu vardır:
/// * Cloud Storage (`items/<itemId>.jpg`) → `https://...` indirme adresi döner.
/// * Firestore satır içi (`photos/<itemId>` belgesinde base64) →
///   `firestore://photos/<itemId>` döner. Spark planında Storage
///   kullanılamadığında otomatik olarak buna düşülür.
abstract class PhotoService {
  /// [file] baytlarını yükler, `Item.photoUrl` alanına yazılacak adresi döndürür.
  Future<String> upload({required Uint8List bytes, required String itemId});

  /// `firestore://...` adresli fotoğrafın baytlarını getirir. Diğer adresler için `null`.
  Future<Uint8List?> loadInline(String ref);

  /// İlana ait uzak fotoğrafı siler (ilan silinince).
  Future<void> delete(String? ref);
}
