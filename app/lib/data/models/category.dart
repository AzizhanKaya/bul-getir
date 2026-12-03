import 'package:latlong2/latlong.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/glyph_icon.dart';
import 'item.dart';

/// Eşya kategorisi. Liste sabittir; SQLite `categories` tablosuna da yazılır.
class Category {
  const Category(this.id, this.name, this.glyph, this.examples);

  final String id;
  final String name;

  /// SF Symbols çizgisindeki ikon (bkz. `ItemGlyphs`).
  final AppGlyph glyph;

  /// Eşleştirmede kullanılan örnek anahtar kelimeler (normalize edilmiş).
  final List<String> examples;

  static const electronics = Category('electronics', 'Elektronik',
      ItemGlyphs.electronics, ['telefon', 'kulaklik', 'laptop', 'sarj', 'airpods', 'tablet', 'powerbank']);
  static const wallet = Category('wallet', 'Cüzdan',
      ItemGlyphs.wallet, ['cuzdan', 'kartlik', 'para']);
  static const card = Category('card', 'Kart / Kimlik',
      ItemGlyphs.card, ['ogrenci', 'kart', 'kimlik', 'ehliyet', 'istanbulkart']);
  static const keys = Category('keys', 'Anahtar',
      ItemGlyphs.keys, ['anahtar', 'anahtarlik', 'kilit']);
  static const clothing = Category('clothing', 'Giyim',
      ItemGlyphs.clothing, ['mont', 'ceket', 'kazak', 'atki', 'bere', 'eldiven']);
  static const bag = Category('bag', 'Çanta',
      ItemGlyphs.bag, ['canta', 'sirt', 'laptop', 'bez']);
  static const books = Category('books', 'Kitap / Kırtasiye',
      ItemGlyphs.books, ['kitap', 'defter', 'kalem', 'not', 'hesap']);
  static const accessory = Category('accessory', 'Aksesuar',
      ItemGlyphs.accessory, ['saat', 'gozluk', 'kolye', 'yuzuk', 'bileklik', 'semsiye']);
  static const other = Category('other', 'Diğer',
      ItemGlyphs.other, []);

  static const List<Category> all = [
    electronics, wallet, card, keys, clothing, bag, books, accessory, other,
  ];

  static Category byId(String? id) =>
      all.firstWhere((c) => c.id == id, orElse: () => other);

  /// Başlıktaki kelimelere göre daha belirgin bir ikon seçer (fotoğrafsız
  /// ilanlarda yer tutucu olarak). Eşleşme yoksa kategori ikonu döner.
  /// Kelime kökleriyle karşılaştırılır: "kulaklığım" → `kulakl`.
  static AppGlyph glyphFor({required String title, required String categoryId}) {
    final words = Item.keywordsFor(title);
    for (final (stem, glyph) in _titleGlyphs) {
      if (words.any((w) => w.startsWith(stem))) return glyph;
    }
    return byId(categoryId).glyph;
  }

  static AppGlyph glyphForItem(Item item) =>
      glyphFor(title: item.title, categoryId: item.category);

  // Sıra önemli: "laptop çantası" önce çanta olarak eşleşir.
  static const List<(String, AppGlyph)> _titleGlyphs = [
    ('canta', ItemGlyphs.bag),
    ('semsiye', ItemGlyphs.umbrella),
    ('kulakl', ItemGlyphs.electronics),
    ('airpod', ItemGlyphs.electronics),
    ('telefon', ItemGlyphs.phone),
    ('iphone', ItemGlyphs.phone),
    ('tablet', ItemGlyphs.phone),
    ('ipad', ItemGlyphs.phone),
    ('sarj', ItemGlyphs.charger),
    ('adaptor', ItemGlyphs.charger),
    ('powerbank', ItemGlyphs.charger),
    ('laptop', ItemGlyphs.laptop),
    ('bilgisayar', ItemGlyphs.laptop),
    ('anahtar', ItemGlyphs.keys),
    ('cuzdan', ItemGlyphs.wallet),
    ('kimlik', ItemGlyphs.card),
    ('kart', ItemGlyphs.creditCard),
    ('ehliyet', ItemGlyphs.card),
    ('mont', ItemGlyphs.clothing),
    ('ceket', ItemGlyphs.clothing),
    ('kazak', ItemGlyphs.clothing),
    ('atki', ItemGlyphs.clothing),
    ('kitap', ItemGlyphs.books),
    ('defter', ItemGlyphs.books),
    ('kalem', ItemGlyphs.pen),
    ('saat', ItemGlyphs.watch),
    ('gozluk', ItemGlyphs.glasses),
    ('kolye', ItemGlyphs.jewelry),
    ('yuzuk', ItemGlyphs.jewelry),
    ('bileklik', ItemGlyphs.jewelry),
    ('matara', ItemGlyphs.bottle),
    ('termos', ItemGlyphs.bottle),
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
