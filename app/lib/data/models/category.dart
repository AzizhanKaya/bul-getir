import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import 'item.dart';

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

  /// Başlıktaki kelimelere göre daha belirgin bir ikon seçer (fotoğrafsız
  /// ilanlarda yer tutucu olarak). Eşleşme yoksa kategori ikonu döner.
  /// Kelime kökleriyle karşılaştırılır: "kulaklığım" → `kulakl`.
  static IconData iconFor({required String title, required String categoryId}) {
    final words = Item.keywordsFor(title);
    for (final (stem, icon) in _titleIcons) {
      if (words.any((w) => w.startsWith(stem))) return icon;
    }
    return byId(categoryId).icon;
  }

  static IconData iconForItem(Item item) =>
      iconFor(title: item.title, categoryId: item.category);

  // Sıra önemli: "laptop çantası" önce çanta olarak eşleşir.
  static const List<(String, IconData)> _titleIcons = [
    ('canta', Icons.backpack_rounded),
    ('semsiye', Icons.umbrella_rounded),
    ('kulakl', Icons.headphones_rounded),
    ('airpod', Icons.headphones_rounded),
    ('telefon', Icons.smartphone_rounded),
    ('iphone', Icons.smartphone_rounded),
    ('tablet', Icons.tablet_mac_rounded),
    ('ipad', Icons.tablet_mac_rounded),
    ('sarj', Icons.power_rounded),
    ('adaptor', Icons.power_rounded),
    ('powerbank', Icons.battery_charging_full_rounded),
    ('laptop', Icons.laptop_mac_rounded),
    ('bilgisayar', Icons.laptop_mac_rounded),
    ('usb', Icons.usb_rounded),
    ('anahtar', Icons.key_rounded),
    ('cuzdan', Icons.account_balance_wallet_rounded),
    ('kimlik', Icons.badge_rounded),
    ('kart', Icons.badge_rounded),
    ('ehliyet', Icons.badge_rounded),
    ('mont', Icons.checkroom_rounded),
    ('ceket', Icons.checkroom_rounded),
    ('kazak', Icons.checkroom_rounded),
    ('atki', Icons.checkroom_rounded),
    ('kitap', Icons.menu_book_rounded),
    ('defter', Icons.menu_book_rounded),
    ('kalem', Icons.edit_rounded),
    ('saat', Icons.watch_rounded),
    ('gozluk', Icons.visibility_rounded),
    ('kolye', Icons.diamond_rounded),
    ('yuzuk', Icons.diamond_rounded),
    ('bileklik', Icons.diamond_rounded),
    ('bisiklet', Icons.pedal_bike_rounded),
    ('matara', Icons.local_drink_rounded),
    ('termos', Icons.local_drink_rounded),
  ];
}

/// Kampüste sık kullanılan yerler. İlan formunda hızlı seçim için gösterilir.
class CampusPlace {
  const CampusPlace(this.name, this.position);
  final String name;
  final LatLng position;

  /// Koordinatlar OpenStreetMap'teki İÜC Avcılar Yerleşkesi binalarından
  /// alınmıştır (Yemekhane ve Kantin yaklaşık konumdur).
  static const List<CampusPlace> all = [
    CampusPlace('Merkez Kütüphane', LatLng(40.98638, 28.72801)),
    CampusPlace('Yemekhane', LatLng(40.98790, 28.72560)),
    CampusPlace('Mühendislik Fakültesi A Blok', LatLng(40.99002, 28.72455)),
    CampusPlace('Mühendislik Fakültesi B Blok', LatLng(40.98907, 28.72524)),
    CampusPlace('Kantin', LatLng(40.98955, 28.72490)),
    CampusPlace('K Blok', LatLng(40.98865, 28.72381)),
    CampusPlace('Rektörlük (R Blok)', LatLng(40.98708, 28.72657)),
    CampusPlace('Spor Salonu', LatLng(40.98474, 28.72720)),
    CampusPlace('Veteriner Fakültesi', LatLng(40.99092, 28.72264)),
    CampusPlace('Ana Giriş / Güvenlik', LatLng(40.98663, 28.72638)),
  ];
}
