import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/section_header.dart';

/// Türkçe büyük harf: "i" → "İ", "ı" → "I".
///
/// `String.toUpperCase` "Bildirimler" kelimesini "BILDIRIMLER" yapar; bölüm
/// başlıklarına bu fonksiyondan geçmiş metin verilir.
String trUpper(String s) => s.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();

/// Liste içi bölüm başlığı (sayfa kenar boşluğu zaten verilmiş listeler için).
class GroupHeader extends StatelessWidget {
  const GroupHeader(this.title, {super.key, this.first = false});

  final String title;
  final bool first;

  @override
  Widget build(BuildContext context) {
    return SectionHeader(
      trUpper(title),
      padding: EdgeInsets.fromLTRB(Gap.xs, first ? Gap.sm : Gap.xl, Gap.xs, Gap.sm),
    );
  }
}

/// Kenarlıklı kart içinde, aralarında ince çizgi olan satırlar.
class ProfileGroup extends StatelessWidget {
  const ProfileGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(indent: Gap.lg + 36 + Gap.lg),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// İkonlu gezinme satırı.
class ProfileTile extends StatelessWidget {
  const ProfileTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.color,
    this.showChevron = true,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// İkon ve başlık rengi (ör. çıkış için kırmızı).
  final Color? color;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = color ?? scheme.primary;
    return ListTile(
      onTap: onTap,
      minTileHeight: 56,
      leading: TileIcon(icon, color: accent),
      title: Text(title, style: color != null ? TextStyle(color: color) : null),
      subtitle: subtitle != null ? Text(subtitle!) : null,
      trailing: (trailing == null && !showChevron)
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ?trailing,
                if (showChevron) ...[
                  const SizedBox(width: Gap.xs),
                  Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
                ],
              ],
            ),
    );
  }
}

/// Satır başındaki renkli kare ikon.
class TileIcon extends StatelessWidget {
  const TileIcon(this.icon, {super.key, this.color});

  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final accent = color ?? Theme.of(context).colorScheme.primary;
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(Gap.radiusSm),
      ),
      child: Icon(icon, size: 20, color: accent),
    );
  }
}

/// Satır sonundaki sayı: sıfırsa gizlenir. [highlight] ise rozet olarak gösterilir.
class CountLabel extends StatelessWidget {
  const CountLabel(this.count, {super.key, this.highlight = false});

  final int count;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    final text = count > 99 ? '99+' : '$count';
    if (highlight) {
      return Badge(
        label: Text(text),
        largeSize: 20,
        padding: const EdgeInsets.symmetric(horizontal: 6),
      );
    }
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
