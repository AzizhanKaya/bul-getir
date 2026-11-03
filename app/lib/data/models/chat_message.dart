import 'package:cloud_firestore/cloud_firestore.dart';

import 'item.dart';

/// Sohbet mesajı. Firestore: `conversations/{cid}/messages/{id}`; SQLite: `messages`.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.text,
    required this.createdAt,
    this.syncStatus = SyncStatus.synced,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final String text;
  final DateTime createdAt;
  final SyncStatus syncStatus;

  Map<String, Object?> toFirestore() => {
        'id': id,
        'conversationId': conversationId,
        'senderId': senderId,
        'text': text,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory ChatMessage.fromFirestore(Map<String, dynamic> m) => ChatMessage(
        id: m['id'] as String,
        conversationId: m['conversationId'] as String? ?? '',
        senderId: m['senderId'] as String? ?? '',
        text: m['text'] as String? ?? '',
        createdAt: (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );

  Map<String, Object?> toDb() => {
        'id': id,
        'conversation_id': conversationId,
        'sender_id': senderId,
        'text': text,
        'created_at': createdAt.millisecondsSinceEpoch,
        'sync_status': syncStatus.value,
      };

  factory ChatMessage.fromDb(Map<String, Object?> m) => ChatMessage(
        id: m['id'] as String,
        conversationId: m['conversation_id'] as String,
        senderId: m['sender_id'] as String,
        text: m['text'] as String? ?? '',
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
        syncStatus: SyncStatus.fromValue(m['sync_status'] as String?),
      );
}
