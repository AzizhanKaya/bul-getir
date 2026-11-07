import '../../core/config/app_config.dart';

/// QR etiket metin yardımcıları (okutma, elle giriş, görüntüleme).
class TagText {
  TagText._();

  static final RegExp _idPattern = RegExp(r'^[A-Za-z0-9_-]{6,64}$');

  /// QR içeriğinden etiket id'si: yalnızca Bul-Getir bağlantıları
  /// (`bulgetir://app/tag/<id>`, eski biçim `bulgetir://tag/<id>`). Kameradan
  /// gelen rastgele metinler kabul edilmez. Geçersizse `null`.
  static String? parseLink(String raw) {
    final id = AppConfig.parseTagId(raw);
    return id != null && _idPattern.hasMatch(id) ? id : null;
  }

  /// Elle girilen metinden etiket id'si: tam bağlantı veya yalnızca id.
  static String? parseInput(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return null;
    if (text.contains(':') || text.contains('/')) return parseLink(text);
    return _idPattern.hasMatch(text) ? text : null;
  }

  /// Bulan kişiye yalnızca sahibin ilk adı gösterilir ("Azizhan Kaya" → "Azizhan").
  static String firstName(String fullName) {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.first.isEmpty ? 'Etiket sahibi' : parts.first;
  }
}
