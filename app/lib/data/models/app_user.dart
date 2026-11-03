import 'package:cloud_firestore/cloud_firestore.dart';

/// Uygulama kullanıcısı. Firestore `users/{uid}`; oturum açan kullanıcı
/// SQLite `users` tablosunda da tutulur (çevrimdışı açılış için).
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.photoUrl,
    this.createdAt,
  });

  final String id;
  final String name;
  final String email;
  final String? photoUrl;
  final DateTime? createdAt;

  /// Avatar için baş harfler, ör. "Azizhan Kaya" → "AK".
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return email.isNotEmpty ? email[0].toUpperCase() : '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  String get firstName => name.trim().split(RegExp(r'\s+')).first;

  AppUser copyWith({String? name, String? photoUrl}) => AppUser(
        id: id,
        name: name ?? this.name,
        email: email,
        photoUrl: photoUrl ?? this.photoUrl,
        createdAt: createdAt,
      );

  Map<String, Object?> toDb() => {
        'id': id,
        'name': name,
        'email': email,
        'photo_url': photoUrl,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      };

  factory AppUser.fromDb(Map<String, Object?> m) => AppUser(
        id: m['id'] as String,
        name: m['name'] as String? ?? '',
        email: m['email'] as String? ?? '',
        photoUrl: m['photo_url'] as String?,
      );

  Map<String, Object?> toFirestore() => {
        'id': id,
        'name': name,
        'email': email,
        'photoUrl': photoUrl,
        'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      };

  factory AppUser.fromFirestore(Map<String, dynamic> m) => AppUser(
        id: m['id'] as String,
        name: m['name'] as String? ?? '',
        email: m['email'] as String? ?? '',
        photoUrl: m['photoUrl'] as String?,
        createdAt: (m['createdAt'] as Timestamp?)?.toDate(),
      );
}
