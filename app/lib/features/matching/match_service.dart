import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../data/models/item.dart';
import '../../data/repositories/auth_controller.dart';
import '../../data/repositories/notification_repository.dart';
import '../../data/sync/sync_service.dart';
import 'match_notifications.dart';
import 'matcher.dart';

/// Yeni ilan sunucuya gönderildiğinde Firestore'daki karşı türden açık
/// ilanlarla karşılaştırır; eşleşen ilanların sahiplerine gelen kutusu
/// bildirimi yazar ve ilan sahibine "benzer ilan bulundu" bildirimi ekler.
///
/// Firestore sorgusu burada, puanlama ve bildirim kararı
/// [MatchNotificationPlanner] içindedir (birim testli).
class MatchService {
  MatchService({
    required FirebaseFirestore firestore,
    required SyncService sync,
    required NotificationRepository notifications,
    required AuthController auth,
    ItemMatcher matcher = const ItemMatcher(),
  })  : _firestore = firestore,
        _sync = sync,
        _notifications = notifications,
        _auth = auth,
        _planner = MatchNotificationPlanner(matcher: matcher);

  final FirebaseFirestore _firestore;
  final SyncService _sync;
  final NotificationRepository _notifications;
  final AuthController _auth;
  final MatchNotificationPlanner _planner;

  /// Bir ilan için sunucudan alınan en fazla aday sayısı.
  static const int candidateLimit = 50;

  StreamSubscription<({Item item, bool isNew})>? _sub;
  Future<void> _queue = Future<void>.value();
  int _generation = 0;

  /// Oturum açılınca `sync.pushedItems` akışını dinlemeye başlar.
  void start() {
    stop();
    final gen = _generation;
    _sub = _sync.pushedItems.listen((event) {
      if (!event.isNew) return;
      final item = event.item;
      if (!item.isOpen || item.isDeleted || item.isDraft) return;
      // İlanlar sırayla işlenir (aynı anda çok sayıda sorgu atılmasın).
      _queue = _queue.then((_) => _process(item, gen));
    });
  }

  void stop() {
    _generation++;
    _sub?.cancel();
    _sub = null;
  }

  Future<void> _process(Item item, int gen) async {
    if (gen != _generation) return;
    try {
      final me = _auth.uid;
      if (me.isEmpty) return;
      final candidates = await fetchCandidates(item);
      if (gen != _generation) return;
      final plan = _planner.plan(item: item, candidates: candidates, me: me);
      if (plan.isEmpty) return;

      for (final out in plan.outgoing) {
        if (gen != _generation) return;
        try {
          await _notifications.sendToUser(out.recipientId, out.notification);
        } catch (e) {
          debugPrint('Eşleşme bildirimi gönderilemedi (${out.recipientId}): $e');
        }
      }
      for (var i = 0; i < plan.local.length; i++) {
        if (gen != _generation) return;
        // Yalnızca en iyi eşleşme yerel bildirim olarak gösterilir; hepsi
        // bildirim merkezinde listelenir.
        await _notifications.addLocal(plan.local[i], show: i == 0);
      }
    } catch (e, st) {
      debugPrint('Eşleştirme başarısız (${item.id}): $e\n$st');
    }
  }

  /// Firestore'daki karşı türden, aynı kategorideki açık ilanlar.
  @visibleForTesting
  Future<List<Item>> fetchCandidates(Item item) async {
    final base = _firestore
        .collection('items')
        .where('type', isEqualTo: item.type.opposite.value)
        .where('category', isEqualTo: item.category)
        .where('status', isEqualTo: ItemStatus.open.value)
        .where('deleted', isEqualTo: false);
    QuerySnapshot<Map<String, dynamic>> snap;
    try {
      snap = await base
          .orderBy('createdAt', descending: true)
          .limit(candidateLimit)
          .get()
          .timeout(const Duration(seconds: 20));
    } on FirebaseException catch (e) {
      if (e.code != 'failed-precondition') rethrow;
      // Bileşik indeks henüz yoksa sıralamasız sorgu (yalnızca eşitlik filtreleri).
      debugPrint('Eşleştirme indeksi eksik, sıralamasız sorgulanıyor: ${e.message}');
      snap = await base.limit(candidateLimit).get().timeout(const Duration(seconds: 20));
    }
    final items = <Item>[];
    for (final doc in snap.docs) {
      try {
        final data = doc.data();
        items.add(Item.fromFirestore({...data, 'id': data['id'] ?? doc.id}));
      } catch (e) {
        debugPrint('Geçersiz ilan belgesi ${doc.id}: $e');
      }
    }
    return items;
  }
}
