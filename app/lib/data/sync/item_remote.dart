import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/item.dart';

/// Eşitleme motorunun uzak tarafı: sunucudaki `items` koleksiyonu.
///
/// Soyut tutulur ki eşitleme mantığı Firebase olmadan (birim testlerinde
/// sahte bir uzak kaynakla) sınanabilsin.
abstract class ItemRemote {
  /// İlanı doğrudan sunucudan okur (önbellekten değil). Yoksa `null`.
  /// Silinmiş (`deleted: true`) ilanlar da döner.
  Future<Item?> get(String id);

  /// İlanı tümüyle yazar. `updatedAt` sunucu saatiyle değiştirilir; böylece
  /// cihaz saatleri farklı olsa da artımlı çekim (`updatedAt > sonÇekim`)
  /// hiçbir değişikliği kaçırmaz.
  Future<void> put(Item item);

  /// Var olan ilana silme işareti (`deleted: true`) yazar.
  Future<void> markDeleted(String id);

  /// En son güncellenen [limit] ilan (silme işaretliler dahil).
  Future<List<Item>> fetchRecent({required int limit});

  /// `updatedAt > since` olan ilanları gerçek zamanlı dinler. Her olay
  /// yalnızca eklenen/değişen ilanları içerir.
  Stream<List<Item>> watchChanges(DateTime since);
}

/// Cloud Firestore `items/{id}` koleksiyonu.
class FirestoreItemRemote implements ItemRemote {
  FirestoreItemRemote(this._firestore);

  final FirebaseFirestore _firestore;

  static const String collection = 'items';
  static const _server = GetOptions(source: Source.server);

  CollectionReference<Map<String, dynamic>> get _items => _firestore.collection(collection);

  @override
  Future<Item?> get(String id) async => _parse(await _items.doc(id).get(_server));

  @override
  Future<void> put(Item item) => _items.doc(item.id).set({
        ...item.toFirestore(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  @override
  Future<void> markDeleted(String id) => _items.doc(id).update({
        'deleted': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  @override
  Future<List<Item>> fetchRecent({required int limit}) async {
    final snap = await _items.orderBy('updatedAt', descending: true).limit(limit).get(_server);
    return [for (final doc in snap.docs) ?_parse(doc)];
  }

  @override
  Stream<List<Item>> watchChanges(DateTime since) => _items
      .where('updatedAt', isGreaterThan: Timestamp.fromDate(since))
      .orderBy('updatedAt')
      .snapshots()
      .map((snap) => [
            for (final change in snap.docChanges)
              // `removed`: belge sorgu penceresinden çıktı (silme işaretle gelir).
              // Bekleyen yerel yazmalarda `updatedAt` henüz sunucu saati değildir.
              if (change.type != DocumentChangeType.removed && !change.doc.metadata.hasPendingWrites)
                ?_parse(change.doc),
          ]);

  static Item? _parse(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null) return null;
    try {
      return Item.fromFirestore({...data, 'id': data['id'] is String ? data['id'] : doc.id});
    } catch (e) {
      debugPrint('Geçersiz ilan belgesi atlandı (${doc.id}): $e');
      return null;
    }
  }
}
