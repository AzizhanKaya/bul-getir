import 'package:cloud_firestore/cloud_firestore.dart';

/// İlan türü: kaybedilen veya bulunan eşya.
enum ItemType {
  lost('lost', 'Kayıp'),
  found('found', 'Bulundu');

  const ItemType(this.value, this.label);
  final String value;
  final String label;

  ItemType get opposite => this == lost ? found : lost;

  static ItemType fromValue(String? v) =>
      ItemType.values.firstWhere((e) => e.value == v, orElse: () => ItemType.lost);
}

/// İlan durumu.
enum ItemStatus {
  open('open', 'Açık'),
  resolved('resolved', 'Teslim edildi');

  const ItemStatus(this.value, this.label);
  final String value;
  final String label;

  static ItemStatus fromValue(String? v) =>
      ItemStatus.values.firstWhere((e) => e.value == v, orElse: () => ItemStatus.open);
}

/// SQLite kaydının sunucuyla eşitlenme durumu.
enum SyncStatus {
  synced('synced'),
  pending('pending'),
  error('error');

  const SyncStatus(this.value);
  final String value;

  static SyncStatus fromValue(String? v) =>
      SyncStatus.values.firstWhere((e) => e.value == v, orElse: () => SyncStatus.pending);
}

/// Kayıp/Bulundu ilanı.
///
/// Aynı model hem SQLite (`toDb`/`fromDb`) hem Firestore
/// (`toFirestore`/`fromFirestore`) için kullanılır. `id` istemcide üretilir
/// (uuid) ki çevrimdışı oluşturulan ilanın kimliği eşitlemeden sonra da aynı kalsın.
class Item {
  const Item({
    required this.id,
    required this.type,
    required this.title,
    required this.category,
    required this.eventDate,
    required this.ownerId,
    required this.createdAt,
    required this.updatedAt,
    this.description = '',
    this.locationName = '',
    this.lat,
    this.lng,
    this.photoUrl,
    this.localPhotoPath,
    this.status = ItemStatus.open,
    this.ownerName = '',
    this.syncStatus = SyncStatus.pending,
    this.isDeleted = false,
    this.isDraft = false,
  });

  final String id;
  final ItemType type;
  final String title;
  final String description;

  /// `Category.id` değeri (bkz. `categories.dart`).
  final String category;

  /// Eşyanın kaybolduğu / bulunduğu tarih.
  final DateTime eventDate;

  /// Okunabilir yer adı, ör. "Kütüphane 2. kat".
  final String locationName;
  final double? lat;
  final double? lng;

  /// Uzak fotoğraf adresi: `https://...` (Cloud Storage) veya
  /// `firestore://photos/<id>` (Firestore'da satır içi saklanan fotoğraf).
  final String? photoUrl;

  /// Cihazdaki fotoğraf dosyası (yalnızca SQLite'ta tutulur).
  final String? localPhotoPath;

  final ItemStatus status;
  final String ownerId;
  final String ownerName;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Yalnızca yerel alanlar
  final SyncStatus syncStatus;
  final bool isDeleted;
  final bool isDraft;

  bool get hasLocation => lat != null && lng != null;
  bool get hasPhoto =>
      (photoUrl != null && photoUrl!.isNotEmpty) ||
      (localPhotoPath != null && localPhotoPath!.isNotEmpty);
  bool get isOpen => status == ItemStatus.open;

  Item copyWith({
    ItemType? type,
    String? title,
    String? description,
    String? category,
    DateTime? eventDate,
    String? locationName,
    double? lat,
    double? lng,
    bool clearLocation = false,
    String? photoUrl,
    bool clearPhoto = false,
    String? localPhotoPath,
    ItemStatus? status,
    String? ownerId,
    String? ownerName,
    DateTime? createdAt,
    DateTime? updatedAt,
    SyncStatus? syncStatus,
    bool? isDeleted,
    bool? isDraft,
  }) {
    return Item(
      id: id,
      type: type ?? this.type,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      eventDate: eventDate ?? this.eventDate,
      locationName: locationName ?? this.locationName,
      lat: clearLocation ? null : (lat ?? this.lat),
      lng: clearLocation ? null : (lng ?? this.lng),
      photoUrl: clearPhoto ? null : (photoUrl ?? this.photoUrl),
      localPhotoPath: clearPhoto ? null : (localPhotoPath ?? this.localPhotoPath),
      status: status ?? this.status,
      ownerId: ownerId ?? this.ownerId,
      ownerName: ownerName ?? this.ownerName,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      isDeleted: isDeleted ?? this.isDeleted,
      isDraft: isDraft ?? this.isDraft,
    );
  }

  // ---------------------------------------------------------------- SQLite

