import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint, immutable;

import '../../data/models/app_notification.dart';
import '../../data/models/item.dart';
import '../../data/repositories/item_repository.dart';
import '../../data/repositories/notification_repository.dart';
import '../matching/matcher.dart';

/// Listenin tepesindeki eşleşme bandının verisi: okunmamış eşleşme
/// bildirimleri ve gösterilecek en yeni eşleşme.
@immutable
class UnreadMatches {
  const UnreadMatches({this.notifications = const [], this.latest});

  static const empty = UnreadMatches();

  /// Okunmamış eşleşme bildirimleri (en yeni önce).
  final List<AppNotification> notifications;

  /// Bandda gösterilen, ilanları çözülebilmiş en yeni eşleşme.
  final UnreadMatch? latest;

  int get count => notifications.length;

  /// Listede vurgulanacak (karşı taraftaki) ilanlar.
  Set<String> get theirIds => {for (final n in notifications) ?n.relatedItemId};

  /// Okunmamış eşleşme bildirimlerini izler; en yenisinin iki ilanını
  /// [ItemRepository.getItem] ile çözer ve benzerlik yüzdesini hesaplar.
  static Stream<UnreadMatches> watch(NotificationRepository notifications, ItemRepository items) =>
      notifications.watchAll().asyncMap((all) => resolve(all, items));

  static Future<UnreadMatches> resolve(List<AppNotification> all, ItemRepository items) async {
    final unread = all
        .where((n) => n.kind == NotificationKind.match && !n.isRead && n.relatedItemId != null)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (unread.isEmpty) return empty;

    Future<Item?> get(String? id) async {
      if (id == null) return null;
      try {
        return await items.getItem(id).timeout(const Duration(seconds: 5));
      } catch (e) {
        debugPrint('Eşleşme ilanı alınamadı ($id): $e');
        return null;
      }
    }

    for (final n in unread) {
      final theirs = await get(n.relatedItemId);
      if (theirs == null || theirs.isDeleted || !theirs.isOpen) continue;
      final mine = await get(n.itemId);
      final usableMine = mine != null && !mine.isDeleted ? mine : null;
      final percent = usableMine == null ? 0 : const ItemMatcher().score(usableMine, theirs).percent;
      return UnreadMatches(
        notifications: unread,
        latest: UnreadMatch(notification: n, theirs: theirs, mine: usableMine, percent: percent > 0 ? percent : null),
      );
    }
    return UnreadMatches(notifications: unread);
  }
}

@immutable
class UnreadMatch {
  const UnreadMatch({required this.notification, required this.theirs, this.mine, this.percent});

  final AppNotification notification;
  final Item theirs;
  final Item? mine;
  final int? percent;

  /// Bandın açacağı rota: iki ilan da biliniyorsa eşleşme ekranı.
  String get route => mine == null
      ? '/items/${theirs.id}'
      : Uri(path: '/match', queryParameters: {'mine': mine!.id, 'theirs': theirs.id}).toString();
}
