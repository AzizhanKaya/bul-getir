import 'dart:math';

import 'package:bul_getir/core/config/app_config.dart';
import 'package:bul_getir/data/models/app_notification.dart';
import 'package:bul_getir/data/models/qr_tag.dart';
import 'package:bul_getir/data/repositories/notification_repository.dart';
import 'package:bul_getir/data/repositories/tag_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final tag = QrTag(
    id: 'abc234defg56',
    ownerId: 'owner1',
    ownerName: 'Azizhan Kaya',
    label: 'Siyah sırt çantası',
    createdAt: DateTime(2026, 12, 1),
  );

  group('newTagId', () {
    test('12 karakter, yalnızca karışmayan küçük harf ve rakamlar', () {
      final pattern = RegExp(r'^[23456789abcdefghjkmnpqrstuvwxyz]{12}$');
      for (var i = 0; i < 200; i++) {
        expect(TagRepository.newTagId(), matches(pattern));
      }
    });

    test('id QR bağlantısından geri okunabilir', () {
      final id = TagRepository.newTagId(Random(7));
      expect(AppConfig.parseTagId(AppConfig.tagUri(id)), id);
    });

    test('çakışma yok (örneklem)', () {
      final ids = {for (var i = 0; i < 2000; i++) TagRepository.newTagId()};
      expect(ids.length, 2000);
    });
  });

  group('scanNotification', () {
    test('sahibine giden bildirim alanları', () {
      final n = TagRepository.scanNotification(
        tag: tag,
        finderId: 'finder9',
        conversationId: 'conv1',
        now: DateTime(2026, 12, 4, 15, 30),
      );
      expect(n.id, 'tag_abc234defg56_finder9_20261204');
      expect(n.kind, NotificationKind.tagScan);
      expect(n.title, 'QR etiketiniz okutuldu');
      expect(n.body, '"Siyah sırt çantası" eşyanız bulunmuş olabilir. Bulan kişi size mesaj gönderdi.');
      expect(n.tagId, tag.id);
      expect(n.conversationId, 'conv1');
      expect(n.senderId, 'finder9');
      expect(n.createdAt, DateTime(2026, 12, 4, 15, 30));
    });

    test('aynı gün aynı kişi için id sabit, ertesi gün farklı', () {
      String idAt(DateTime d) =>
          TagRepository.scanNotification(tag: tag, finderId: 'f', conversationId: 'c', now: d).id;
      expect(idAt(DateTime(2026, 12, 4, 0, 1)), idAt(DateTime(2026, 12, 4, 23, 59)));
      expect(idAt(DateTime(2026, 12, 4)), isNot(idAt(DateTime(2026, 12, 5))));
    });

    test('bildirime dokununca sohbet açılır', () {
      final n = TagRepository.scanNotification(
        tag: tag,
        finderId: 'f',
        conversationId: 'conv1',
        now: DateTime(2026, 12, 4),
      );
      expect(NotificationRepository.routeFor(n), '/chats/conv1');
    });

    test('mesajsız bildirim metni', () {
      final n = TagRepository.scanNotification(
        tag: tag,
        finderId: 'f',
        conversationId: 'c',
        now: DateTime(2026, 12, 4),
        withMessage: false,
      );
      expect(n.body, contains('sohbet başlattı'));
    });
  });
}
