import 'package:bul_getir/data/models/app_notification.dart';
import 'package:bul_getir/data/models/conversation.dart';
import 'package:bul_getir/data/repositories/chat_repository.dart';
import 'package:bul_getir/data/repositories/notification_repository.dart';
import 'package:flutter_test/flutter_test.dart';

Conversation _conv(String id, {DateTime? at, String? sender = 'u2', String text = 'Merhaba'}) => Conversation(
      id: id,
      subjectId: 'item1',
      subjectType: 'item',
      subjectTitle: 'Siyah cüzdan',
      participants: const ['me', 'u2'],
      participantNames: const {'me': 'Ben', 'u2': 'Ayşe Yılmaz'},
      lastMessage: text,
      lastMessageAt: at,
      lastSenderId: sender,
    );

void main() {
  final t1 = DateTime(2026, 12, 14, 9);
  final t2 = DateTime(2026, 12, 14, 10);

  group('yeni mesaj bildirimi kararı', () {
    List<String> decide(List<Conversation> changed,
            {Map<String, int> seen = const {}, String? active, bool primed = true}) =>
        ChatRepository.conversationsToNotify(
          changed: changed,
          lastSeen: seen,
          me: 'me',
          activeConversationId: active,
          primed: primed,
        ).map((c) => c.id).toList();

    test('ilk anlık görüntü (geçmiş) bildirim üretmez', () {
      expect(decide([_conv('a', at: t2)], primed: false), isEmpty);
    });

    test('karşı taraftan gelen yeni mesaj bildirilir', () {
      expect(decide([_conv('a', at: t2)], seen: {'a': t1.millisecondsSinceEpoch}), ['a']);
    });

    test('yeni başlayan sohbet bildirilir', () {
      expect(decide([_conv('a', at: t2)]), ['a']);
    });

    test('kendi mesajım, açık sohbet, mesajsız ve ilerlemeyen sohbet bildirilmez', () {
      final seen = {'old': t2.millisecondsSinceEpoch};
      expect(
        decide([
          _conv('mine', at: t2, sender: 'me'),
          _conv('active', at: t2),
          _conv('empty', sender: null),
          _conv('old', at: t2),
        ], seen: seen, active: 'active'),
        isEmpty,
      );
    });
  });

  test('mesaj bildirimi gönderen adını ve sohbet rotasını taşır', () {
    final n = ChatRepository.messageNotificationFor(_conv('c1', at: t2, text: '  Cüzdan bende  '));
    expect(n.id, 'msg_c1_${t2.millisecondsSinceEpoch}');
    expect(n.kind, NotificationKind.message);
    expect(n.title, 'Ayşe Yılmaz');
    expect(n.body, 'Cüzdan bende');
    expect(n.conversationId, 'c1');
    expect(NotificationRepository.routeFor(n), '/chats/c1');
  });

  test('uzun mesaj bildirimde kısaltılır', () {
    final n = ChatRepository.messageNotificationFor(_conv('c1', at: t2, text: 'a' * 500));
    expect(n.body.length, 158);
    expect(n.body.endsWith('…'), isTrue);
  });

  test('hata veren mesaj dinleyicisi artan beklemeyle yeniden açılır', () {
    final delays = [for (var i = 0; i < 8; i++) ChatRepository.remoteRetryDelay(i).inSeconds];
    expect(delays, [1, 2, 4, 8, 16, 30, 30, 30]);
  });

  group('push verisi', () {
    test('gelen kutusu alanlarından bildirim ve rota üretilir', () {
      final data = {'id': 'tag_1', 'kind': 'tag_scan', 'title': 'Etiketin okutuldu', 'conversationId': 'c9'};
      final n = NotificationRepository.notificationFromData(data);
      expect(n?.kind, NotificationKind.tagScan);
      expect(n?.title, 'Etiketin okutuldu');
      expect(NotificationRepository.routeForData(data), '/chats/c9');
    });

    test('Cloud Function verisindeki id veya notificationId okunur', () {
      final legacy = {'notificationId': 'n1', 'kind': 'match', 'route': '/items/i2'};
      expect(NotificationRepository.notificationFromData(legacy)?.id, 'n1');
      final current = {...legacy, 'id': 'n1'};
      expect(NotificationRepository.notificationFromData(current)?.id, 'n1');
      expect(NotificationRepository.notificationFromData({'id': '', 'notificationId': 'n2', 'kind': 'system'})?.id,
          'n2');
    });

    test('açık rota önceliklidir, eksik veride bildirim merkezi açılır', () {
      expect(NotificationRepository.routeForData({'route': '/items/x'}), '/items/x');
      expect(NotificationRepository.notificationFromData({'title': 'x'}), isNull);
      expect(NotificationRepository.routeForData({}), '/notifications');
    });
  });

  test('aynı sohbetin mesaj bildirimleri tek platform bildiriminde toplanır', () {
    AppNotification msg(String id) => AppNotification(
        id: id, kind: NotificationKind.message, title: 't', body: 'b', createdAt: t1, conversationId: 'c1');
    expect(NotificationRepository.platformIdFor(msg('msg_c1_1')),
        NotificationRepository.platformIdFor(msg('msg_c1_2')));
    expect(NotificationRepository.platformIdFor(msg('x')), greaterThanOrEqualTo(0));
  });
}
