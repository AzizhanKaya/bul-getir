import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../data/models/qr_tag.dart';

/// Ekrandaki etiketi ([RepaintBoundary]) PNG'ye çevirip paylaşım menüsünü açar.
/// Paylaşım menüsünden "Görüntüyü Kaydet", AirDrop, yazdırma vb. seçilebilir.
class StickerExporter {
  StickerExporter._();

  /// [boundaryKey] bir [RepaintBoundary]'ye verilmiş olmalı. Baskı için
  /// yüksek çözünürlük kullanılır (300 pt genişlik × 4 = 1200 px).
  static Future<Uint8List> capturePng(GlobalKey boundaryKey, {double pixelRatio = 4}) async {
    final boundary = boundaryKey.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) {
      throw StateError('Etiket henüz çizilmedi.');
    }
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('PNG oluşturulamadı.');
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  static Future<File> writeTemp(Uint8List bytes, String fileName) async {
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, fileName));
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  /// Etiketi PNG olarak paylaşır. [origin] iPad'de paylaşım balonunun
  /// konumudur (genellikle basılan düğmenin alanı).
  static Future<ShareResult> share({required GlobalKey boundaryKey, required QrTag tag, Rect? origin}) async {
    final bytes = await capturePng(boundaryKey);
    final file = await writeTemp(bytes, 'bul-getir-etiket-${tag.id}.png');
    return SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'image/png')],
        text: '"${tag.label}" için Bul-Getir QR etiketi. Yazdırıp eşyanıza yapıştırın.',
        subject: 'Bul-Getir QR etiketi',
        sharePositionOrigin: origin,
      ),
    );
  }

  /// Bir widget'ın ekrandaki alanı (paylaşım balonu konumu için).
  static Rect? originOf(BuildContext context) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }
}
