import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'auth_controller.dart';

/// Şikâyet nedeni. `value` Firestore'a yazılır.
enum ReportReason {
  inappropriate('inappropriate', 'Uygunsuz içerik'),
  fake('fake', 'Sahte ilan'),
  personalInfo('personal_info', 'Kişisel bilgi paylaşımı'),
  other('other', 'Diğer');

  const ReportReason(this.value, this.label);
  final String value;
  final String label;
}

/// Kullanıcıya gösterilebilir şikâyet hatası.
class ReportException implements Exception {
  const ReportException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Uygunsuz / sahte ilan şikâyetleri.
///
/// Firestore: `reports/{itemId}_{reporterId}` →
/// `{id, itemId, reporterId, reason, note, createdAt}`. Belge kimliği
/// ilan + kullanıcıdan üretildiği için aynı kişi aynı ilanı bir kez
/// şikâyet etmiş olur; tekrar gönderirse kaydı güncellenir.
class ReportRepository {
  ReportRepository({
    required FirebaseFirestore firestore,
    required AuthController auth,
    Duration timeout = const Duration(seconds: 12),
  })  : _firestore = firestore,
        _auth = auth,
        _timeout = timeout;

  final FirebaseFirestore _firestore;
  final AuthController _auth;
  final Duration _timeout;

  static const String collection = 'reports';
  static const int noteMax = 300;

  static String idFor(String itemId, String reporterId) => '${itemId}_$reporterId';

  Future<void> reportItem({required String itemId, required String reason, String note = ''}) async {
    final uid = _auth.uid;
    if (uid.isEmpty) throw const ReportException('Şikâyet etmek için giriş yapın.');
    final trimmed = note.trim();
    final id = idFor(itemId, uid);
    try {
      await _firestore.collection(collection).doc(id).set({
        'id': id,
        'itemId': itemId,
        'reporterId': uid,
        'reason': reason,
        'note': trimmed.length > noteMax ? trimmed.substring(0, noteMax) : trimmed,
        'createdAt': FieldValue.serverTimestamp(),
      }).timeout(_timeout);
    } on TimeoutException {
      throw const ReportException('Şikâyet gönderilemedi. İnternet bağlantınızı kontrol edin.');
    } on FirebaseException catch (e) {
      throw ReportException(e.code == 'permission-denied'
          ? 'Şikâyet gönderme izniniz yok.'
          : 'Şikâyet gönderilemedi. Tekrar deneyin.');
    }
  }
}
