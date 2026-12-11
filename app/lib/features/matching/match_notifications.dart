import '../../data/models/app_notification.dart';
import '../../data/models/item.dart';
import 'matcher.dart';

/// Başka bir kullanıcıya gönderilecek eşleşme bildirimi.
typedef OutgoingMatchNotification = ({String recipientId, AppNotification notification});

/// Yeni bir ilan için gönderilecek eşleşme bildirimleri.
class MatchNotificationPlan {
  const MatchNotificationPlan({this.outgoing = const [], this.local = const []});

  static const empty = MatchNotificationPlan();

  /// Eşleşen ilanların sahiplerine (gelen kutusu) gidecek bildirimler.
  final List<OutgoingMatchNotification> outgoing;

  /// İlanı ekleyen kullanıcının kendi bildirim merkezine eklenecekler
  /// (puana göre azalan; yalnızca ilki yerel bildirim olarak gösterilir).
  final List<AppNotification> local;

  bool get isEmpty => outgoing.isEmpty && local.isEmpty;
}

/// Eşleştirme kararının saf (Firebase'siz) kısmı: yeni ilan + adaylar →
/// gönderilecek bildirimler. `MatchService` bu planı uygular.
class MatchNotificationPlanner {
  const MatchNotificationPlanner({this.matcher = const ItemMatcher(), this.maxMatches = 5});

  final ItemMatcher matcher;

  /// Bir ilan için en fazla kaç eşleşme bildirilir.
  final int maxMatches;

  MatchNotificationPlan plan({
    required Item item,
    required Iterable<Item> candidates,
    required String me,
    DateTime? now,
  }) {
    if (!item.isOpen || item.isDeleted || item.isDraft) return MatchNotificationPlan.empty;
    final owner = me.isNotEmpty ? me : item.ownerId;
    final pool = candidates.where((c) =>
        c.id != item.id &&
        c.type == item.type.opposite &&
        c.ownerId.isNotEmpty &&
        c.ownerId != owner &&
        !c.isDeleted &&
        !c.isDraft);
    final matches = matcher.findMatches(item, pool, limit: maxMatches);
    if (matches.isEmpty) return MatchNotificationPlan.empty;

    final at = now ?? DateTime.now();
    final outgoing = <OutgoingMatchNotification>[];
    final local = <AppNotification>[];
    for (final m in matches) {
      final their = m.item;
      outgoing.add((
        recipientId: their.ownerId,
        notification: AppNotification(
          id: 'match_${their.id}_${item.id}',
          kind: NotificationKind.match,
          title: 'Benzer bir ilan eklendi',
          body: '"${item.title}" ilanı, sizin "${their.title}" ilanınıza benziyor.',
          createdAt: at,
          itemId: their.id,
          relatedItemId: item.id,
          senderId: owner,
        ),
      ));
      local.add(AppNotification(
        id: 'match_${item.id}_${their.id}',
        kind: NotificationKind.match,
        title: 'Eşleşme bulundu',
        body: '"${their.title}" ilanı, sizin "${item.title}" ilanınıza benziyor.',
        createdAt: at,
        itemId: item.id,
        relatedItemId: their.id,
      ));
    }
    return MatchNotificationPlan(outgoing: outgoing, local: local);
  }
}
