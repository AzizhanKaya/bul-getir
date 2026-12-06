import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icons.dart';
import 'tag_qr.dart';

/// Yazdırılıp eşyaya yapıştırılan QR etiket, Cüzdan kartı düzeninde: üstte
/// vurgu renginde şerit, altında eşyanın adı, sahibinin notu ve büyük QR kod.
///
/// Sabit genişlikte ve temadan bağımsız renklerle çizilir (gövde her zaman
/// beyaz); böylece ekrandaki görünüm ile dışa aktarılan PNG aynı olur ve
/// kamera koyu görünümde de rahat okur.
class TagSticker extends StatelessWidget {
  const TagSticker({super.key, required this.tagId, required this.label, this.note = ''});

  final String tagId;
  final String label;

  /// Sahibinin bulan kişiye notu (boşsa gösterilmez).
  final String note;

  static const double width = 300;
  static const double qrSize = 196;
  static const double stripHeight = 44;

  /// Temadan bağımsız renkler (açık görünüm değerleri).
  static const AppPalette _ink = AppPalette.light;
  static const Color _body = Colors.white;

  @override
  Widget build(BuildContext context) {
    final trimmedNote = note.trim();
    return Semantics(
      container: true,
      label: '${AppConfig.appName} QR etiketi: $label${trimmedNote.isEmpty ? '' : '. $trimmedNote'}',
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: _body,
          borderRadius: BorderRadius.circular(Gap.radiusLg),
          border: Border.all(color: _ink.label.withValues(alpha: 0.1), width: 0.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: stripHeight,
              color: _ink.tint,
              padding: const EdgeInsets.symmetric(horizontal: Gap.lg),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      AppConfig.appName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.headline.copyWith(color: _ink.onTint),
                    ),
                  ),
                  const SizedBox(width: Gap.sm),
                  Text(
                    'QR etiket',
                    maxLines: 1,
                    style: AppText.subheadline.copyWith(color: _ink.onTint.withValues(alpha: 0.85)),
                  ),
                ],
              ),
            ),
            ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Gap.lg, 14, Gap.lg, Gap.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.title2.copyWith(color: _ink.label),
                    ),
                    if (trimmedNote.isNotEmpty) ...[
                      const SizedBox(height: Gap.xs),
                      Text(
                        trimmedNote,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.footnote.copyWith(color: _ink.secondaryLabel),
                      ),
                    ],
                    const SizedBox(height: Gap.lg),
                    Center(child: TagQrCode(tagId: tagId, size: qrSize)),
                    const SizedBox(height: Gap.md),
                    Center(child: _Hint(style: AppText.caption1.copyWith(color: _ink.secondaryLabel))),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Kamera ile okutun veya Bul-Getir › QR okut". Ok işareti her yazı tipinde
/// bulunmadığından (dışa aktarılan PNG dahil) simge olarak çizilir.
class _Hint extends StatelessWidget {
  const _Hint({required this.style});
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          const TextSpan(text: 'Kamera ile okutun veya ${AppConfig.appName} '),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Icon(AppIcons.forward, size: (style.fontSize ?? 12) - 1, color: style.color),
          ),
          const TextSpan(text: ' QR okut'),
        ],
      ),
      textAlign: TextAlign.center,
      style: style,
    );
  }
}
