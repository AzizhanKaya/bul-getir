import 'package:cloud_firestore/cloud_firestore.dart';

/// Bir ilan (veya QR etiket) üzerinden iki kullanıcı arasındaki sohbet.
///
/// Firestore: `conversations/{id}` + alt koleksiyon `messages`.
/// SQLite: `conversations` (son mesaj önbelleği).
class Conversation {
  const Conversation({
    required this.id,
    required this.subjectId,
    required this.subjectType,
    required this.subjectTitle,
    required this.participants,
    required this.participantNames,
    this.lastMessage = '',
    this.lastMessageAt,
    this.lastSenderId,
    this.unread = const {},
  });

  final String id;

  /// İlan id'si veya QR etiket id'si.
  final String subjectId;

  /// `item` veya `tag`.
  final String subjectType;
  final String subjectTitle;
  final List<String> participants;
  final Map<String, String> participantNames;
  final String lastMessage;
  final DateTime? lastMessageAt;
  final String? lastSenderId;

  /// Kullanıcı başına okunmamış mesaj sayısı.
  final Map<String, int> unread;

  /// Aynı konu ve aynı iki kişi için her zaman aynı sohbet id'si üretilir.
  static String idFor(String subjectId, String uidA, String uidB) {
    final pair = [uidA, uidB]..sort();
    return '${subjectId}_${pair[0]}_${pair[1]}';
  }

  String otherUserId(String me) =>
      participants.firstWhere((p) => p != me, orElse: () => me);
  String otherUserName(String me) => participantNames[otherUserId(me)] ?? 'Kullanıcı';
  int unreadFor(String me) => unread[me] ?? 0;

  Map<String, Object?> toFirestore() => {
        'id': id,
        'subjectId': subjectId,
        'subjectType': subjectType,
        'subjectTitle': subjectTitle,
        'participants': participants,
        'participantNames': participantNames,
        'lastMessage': lastMessage,
        'lastMessageAt': lastMessageAt != null ? Timestamp.fromDate(lastMessageAt!) : null,
        'lastSenderId': lastSenderId,
        'unread': unread,
      };

  factory Conversation.fromFirestore(Map<String, dynamic> m) => Conversation(
        id: m['id'] as String,
        subjectId: m['subjectId'] as String? ?? '',
        subjectType: m['subjectType'] as String? ?? 'item',
        subjectTitle: m['subjectTitle'] as String? ?? '',
        participants: List<String>.from(m['participants'] as List? ?? const []),
        participantNames: Map<String, String>.from(m['participantNames'] as Map? ?? const {}),
        lastMessage: m['lastMessage'] as String? ?? '',
        lastMessageAt: (m['lastMessageAt'] as Timestamp?)?.toDate(),
        lastSenderId: m['lastSenderId'] as String?,
        unread: (m['unread'] as Map?)?.map((k, v) => MapEntry(k as String, (v as num).toInt())) ?? const {},
      );

  /// SQLite satırı (oturum açan kullanıcının bakış açısıyla).
  Map<String, Object?> toDb(String me) => {
        'id': id,
        'subject_id': subjectId,
        'subject_type': subjectType,
        'subject_title': subjectTitle,
        'other_user_id': otherUserId(me),
        'other_user_name': otherUserName(me),
        'last_message': lastMessage,
        'last_message_at': lastMessageAt?.millisecondsSinceEpoch,
        'last_sender_id': lastSenderId,
        'unread_count': unreadFor(me),
      };

  factory Conversation.fromDb(Map<String, Object?> m, String me) {
    final other = m['other_user_id'] as String? ?? '';
    return Conversation(
      id: m['id'] as String,
      subjectId: m['subject_id'] as String? ?? '',
      subjectType: m['subject_type'] as String? ?? 'item',
      subjectTitle: m['subject_title'] as String? ?? '',
      participants: [me, other],
      participantNames: {other: m['other_user_name'] as String? ?? 'Kullanıcı'},
      lastMessage: m['last_message'] as String? ?? '',
      lastMessageAt: m['last_message_at'] == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(m['last_message_at'] as int),
      lastSenderId: m['last_sender_id'] as String?,
      unread: {me: m['unread_count'] as int? ?? 0},
    );
  }
}
