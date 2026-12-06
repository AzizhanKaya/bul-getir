import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'glyph_icon.dart';

/// Uygulamadaki illüstrasyonlar. Görseller `assets/illustrations/<ad>.png`
/// olarak eklenir (şeffaf arka planlı, 3x). Dosya yoksa aynı yerde sade bir
/// ikon kompozisyonu gösterilir; böylece görseller sonradan eklenebilir.
enum Illustrations {
  onboardingLost('onboarding_lost'),
  onboardingFound('onboarding_found'),
  onboardingMatch('onboarding_match'),
  emptyLost('empty_lost'),
  emptyFound('empty_found'),
  emptySearch('empty_search'),
  emptyMessages('empty_messages'),
  emptyNotifications('empty_notifications'),
  emptyTags('empty_tags'),
  emptyFavorites('empty_favorites'),
  match('match'),
  tagFound('tag_found');

  const Illustrations(this.file);
  final String file;
  String get asset => 'assets/illustrations/$file.png';
}

class Illustration extends StatelessWidget {
  const Illustration(this.name, {super.key, required this.fallback, this.height = 140, this.tint});

  final Illustrations name;

  /// Görsel yokken gösterilecek glif.
  final AppGlyph fallback;
  final double height;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Image.asset(
        name.asset,
        height: height,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
        errorBuilder: (context, _, _) => _Fallback(glyph: fallback, size: height, tint: tint),
      ),
    );
  }
}

class _Fallback extends StatelessWidget {
  const _Fallback({required this.glyph, required this.size, this.tint});
  final AppGlyph glyph;
  final double size;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final c = tint ?? p.secondaryLabel;
    final d = size * 0.62;
    return Center(
      child: Container(
        width: d,
        height: d,
        decoration: BoxDecoration(
          color: tint == null ? p.tertiaryFill : tint!.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: GlyphIcon(glyph, size: d * 0.46, color: c),
      ),
    );
  }
}