  Map<String, Object?> toDb() => {
        'id': id,
        'type': type.value,
        'title': title,
        'description': description,
        'category': category,
        'event_date': eventDate.millisecondsSinceEpoch,
        'location_name': locationName,
        'lat': lat,
        'lng': lng,
        'photo_url': photoUrl,
        'local_photo_path': localPhotoPath,
        'status': status.value,
        'owner_id': ownerId,
        'owner_name': ownerName,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
        'sync_status': syncStatus.value,
        'is_deleted': isDeleted ? 1 : 0,
        'is_draft': isDraft ? 1 : 0,
      };

  factory Item.fromDb(Map<String, Object?> m) => Item(
        id: m['id'] as String,
        type: ItemType.fromValue(m['type'] as String?),
        title: m['title'] as String? ?? '',
        description: m['description'] as String? ?? '',
        category: m['category'] as String? ?? 'other',
        eventDate: DateTime.fromMillisecondsSinceEpoch(m['event_date'] as int),
        locationName: m['location_name'] as String? ?? '',
        lat: (m['lat'] as num?)?.toDouble(),
        lng: (m['lng'] as num?)?.toDouble(),
        photoUrl: m['photo_url'] as String?,
        localPhotoPath: m['local_photo_path'] as String?,
        status: ItemStatus.fromValue(m['status'] as String?),
        ownerId: m['owner_id'] as String? ?? '',
        ownerName: m['owner_name'] as String? ?? '',
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(m['updated_at'] as int),
        syncStatus: SyncStatus.fromValue(m['sync_status'] as String?),
        isDeleted: (m['is_deleted'] as int? ?? 0) == 1,
        isDraft: (m['is_draft'] as int? ?? 0) == 1,
      );

  // ------------------------------------------------------------- Firestore

  /// Firestore belgesi. `keywords` alanı sunucu tarafı aramada kullanılır,
  /// `deleted` alanı silinen ilanların diğer cihazlardan da kalkmasını sağlar.
  Map<String, Object?> toFirestore() => {
        'id': id,
        'type': type.value,
        'title': title,
        'description': description,
        'category': category,
        'eventDate': Timestamp.fromDate(eventDate),
        'locationName': locationName,
        'lat': lat,
        'lng': lng,
        'photoUrl': photoUrl,
        'status': status.value,
        'ownerId': ownerId,
        'ownerName': ownerName,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
        'deleted': isDeleted,
        'keywords': keywordsFor('$title $description $locationName'),
      };

  factory Item.fromFirestore(Map<String, dynamic> m) => Item(
        id: m['id'] as String,
        type: ItemType.fromValue(m['type'] as String?),
        title: m['title'] as String? ?? '',
        description: m['description'] as String? ?? '',
        category: m['category'] as String? ?? 'other',
        eventDate: _toDate(m['eventDate']),
        locationName: m['locationName'] as String? ?? '',
        lat: (m['lat'] as num?)?.toDouble(),
        lng: (m['lng'] as num?)?.toDouble(),
        photoUrl: m['photoUrl'] as String?,
        status: ItemStatus.fromValue(m['status'] as String?),
        ownerId: m['ownerId'] as String? ?? '',
        ownerName: m['ownerName'] as String? ?? '',
        createdAt: _toDate(m['createdAt']),
        updatedAt: _toDate(m['updatedAt']),
        syncStatus: SyncStatus.synced,
        isDeleted: m['deleted'] as bool? ?? false,
      );

  static DateTime _toDate(Object? v) {
    if (v is Timestamp) return v.toDate();
    if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
    if (v is String) return DateTime.tryParse(v) ?? DateTime.now();
    return DateTime.now();
  }

  /// Türkçe karakterleri sadeleştirip kelimelere ayırır (arama ve eşleştirme için).
  static List<String> keywordsFor(String text) {
    final normalized = normalize(text);
    final words = normalized
        .split(RegExp(r'[^a-z0-9]+'))
        .where((w) => w.length >= 2)
        .toSet()
        .toList()
      ..sort();
    return words;
  }

  /// Küçük harfe çevirir ve Türkçe karakterleri ASCII karşılıklarına indirger.
  static String normalize(String text) {
    const map = {
      'ç': 'c', 'Ç': 'c', 'ğ': 'g', 'Ğ': 'g', 'ı': 'i', 'I': 'i', 'İ': 'i',
      'ö': 'o', 'Ö': 'o', 'ş': 's', 'Ş': 's', 'ü': 'u', 'Ü': 'u', 'â': 'a', 'î': 'i', 'û': 'u',
    };
    final buf = StringBuffer();
    for (final ch in text.split('')) {
      buf.write(map[ch] ?? ch.toLowerCase());
    }
    return buf.toString();
  }

  @override
  bool operator ==(Object other) =>
      other is Item && other.id == id && other.updatedAt == updatedAt &&
      other.syncStatus == syncStatus && other.status == status &&
      other.photoUrl == photoUrl && other.localPhotoPath == localPhotoPath;

  @override
  int get hashCode => Object.hash(id, updatedAt, syncStatus, status);

  @override
  String toString() => 'Item($id, ${type.value}, "$title", ${syncStatus.value})';
}
