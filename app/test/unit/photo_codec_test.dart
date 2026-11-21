import 'dart:math';
import 'dart:typed_data';

import 'package:bul_getir/data/remote/photo_codec.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// Sıkıştırılması zor (gürültülü) bir test fotoğrafı.
img.Image _noise(int w, int h, {int seed = 1}) {
  final rnd = Random(seed);
  final image = img.Image(width: w, height: h);
  for (final p in image) {
    p
      ..r = rnd.nextInt(256)
      ..g = rnd.nextInt(256)
      ..b = rnd.nextInt(256);
  }
  return image;
}

void main() {
  test('büyük fotoğraf küçültülür ve satır içi sınırın altına iner', () {
    final source = img.encodeJpg(_noise(2000, 1500), quality: 95);
    final out = PhotoCodec.shrink(source, maxSide: 900, quality: 55, maxBytes: 450 * 1024);
    expect(PhotoCodec.isJpeg(out.bytes), isTrue);
    expect(max(out.width, out.height), lessThanOrEqualTo(900));
    expect(out.width / out.height, closeTo(2000 / 1500, 0.01));
    expect(out.bytes.length, lessThanOrEqualTo(450 * 1024));
    expect(out.base64Length, lessThanOrEqualTo(600 * 1024));
  });

  test('dikey fotoğrafta uzun kenar sınırlanır', () {
    final source = img.encodeJpg(_noise(600, 1200), quality: 80);
    final out = PhotoCodec.shrink(source, maxSide: 900, quality: 55);
    expect(out.height, 900);
    expect(out.width, 450);
  });

  test('küçük fotoğraf büyütülmez, PNG de JPEG olur', () {
    final source = img.encodePng(_noise(320, 240));
    final out = PhotoCodec.shrink(source, maxSide: 900, quality: 70);
    expect(out.width, 320);
    expect(out.height, 240);
    expect(PhotoCodec.isJpeg(out.bytes), isTrue);
  });

  test('EXIF yönü uygulanır ve EXIF silinir', () {
    final image = _noise(200, 100)..exif.imageIfd.orientation = 6;
    final source = img.encodeJpg(image, quality: 90);
    final out = PhotoCodec.shrink(source, maxSide: 900, quality: 70);
    expect(out.width, 100);
    expect(out.height, 200);
    final decoded = img.decodeJpg(out.bytes)!;
    expect(decoded.exif.imageIfd.hasOrientation, isFalse);
  });

  test('sınır çok küçükse kalite ve çözünürlük düşürülür', () {
    final source = img.encodeJpg(_noise(1200, 900), quality: 90);
    final out = PhotoCodec.shrink(source, maxSide: 1200, quality: 90, maxBytes: 40 * 1024);
    expect(out.bytes.length, lessThanOrEqualTo(40 * 1024));
    expect(out.width, lessThan(1200));
  });

  test('ulaşılamayan sınırda ve geçersiz veride FormatException', () {
    final source = img.encodeJpg(_noise(400, 300), quality: 90);
    expect(() => PhotoCodec.shrink(source, maxSide: 400, quality: 50, maxBytes: 100),
        throwsA(isA<FormatException>()));
    expect(() => PhotoCodec.shrink(Uint8List.fromList([1, 2, 3, 4]), maxSide: 100, quality: 50),
        throwsA(isA<FormatException>()));
  });

  test('arka planda (isolate) çalışır', () async {
    final source = img.encodeJpg(_noise(1000, 800), quality: 80);
    final out = await PhotoCodec.shrinkInBackground(source, maxSide: 500, quality: 60);
    expect(out.width, 500);
  });

  group('InlinePhotoRef', () {
    test('adres üretir ve belge id\'sini çıkarır', () {
      final ref = InlinePhotoRef.build('abc-123', version: 42);
      expect(ref, 'firestore://photos/abc-123?v=42');
      expect(InlinePhotoRef.isInline(ref), isTrue);
      expect(InlinePhotoRef.docId(ref), 'abc-123');
      expect(InlinePhotoRef.docId('firestore://photos/abc-123'), 'abc-123');
    });

    test('geçersiz adresler', () {
      expect(InlinePhotoRef.docId('https://example.com/a.jpg'), isNull);
      expect(InlinePhotoRef.docId('firestore://photos/'), isNull);
      expect(InlinePhotoRef.docId('firestore://photos/a/b'), isNull);
      expect(InlinePhotoRef.docId(null), isNull);
    });
  });
}
