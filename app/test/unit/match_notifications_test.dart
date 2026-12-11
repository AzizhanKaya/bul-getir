import 'package:bul_getir/data/models/app_notification.dart';
import 'package:bul_getir/data/models/item.dart';
import 'package:bul_getir/data/repositories/notification_repository.dart';
import 'package:bul_getir/features/matching/match_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

Item _item({
  required String id,
  required ItemType type,
  String title = 'Beyaz kulaklık',
  String description = '',
  String category = 'electronics',
  DateTime? date,
  String owner = 'u1',
  ItemStatus status = ItemStatus.open,
  bool deleted = false,
  double? lat = 40.9903,
  double? lng = 28.7276,
}) {
  final d = date ?? DateTime(2026, 12, 10, 12);
  return Item(
    id: id,
    type: type,
    title: title,
    description: description,
    category: category,
    eventDate: d,
    ownerId: owner,
    createdAt: d,
    updatedAt: d,
    status: status,
    isDeleted: deleted,
    lat: lat,
    lng: lng,
  );
}

void main() {
  const planner = MatchNotificationPlanner();
  final now = DateTime(2026, 12, 14, 9);

  final mine = _item(id: 'mine', type: ItemType.found, title: 'Beyaz kulaklık', owner: 'me');

  test('benzer ilanın sahibine ve kendime bildirim üretir', () {
    final theirs = _item(id: 'theirs', type: ItemType.lost, title: 'Kulaklık beyaz kutulu', owner: 'u2');
    final plan = planner.plan(item: mine, candidates: [theirs], me: 'me', now: now);

    expect(plan.outgoing, hasLength(1));
    final out = plan.outgoing.single;
    expect(out.recipientId, 'u2');
    expect(out.notification.id, 'match_theirs_mine');
    expect(out.notification.kind, NotificationKind.match);
    expect(out.notification.title, 'Benzer bir ilan eklendi');
    expect(out.notification.body, '"Beyaz kulaklık" ilanı, sizin "Kulaklık beyaz kutulu" ilanınıza benziyor.');
    expect(out.notification.itemId, 'theirs');
    expect(out.notification.relatedItemId, 'mine');
    expect(out.notification.senderId, 'me');
    expect(out.notification.createdAt, now);

    final local = plan.local.single;
    expect(local.id, 'match_mine_theirs');
    expect(local.title, 'Eşleşme bulundu');
    expect(local.itemId, 'mine');
    expect(local.relatedItemId, 'theirs');
    expect(local.senderId, isNull);
  });

  test('bildirim rotası eşleşme ekranını alıcının kendi ilanıyla açar', () {
    final theirs = _item(id: 'theirs', type: ItemType.lost, owner: 'u2');
    final plan = planner.plan(item: mine, candidates: [theirs], me: 'me', now: now);
    // Karşı tarafa giden bildirimde alıcının ilanı `theirs`, yeni ilan `mine`dır.
    expect(NotificationRepository.routeFor(plan.outgoing.single.notification), '/match?mine=theirs&theirs=mine');
    expect(NotificationRepository.routeFor(plan.local.single), '/match?mine=mine&theirs=theirs');
  });

  test('kendi ilanı bilinmeyen eşleşme bildirimi benzer ilanı açar', () {
    AppNotification n({String? itemId, String? related}) => AppNotification(
          id: 'n',
          kind: NotificationKind.match,
          title: 't',
          body: 'b',
          createdAt: now,
          itemId: itemId,
          relatedItemId: related,
        );
    expect(NotificationRepository.routeFor(n(related: 'x')), '/items/x');
    expect(NotificationRepository.routeFor(n(itemId: 'm')), '/notifications');
    expect(NotificationRepository.routeFor(n(itemId: 'm', related: 'x')), '/match?mine=m&theirs=x');
  });

  test('kendi ilanım, aynı tür, kapalı, silinmiş ve sahipsiz ilanlar elenir', () {
    final candidates = [
      _item(id: 'own', type: ItemType.lost, owner: 'me'),
      _item(id: 'same-type', type: ItemType.found, owner: 'u2'),
      _item(id: 'closed', type: ItemType.lost, owner: 'u3', status: ItemStatus.resolved),
      _item(id: 'deleted', type: ItemType.lost, owner: 'u4', deleted: true),
      _item(id: 'no-owner', type: ItemType.lost, owner: ''),
    ];
    final plan = planner.plan(item: mine, candidates: candidates, me: 'me', now: now);
    expect(plan.isEmpty, isTrue);
  });

  test('eşik altındaki ilanlar bildirilmez', () {
    final unrelated = _item(
      id: 'far',
      type: ItemType.lost,
      title: 'Mavi şemsiye',
      category: 'accessory',
      owner: 'u2',
      date: DateTime(2026, 9, 1),
      lat: null,
      lng: null,
    );
    expect(planner.plan(item: mine, candidates: [unrelated], me: 'me', now: now).isEmpty, isTrue);
  });

  test('kapalı veya silinmiş yeni ilan için eşleştirme yapılmaz', () {
    final theirs = _item(id: 'theirs', type: ItemType.lost, owner: 'u2');
    final closed = _item(id: 'm2', type: ItemType.found, owner: 'me', status: ItemStatus.resolved);
    final deleted = _item(id: 'm3', type: ItemType.found, owner: 'me', deleted: true);
    expect(planner.plan(item: closed, candidates: [theirs], me: 'me').isEmpty, isTrue);
    expect(planner.plan(item: deleted, candidates: [theirs], me: 'me').isEmpty, isTrue);
  });

  test('en fazla maxMatches eşleşme, puana göre sıralı', () {
    const limited = MatchNotificationPlanner(maxMatches: 2);
    final candidates = [
      _item(id: 'c1', type: ItemType.lost, title: 'Kulaklık', owner: 'u1', date: DateTime(2026, 12, 3)),
      _item(id: 'c2', type: ItemType.lost, title: 'Beyaz kulaklık', owner: 'u2'),
      _item(id: 'c3', type: ItemType.lost, title: 'Kulaklık', owner: 'u3', date: DateTime(2026, 12, 8)),
    ];
    final plan = limited.plan(item: mine, candidates: candidates, me: 'me', now: now);
    expect(plan.outgoing.map((o) => o.recipientId), ['u2', 'u3']);
    expect(plan.local.map((n) => n.relatedItemId), ['c2', 'c3']);
  });
}
