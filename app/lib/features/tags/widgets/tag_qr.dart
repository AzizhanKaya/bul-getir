import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_theme.dart';

/// Etiketin QR kodu. Okunabilirlik için tema ne olursa olsun siyah modüller
/// ve beyaz zemin kullanılır; hata düzeltme seviyesi Q.
class TagQrCode extends StatelessWidget {
  const TagQrCode({super.key, required this.tagId, required this.size, this.padding = EdgeInsets.zero});

  final String tagId;
  final double size;
  final EdgeInsets padding;

  static const Color moduleColor = Colors.black;

  @override
  Widget build(BuildContext context) {
    return QrImageView(
      data: AppConfig.tagUri(tagId),
      size: size,
      padding: padding,
      backgroundColor: Colors.white,
      errorCorrectionLevel: QrErrorCorrectLevel.Q,
      semanticsLabel: 'Etiketin QR kodu',
      eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: moduleColor),
      dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: moduleColor),
    );
  }
}

/// Listelerde kullanılan küçük QR önizlemesi (beyaz kutu içinde).
class TagQrThumbnail extends StatelessWidget {
  const TagQrThumbnail({super.key, required this.tagId, this.size = 36, this.dimmed = false});

  final String tagId;
  final double size;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final inset = (size * 0.09).roundToDouble();
    return Opacity(
      opacity: dimmed ? 0.4 : 1,
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(inset),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: p.separator, width: 0.5),
        ),
        child: ExcludeSemantics(
          child: TagQrCode(tagId: tagId, size: size - inset * 2 - 1),
        ),
      ),
    );
  }
}
