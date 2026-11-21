import 'package:bul_getir/data/models/category.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('başlıktaki kelime kategori ikonundan önce gelir', () {
    expect(Category.iconFor(title: 'Şemsiye', categoryId: 'accessory'), Icons.umbrella_rounded);
    expect(Category.iconFor(title: 'Laptop şarj aleti', categoryId: 'electronics'), Icons.power_rounded);
    expect(Category.iconFor(title: 'Kulaklığım kayboldu', categoryId: 'electronics'), Icons.headphones_rounded);
  });

  test('çanta, içindeki eşyadan önce eşleşir', () {
    expect(Category.iconFor(title: 'Laptop çantası', categoryId: 'bag'), Icons.backpack_rounded);
  });

  test('eşleşme yoksa kategori ikonu döner', () {
    expect(Category.iconFor(title: 'Mavi kutu', categoryId: 'keys'), Category.keys.icon);
    expect(Category.iconFor(title: '', categoryId: 'bilinmeyen'), Category.other.icon);
  });
}
