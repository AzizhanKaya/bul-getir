import 'package:bul_getir/core/config/app_config.dart';
import 'package:bul_getir/features/tags/tag_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const id = 'abc234defg56';

  group('AppConfig.parseTagId', () {
    test('tagUri ile üretilen bağlantı geri okunur', () {
      expect(AppConfig.tagUri(id), 'bulgetir://app/tag/$id');
      expect(AppConfig.parseTagId(AppConfig.tagUri(id)), id);
    });

    test('host biçimleri: app, eski "tag" hostu ve boş host', () {
      expect(AppConfig.parseTagId('bulgetir://app/tag/$id'), id);
      expect(AppConfig.parseTagId('bulgetir://tag/$id'), id);
      expect(AppConfig.parseTagId('bulgetir:///tag/$id'), id);
    });

    test('büyük harfli şema ve host, boşluk, sorgu ve sondaki eğik çizgi', () {
      expect(AppConfig.parseTagId('BULGETIR://APP/tag/$id'), id);
      expect(AppConfig.parseTagId('  bulgetir://app/tag/$id \n'), id);
      expect(AppConfig.parseTagId('bulgetir://app/tag/$id?kaynak=etiket'), id);
      expect(AppConfig.parseTagId('bulgetir://app/tag/$id#x'), id);
      expect(AppConfig.parseTagId('bulgetir://app/tag/$id/'), id);
    });

    test('geçersiz içerik null döner', () {
      for (final raw in [
        '',
        '   ',
        'merhaba dünya',
        id,
        'bulgetir://app/tag',
        'bulgetir://app/tag/',
        'bulgetir://app/items/$id',
        'bulgetir://app/',
        'https://app/tag/$id',
        'https://bulgetir.app/tag/$id',
        'WIFI:S:kampus;T:WPA;P:12345678;;',
        'http://[::1',
      ]) {
        expect(AppConfig.parseTagId(raw), isNull, reason: raw);
      }
    });
  });

  group('TagText.parseLink (kamera)', () {
    test('Bul-Getir bağlantısını kabul eder', () {
      expect(TagText.parseLink('bulgetir://app/tag/$id'), id);
    });

    test('yalnızca id veya rastgele metin kabul edilmez', () {
      expect(TagText.parseLink(id), isNull);
      expect(TagText.parseLink('Kütüphane wifi şifresi'), isNull);
    });

    test('id içinde kodlanmış eğik çizgi / geçersiz karakter reddedilir', () {
      expect(TagText.parseLink('bulgetir://app/tag/a%2Fbcdefgh'), isNull);
      expect(TagText.parseLink('bulgetir://app/tag/%C3%A7anta123'), isNull);
    });
  });

  group('TagText.parseInput (elle giriş)', () {
    test('tam bağlantı', () {
      expect(TagText.parseInput('bulgetir://app/tag/$id'), id);
      expect(TagText.parseInput(' bulgetir://tag/$id '), id);
    });

    test('yalnızca id (boşluklar kırpılır)', () {
      expect(TagText.parseInput(id), id);
      expect(TagText.parseInput('  $id\n'), id);
      expect(TagText.parseInput('Etiket_01-x'), 'Etiket_01-x');
    });

    test('geçersiz girişler', () {
      for (final raw in [
        '',
        '   ',
        'abc',
        'abc 234 def',
        'çanta1234',
        'https://example.com/tag/$id',
        'bulgetir://app/tag/',
        'a' * 65,
      ]) {
        expect(TagText.parseInput(raw), isNull, reason: raw);
      }
    });
  });

  group('TagText.firstName', () {
    test('yalnızca ilk ad gösterilir', () {
      expect(TagText.firstName('Azizhan Kaya'), 'Azizhan');
      expect(TagText.firstName('  Ayşe   Nur Yılmaz '), 'Ayşe');
      expect(TagText.firstName('Mehmet'), 'Mehmet');
    });

    test('ad yoksa genel ifade', () {
      expect(TagText.firstName(''), 'Etiket sahibi');
      expect(TagText.firstName('   '), 'Etiket sahibi');
    });
  });
}
