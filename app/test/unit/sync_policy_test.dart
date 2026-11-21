import 'dart:async';

import 'package:bul_getir/data/models/item.dart';
import 'package:bul_getir/data/sync/sync_policy.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';

Item _item({bool deleted = false, String? photoUrl, String? localPhoto, DateTime? updatedAt}) {
  final d = DateTime(2026, 12, 10);
  return Item(
    id: 'a',
    type: ItemType.lost,
    title: 'Kulaklık',
    category: 'electronics',
    eventDate: d,
    ownerId: 'u1',
    createdAt: d,
    updatedAt: updatedAt ?? d,
    isDeleted: deleted,
    photoUrl: photoUrl,
    localPhotoPath: localPhoto,
  );
}

FirebaseException _fb(String code) => FirebaseException(plugin: 'cloud_firestore', code: code);

void main() {
  group('decidePush', () {
    test('yeni veya güncellenen ilan sunucuya yazılır', () {
      expect(decidePush(_item(), null), PushAction.upsert);
      expect(decidePush(_item(), _item()), PushAction.upsert);
    });

    test('silinen ilan sunucuda varsa silme işareti yazılır', () {
      expect(decidePush(_item(deleted: true), _item()), PushAction.deleteRemote);
    });

    test('sunucuya hiç gitmemiş veya zaten silinmiş ilan yalnızca yerelden kalkar', () {
      expect(decidePush(_item(deleted: true), null), PushAction.deleteLocalOnly);
      expect(decidePush(_item(deleted: true), _item(deleted: true)), PushAction.deleteLocalOnly);
    });

    test('başka cihazdan silinen ilan yeniden canlandırılmaz', () {
      expect(decidePush(_item(), _item(deleted: true)), PushAction.discardLocal);
    });
  });

  group('needsPhotoUpload', () {
    test('yerel dosya var, uzak adres yoksa yüklenir', () {
      expect(needsPhotoUpload(_item(localPhoto: 'photos/a.jpg'), localFileExists: true), isTrue);
    });

    test('zaten yüklenmişse, dosya yoksa veya ilan silindiyse yüklenmez', () {
      expect(needsPhotoUpload(_item(localPhoto: 'photos/a.jpg', photoUrl: 'https://x'), localFileExists: true),
          isFalse);
      expect(needsPhotoUpload(_item(localPhoto: 'photos/a.jpg'), localFileExists: false), isFalse);
      expect(needsPhotoUpload(_item(), localFileExists: true), isFalse);
      expect(needsPhotoUpload(_item(localPhoto: 'photos/a.jpg', deleted: true), localFileExists: true), isFalse);
    });
  });

  group('orphanedRemotePhoto', () {
    const storageOld = 'https://firebasestorage.googleapis.com/v0/b/x/o/items%2Fa.jpg?token=1';
    const storageNew = 'https://firebasestorage.googleapis.com/v0/b/x/o/items%2Fa.jpg?token=2';
    const inlineOld = 'firestore://photos/a?v=1';
    const inlineNew = 'firestore://photos/a?v=2';

    test('fotoğraf kaldırıldıysa eskisi silinir', () {
      expect(orphanedRemotePhoto(oldRef: storageOld, newRef: null), storageOld);
      expect(orphanedRemotePhoto(oldRef: inlineOld, newRef: ''), inlineOld);
    });

    test('aynı yere yeniden yüklendiyse silinmez (yeni fotoğrafı silmemek için)', () {
      expect(orphanedRemotePhoto(oldRef: storageOld, newRef: storageNew), isNull);
      expect(orphanedRemotePhoto(oldRef: inlineOld, newRef: inlineNew), isNull);
      expect(orphanedRemotePhoto(oldRef: inlineOld, newRef: inlineOld), isNull);
    });

    test('saklama yeri değiştiyse eskisi silinir', () {
      expect(orphanedRemotePhoto(oldRef: storageOld, newRef: inlineNew), storageOld);
      expect(orphanedRemotePhoto(oldRef: inlineOld, newRef: storageNew), inlineOld);
    });

    test('önceden fotoğraf yoksa silinecek bir şey yok', () {
      expect(orphanedRemotePhoto(oldRef: null, newRef: storageNew), isNull);
    });
  });

  test('latestUpdate en yeni updatedAt değerini bulur', () {
    final a = _item(updatedAt: DateTime(2026, 12, 1));
    final b = _item(updatedAt: DateTime(2026, 12, 3));
    final c = _item(updatedAt: DateTime(2026, 12, 2));
    expect(latestUpdate([a, b, c]), DateTime(2026, 12, 3));
    expect(latestUpdate(const []), isNull);
  });

  group('hata sınıflandırma', () {
    test('ağ ve zaman aşımı hataları geçicidir', () {
      expect(isTransientError(TimeoutException('x')), isTrue);
      expect(isTransientError(_fb('unavailable')), isTrue);
      expect(isTransientError(_fb('deadline-exceeded')), isTrue);
      expect(isTransientError(_fb('permission-denied')), isFalse);
      expect(isTransientError(StateError('x')), isFalse);
    });

    test('Türkçe mesajlar', () {
      expect(syncErrorMessage(TimeoutException('x')), contains('zamanında yanıt vermedi'));
      expect(syncErrorMessage(_fb('permission-denied')), contains('reddetti'));
      expect(syncErrorMessage(_fb('unavailable')), contains('ulaşılamıyor'));
      expect(syncErrorMessage(_fb('weird-code')), contains('weird-code'));
      expect(pushFailureMessage(failed: 1, firstTitle: 'Şemsiye', firstError: _fb('unavailable')),
          startsWith('"Şemsiye" gönderilemedi.'));
      expect(pushFailureMessage(failed: 3, firstTitle: 'Şemsiye', firstError: _fb('unavailable')),
          startsWith('3 ilan gönderilemedi.'));
    });
  });
}
