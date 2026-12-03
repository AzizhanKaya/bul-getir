import 'package:bul_getir/data/models/category.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bul_getir/core/widgets/app_icons.dart';

void main() {
  test('başlıktaki kelime kategori ikonundan önce gelir', () {
    expect(Category.glyphFor(title: 'Şemsiye', categoryId: 'accessory'), ItemGlyphs.umbrella);
    expect(Category.glyphFor(title: 'Laptop şarj aleti', categoryId: 'electronics'), ItemGlyphs.charger);
    expect(Category.glyphFor(title: 'Kulaklığım kayboldu', categoryId: 'electronics'), ItemGlyphs.electronics);
  });

  test('çanta, içindeki eşyadan önce eşleşir', () {
    expect(Category.glyphFor(title: 'Laptop çantası', categoryId: 'bag'), ItemGlyphs.bag);
  });

  test('eşleşme yoksa kategori ikonu döner', () {
    expect(Category.glyphFor(title: 'Mavi kutu', categoryId: 'keys'), Category.keys.glyph);
    expect(Category.glyphFor(title: '', categoryId: 'bilinmeyen'), Category.other.glyph);
  });
}
