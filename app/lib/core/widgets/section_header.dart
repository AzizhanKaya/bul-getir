import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Bölüm başlığı: küçük, kalın, isteğe bağlı sağ eylem.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.padding});
  final String title;
  final Widget? action;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: padding ?? const EdgeInsets.fromLTRB(Gap.lg, Gap.xl, Gap.lg, Gap.sm),
      child: Row(
        children: [
          Expanded(
            child: Text(title.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase(),
                style: theme.textTheme.labelSmall?.copyWith(
                    letterSpacing: 0.8, fontWeight: FontWeight.w700, color: theme.colorScheme.onSurfaceVariant)),
          ),
          ?action,
        ],
      ),
    );
  }
}
