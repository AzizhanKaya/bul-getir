import 'package:cloud_firestore/cloud_firestore.dart';

/// Bildirim türleri.
enum NotificationKind {
  match('match'),
  message('message'),
  tagScan('tag_scan'),
  system('system');

  const NotificationKind(this.value);
  final String value;

  static NotificationKind fromValue(String? v) =>
      NotificationKind.values.firstWhere((e) => e.value == v, orElse: () => NotificationKind.system);
}

/// Uygulama içi bildirim.
///
/// Gönderen cihaz alıcının `users/{uid}/inbox/{id}` koleksiyonuna yazar.
/// Alıcı cihaz bu koleksiyonu dinler, kaydı SQLite `notifications` tablosuna
/// ekler ve yerel bildirim gösterir. (Blaze planında Cloud Functions aynı
/// belge için FCM push da gönderir; bkz. `functions/`.)
class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.createdAt,
    this.itemId,
    this.relatedItemId,
    this.conversationId,
    this.tagId,
    this.senderId,
    this.isRead = false,
  });

  final String id;
  final NotificationKind kind;
  final String title;
  final String body;
  final DateTime createdAt;

  /// Bildirimin ilgili olduğu (alıcıya ait) ilan.
  final String? itemId;

  /// Eşleşmede karşı taraftaki ilan.
  final String? relatedItemId;
  final String? conversationId;
  final String? tagId;
  final String? senderId;
  final bool isRead;

  AppNotification copyWith({bool? isRead}) => AppNotification(
        id: id,
        kind: kind,
        title: title,
        body: body,
        createdAt: createdAt,
        itemId: itemId,
        relatedItemId: relatedItemId,
        conversationId: conversationId,
        tagId: tagId,
        senderId: senderId,
        isRead: isRead ?? this.isRead,
      );

  Map<String, Object?> toFirestore() => {
        'id': id,
        'kind': kind.value,
        'title': title,
        'body': body,
        'createdAt': Timestamp.fromDate(createdAt),
        'itemId': itemId,
        'relatedItemId': relatedItemId,
        'conversationId': conversationId,
        'tagId': tagId,
        'senderId': senderId,
      };

  factory AppNotification.fromFirestore(Map<String, dynamic> m) => AppNotification(
        id: m['id'] as String,
        kind: NotificationKind.fromValue(m['kind'] as String?),
        title: m['title'] as String? ?? '',
        body: m['body'] as String? ?? '',
        createdAt: (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        itemId: m['itemId'] as String?,
        relatedItemId: m['relatedItemId'] as String?,
        conversationId: m['conversationId'] as String?,
        tagId: m['tagId'] as String?,
        senderId: m['senderId'] as String?,
      );

  Map<String, Object?> toDb() => {
        'id': id,
        'kind': kind.value,
        'title': title,
        'body': body,
        'created_at': createdAt.millisecondsSinceEpoch,
        'item_id': itemId,
        'related_item_id': relatedItemId,
        'conversation_id': conversationId,
        'tag_id': tagId,
        'sender_id': senderId,
        'is_read': isRead ? 1 : 0,
      };

  factory AppNotification.fromDb(Map<String, Object?> m) => AppNotification(
        id: m['id'] as String,
        kind: NotificationKind.fromValue(m['kind'] as String?),
        title: m['title'] as String? ?? '',
        body: m['body'] as String? ?? '',
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
        itemId: m['item_id'] as String?,
        relatedItemId: m['related_item_id'] as String?,
        conversationId: m['conversation_id'] as String?,
        tagId: m['tag_id'] as String?,
        senderId: m['sender_id'] as String?,
        isRead: (m['is_read'] as int? ?? 0) == 1,
      );
}
