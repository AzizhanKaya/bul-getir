import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'glyph_icon.dart';
import 'illustration.dart';

/// iOS "içerik yok" görünümü: illüstrasyon (yoksa ikon), başlık, açıklama, eylem.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
    this.color,
    this.illustration,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  /// İkonun anlam rengi (verilmezse ikincil metin rengi).
  final Color? color;

  /// Varsa bu illüstrasyon gösterilir; dosyası yoksa [icon] kullanılır.
  final Illustrations? illustration;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Gap.xxl, vertical: Gap.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (illustration != null)
              Illustration(illustration!, fallback: AppGlyph.icon(icon), height: 132, tint: color)
            else
              Icon(icon, size: 52, color: color ?? p.tertiaryLabel),
            const SizedBox(height: Gap.lg),
            Text(title, textAlign: TextAlign.center, style: AppText.title3.copyWith(color: p.label)),
            if (message != null) ...[
              const SizedBox(height: Gap.sm),
              Text(message!,
                  textAlign: TextAlign.center,
                  style: AppText.subheadline.copyWith(color: p.secondaryLabel)),
            ],
            if (action != null) ...[const SizedBox(height: Gap.xl), action!],
          ],
        ),
      ),
    );
  }
}
