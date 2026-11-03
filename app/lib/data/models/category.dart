import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

/// Eşya kategorisi. Liste sabittir; SQLite `categories` tablosuna da yazılır.
class Category {
  const Category(this.id, this.name, this.icon, this.examples);

  final String id;
  final String name;
  final IconData icon;

  /// Eşleştirmede kullanılan örnek anahtar kelimeler (normalize edilmiş).
  final List<String> examples;

  static const electronics = Category('electronics', 'Elektronik',
      Icons.headphones_rounded, ['telefon', 'kulaklik', 'laptop', 'sarj', 'airpods', 'tablet', 'powerbank']);
  static const wallet = Category('wallet', 'Cüzdan',
      Icons.account_balance_wallet_rounded, ['cuzdan', 'kartlik', 'para']);
  static const card = Category('card', 'Kart / Kimlik',
      Icons.badge_rounded, ['ogrenci', 'kart', 'kimlik', 'ehliyet', 'istanbulkart']);
  static const keys = Category('keys', 'Anahtar',
      Icons.key_rounded, ['anahtar', 'anahtarlik', 'kilit']);
  static const clothing = Category('clothing', 'Giyim',
      Icons.checkroom_rounded, ['mont', 'ceket', 'kazak', 'atki', 'bere', 'eldiven']);
  static const bag = Category('bag', 'Çanta',
      Icons.backpack_rounded, ['canta', 'sirt', 'laptop', 'bez']);
  static const books = Category('books', 'Kitap / Kırtasiye',
      Icons.menu_book_rounded, ['kitap', 'defter', 'kalem', 'not', 'hesap']);
  static const accessory = Category('accessory', 'Aksesuar',
      Icons.watch_rounded, ['saat', 'gozluk', 'kolye', 'yuzuk', 'bileklik', 'semsiye']);
  static const other = Category('other', 'Diğer',
      Icons.category_rounded, []);

  static const List<Category> all = [
    electronics, wallet, card, keys, clothing, bag, books, accessory, other,
  ];

  static Category byId(String? id) =>
      all.firstWhere((c) => c.id == id, orElse: () => other);
}

/// Kampüste sık kullanılan yerler. İlan formunda hızlı seçim için gösterilir.
class CampusPlace {
  const CampusPlace(this.name, this.position);
  final String name;
  final LatLng position;

  static const List<CampusPlace> all = [
    CampusPlace('Merkez Kütüphane', LatLng(40.9909, 28.7268)),
    CampusPlace('Yemekhane', LatLng(40.9897, 28.7283)),
    CampusPlace('Mühendislik Fakültesi A Blok', LatLng(40.9912, 28.7290)),
    CampusPlace('Mühendislik Fakültesi B Blok', LatLng(40.9917, 28.7279)),
    CampusPlace('Kantin', LatLng(40.9900, 28.7262)),
    CampusPlace('Spor Salonu', LatLng(40.9889, 28.7259)),
    CampusPlace('Konferans Salonu', LatLng(40.9905, 28.7298)),
    CampusPlace('Ana Giriş / Güvenlik', LatLng(40.9884, 28.7275)),
    CampusPlace('Otopark', LatLng(40.9892, 28.7302)),
  ];
}
