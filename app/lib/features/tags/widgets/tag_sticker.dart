import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_theme.dart';
import 'tag_qr.dart';

/// Yazdırılıp eşyaya yapıştırılan QR etiket ("sticker").
///
/// Sabit genişlikte ve her temada beyaz zemin + koyu yazı ile çizilir; böylece
/// ekrandaki görünüm ile dışa aktarılan PNG aynı olur ve kamera rahat okur.
class TagSticker extends StatelessWidget {
  const TagSticker({super.key, required this.tagId, required this.label});

  final String tagId;
  final String label;

  static const double width = 280;
  static const double qrSize = 184;

  static const Color _ink = AppColors.navyDeep;
  static const Color _muted = AppColors.inkMuted;
  static const Color _line = Color(0xFFD9DEE5);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      label: '${AppConfig.appName} QR etiketi: $label',
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(Gap.radius),
          border: Border.all(color: _line),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(height: 6, color: AppColors.lost),
            Padding(
              padding: const EdgeInsets.fromLTRB(Gap.xl, Gap.lg, Gap.xl, Gap.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _Brand(style: text.labelLarge),
                  const SizedBox(height: Gap.md),
                  Text(
                    'Bu eşyayı bulduysan okut',
                    textAlign: TextAlign.center,
                    style: text.titleLarge?.copyWith(
                      color: _ink,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: Gap.lg),
                  ExcludeSemantics(
                    child: TagQrCode(tagId: tagId, size: qrSize),
                  ),
                  const SizedBox(height: Gap.lg),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleMedium?.copyWith(color: _ink, fontWeight: FontWeight.w700, height: 1.25),
                  ),
                  const SizedBox(height: Gap.md),
                  Container(height: 1, color: _line),
                  const SizedBox(height: Gap.sm),
                  _Hint(style: text.bodySmall?.copyWith(color: _muted, fontSize: 11.5, height: 1.3)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Kamera ile okut veya Bul-Getir → QR okut". Ok işareti her yazı tipinde
/// bulunmadığından (dışa aktarılan PNG dahil) simge olarak çizilir.
class _Hint extends StatelessWidget {
  const _Hint({this.style});
  final TextStyle? style;

  static const String text = 'Kamera ile okut veya Bul-Getir → QR okut';

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          children: [
            const TextSpan(text: 'Kamera ile okut veya Bul-Getir '),
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Icon(Icons.arrow_forward_rounded, size: (style?.fontSize ?? 12) + 1, color: style?.color),
            ),
            const TextSpan(text: ' QR okut'),
          ],
        ),
        textAlign: TextAlign.center,
        style: style,
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand({this.style});
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(color: AppColors.navy, borderRadius: BorderRadius.circular(6)),
          child: const Icon(Icons.travel_explore_rounded, size: 14, color: Colors.white),
        ),
        const SizedBox(width: Gap.sm),
        Text(
          AppConfig.appName,
          style: style?.copyWith(color: AppColors.navy, fontWeight: FontWeight.w800, letterSpacing: 0.2),
        ),
      ],
    );
  }
}
