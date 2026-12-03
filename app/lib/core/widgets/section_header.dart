import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'grouped.dart';

/// iOS liste bölüm başlığı: küçük, büyük harfli, ikincil renk; isteğe bağlı sağ eylem.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.padding});
  final String title;
  final Widget? action;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Padding(
      padding: padding ?? const EdgeInsets.fromLTRB(Gap.page + Gap.lg, Gap.xl, Gap.page, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Text(trUpper(title), style: AppText.footnote.copyWith(color: p.secondaryLabel)),
          ),
          ?action,
        ],
      ),
    );
  }
}
