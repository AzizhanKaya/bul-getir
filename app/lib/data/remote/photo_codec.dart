import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Sıkıştırılmış fotoğraf.
class EncodedPhoto {
  const EncodedPhoto(this.bytes, this.width, this.height);

  final Uint8List bytes;
  final int width;
  final int height;

  /// Baytların base64 karşılığının uzunluğu (Firestore belge sınırı için).
  int get base64Length => base64LengthOf(bytes.length);

  static int base64LengthOf(int byteCount) => ((byteCount + 2) ~/ 3) * 4;
}

/// Fotoğraf küçültme ve JPEG'e yeniden kodlama.
///
/// Flutter yerel olarak JPEG kodlayamadığı için saf Dart `image` paketi
/// kullanılır. İşlem ağır olduğundan [shrinkInBackground] ile ayrı bir
/// isolate'te çalıştırılır. Yeniden kodlama EXIF verisini (GPS dahil) siler;
/// fotoğrafın konumu ilandaki konumdan bağımsız olarak sızdırılmaz.
class PhotoCodec {
  PhotoCodec._();

  static bool isJpeg(Uint8List b) => b.length > 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF;

  /// [shrink] işlemini arka planda çalıştırır.
  static Future<EncodedPhoto> shrinkInBackground(
    Uint8List bytes, {
    required int maxSide,
    required int quality,
    int? maxBytes,
  }) =>
      Isolate.run(() => shrink(bytes, maxSide: maxSide, quality: quality, maxBytes: maxBytes));

  /// Fotoğrafı EXIF yönüne göre döndürür, uzun kenarı en çok [maxSide]
  /// piksel olacak şekilde küçültür ve [quality] kalitesinde JPEG'e kodlar.
  /// [maxBytes] verilirse sonuç bu boyutun altına inene kadar önce kalite,
  /// sonra çözünürlük düşürülür.
  ///
  /// Çözülemeyen biçimlerde [FormatException] fırlatır.
  static EncodedPhoto shrink(
    Uint8List bytes, {
    required int maxSide,
    required int quality,
    int? maxBytes,
    int minQuality = 30,
  }) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) throw const FormatException('Fotoğraf biçimi desteklenmiyor');

    var image = img.bakeOrientation(decoded)..exif = img.ExifData();
    image = _fit(image, maxSide);

    var q = quality.clamp(minQuality, 100);
    var out = _encode(image, q);
    while (maxBytes != null && out.length > maxBytes) {
      if (q > minQuality) {
        q = math.max(minQuality, q - 10);
      } else {
        final longest = math.max(image.width, image.height);
        if (longest <= 240) break;
        image = _fit(image, (longest * 0.8).round());
      }
      out = _encode(image, q);
    }
    if (maxBytes != null && out.length > maxBytes) {
      throw const FormatException('Fotoğraf yeterince küçültülemedi');
    }
    return EncodedPhoto(out, image.width, image.height);
  }

  static Uint8List _encode(img.Image image, int quality) =>
      img.encodeJpg(image, quality: quality, chroma: img.JpegChroma.yuv420);

  static img.Image _fit(img.Image image, int maxSide) {
    final longest = math.max(image.width, image.height);
    if (longest <= maxSide) return image;
    final landscape = image.width >= image.height;
    return img.copyResize(
      image,
      width: landscape ? maxSide : null,
      height: landscape ? null : maxSide,
      interpolation: img.Interpolation.average,
    );
  }
}

/// Firestore'da satır içi saklanan fotoğraf adresleri:
/// `firestore://photos/<belgeId>?v=<sürüm>`.
///
/// Sürüm parametresi fotoğraf değiştiğinde adresin de değişmesini sağlar;
/// böylece cihazlardaki önbellek (adrese göre tutulur) eski fotoğrafı göstermez.
class InlinePhotoRef {
  InlinePhotoRef._();

  static const String prefix = 'firestore://photos/';

  static bool isInline(String? ref) => ref != null && ref.startsWith(prefix);

  static String build(String docId, {int? version}) =>
      version == null ? '$prefix$docId' : '$prefix$docId?v=$version';

  /// Adresten `photos` koleksiyonundaki belge id'sini çıkarır; geçersizse `null`.
  static String? docId(String? ref) {
    if (!isInline(ref)) return null;
    final rest = ref!.substring(prefix.length);
    final q = rest.indexOf('?');
    final id = q < 0 ? rest : rest.substring(0, q);
    if (id.isEmpty || id.contains('/')) return null;
    return id;
  }
}
