import 'package:cloud_firestore/cloud_firestore.dart';

import 'item.dart';

/// Eşyaya yapıştırılan QR etiket. QR içeriği `bulgetir://tag/<id>`.
/// Okutan kişi etiket sahibine bildirim gönderebilir ve onunla mesajlaşabilir.
///
/// Firestore: `tags/{id}`; SQLite: `tags`.
class QrTag {
  const QrTag({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    required this.label,
    required this.createdAt,
    this.note = '',
    this.category = 'other',
    this.isActive = true,
    this.syncStatus = SyncStatus.pending,
    this.isDeleted = false,
  });

  final String id;
  final String ownerId;
  final String ownerName;

  /// Eşyanın adı, ör. "Siyah sırt çantası".
  final String label;

  /// Bulana gösterilecek not, ör. "Lütfen uygulamadan yazın, ödül var."
  final String note;
  final String category;
  final DateTime createdAt;
  final bool isActive;
  final SyncStatus syncStatus;
  final bool isDeleted;

  QrTag copyWith({String? label, String? note, String? category, bool? isActive,
          SyncStatus? syncStatus, bool? isDeleted}) =>
      QrTag(
        id: id,
        ownerId: ownerId,
        ownerName: ownerName,
        label: label ?? this.label,
        note: note ?? this.note,
        category: category ?? this.category,
        createdAt: createdAt,
        isActive: isActive ?? this.isActive,
        syncStatus: syncStatus ?? this.syncStatus,
        isDeleted: isDeleted ?? this.isDeleted,
      );

  Map<String, Object?> toFirestore() => {
        'id': id,
        'ownerId': ownerId,
        'ownerName': ownerName,
        'label': label,
        'note': note,
        'category': category,
        'createdAt': Timestamp.fromDate(createdAt),
        'active': isActive,
        'deleted': isDeleted,
      };

  factory QrTag.fromFirestore(Map<String, dynamic> m) => QrTag(
        id: m['id'] as String,
        ownerId: m['ownerId'] as String? ?? '',
        ownerName: m['ownerName'] as String? ?? '',
        label: m['label'] as String? ?? '',
        note: m['note'] as String? ?? '',
        category: m['category'] as String? ?? 'other',
        createdAt: (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        isActive: m['active'] as bool? ?? true,
        syncStatus: SyncStatus.synced,
        isDeleted: m['deleted'] as bool? ?? false,
      );

  Map<String, Object?> toDb() => {
        'id': id,
        'owner_id': ownerId,
        'owner_name': ownerName,
        'label': label,
        'note': note,
        'category': category,
        'created_at': createdAt.millisecondsSinceEpoch,
        'is_active': isActive ? 1 : 0,
        'sync_status': syncStatus.value,
        'is_deleted': isDeleted ? 1 : 0,
      };

  factory QrTag.fromDb(Map<String, Object?> m) => QrTag(
        id: m['id'] as String,
        ownerId: m['owner_id'] as String? ?? '',
        ownerName: m['owner_name'] as String? ?? '',
        label: m['label'] as String? ?? '',
        note: m['note'] as String? ?? '',
        category: m['category'] as String? ?? 'other',
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
        isActive: (m['is_active'] as int? ?? 1) == 1,
        syncStatus: SyncStatus.fromValue(m['sync_status'] as String?),
        isDeleted: (m['is_deleted'] as int? ?? 0) == 1,
      );
}
