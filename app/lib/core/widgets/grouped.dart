import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoListSection, CupertinoListTile, CupertinoListTileChevron;
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'glyph_icon.dart';

/// iOS Ayarlar gibi içe gömülü gruplu bölüm. [header] ve [footer] isteğe bağlı.
class GroupedSection extends StatelessWidget {
  const GroupedSection({
    super.key,
    required this.children,
    this.header,
    this.footer,
    this.margin,
    this.hasLeading = true,
  });

  final List<Widget> children;
  final String? header;
  final String? footer;
  final EdgeInsetsGeometry? margin;

  /// Satırlarda solda ikon (TileIcon) var mı; ayırıcı çizgi başlık hizasından başlar.
  final bool hasLeading;

  // Hücre metni: 16 (kenar) + 16 (hücre içi) = 32. Bölüm başlığı ve dipnot
  // CupertinoListSection'da 20'den başlar; 12 eklenerek hücre metniyle hizalanır.
  static const double _textAlign = 12;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final hasFooter = footer != null;
    return CupertinoListSection.insetGrouped(
      backgroundColor: p.groupedBackground,
      decoration: BoxDecoration(color: p.cell, borderRadius: BorderRadius.circular(Gap.radius)),
      separatorColor: p.separator,
      // Başlık hizası: ikonlu satırda 16 + 30 + 16 = 62, ikonsuzda 16.
      dividerMargin: 14,
      additionalDividerMargin: hasLeading ? 48 : 2,
      hasLeading: hasLeading,
      margin: margin ?? EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, hasFooter ? 6 : Gap.xl),
      header: header == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(left: _textAlign),
              child: Text(trUpper(header!), style: AppText.footnote.copyWith(color: p.secondaryLabel)),
            ),
      footer: !hasFooter
          ? null
          : Padding(
              padding: const EdgeInsets.only(left: _textAlign, right: _textAlign, bottom: Gap.md),
              child: Text(footer!, style: AppText.footnote.copyWith(color: p.secondaryLabel)),
            ),
      children: children,
    );
  }
}

/// Gruplu bölüm satırı: solda renkli kare ikon, başlık, alt başlık, sağda
/// değer/rozet ve ok. [onTap] yoksa ok gösterilmez.
class GroupedTile extends StatelessWidget {
  const GroupedTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.value,
    this.badge = 0,
    this.trailing,
    this.onTap,
    this.destructive = false,
    this.showChevron,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final String? value;
  final int badge;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool destructive;
  final bool? showChevron;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final chevron = showChevron ?? (onTap != null && trailing == null);
    Widget? trail;
    final parts = <Widget>[
      if (value != null) Text(value!, style: AppText.body.copyWith(color: p.secondaryLabel)),
      if (badge > 0) _CountBadge(badge),
      ?trailing,
      if (chevron) const CupertinoListTileChevron(),
    ];
    if (parts.isNotEmpty) {
      trail = Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < parts.length; i++) ...[if (i > 0) const SizedBox(width: 6), parts[i]],
      ]);
    }
    final tile = CupertinoListTile(
      backgroundColor: p.cell,
      backgroundColorActivated: p.fill,
      padding: const EdgeInsetsDirectional.fromSTEB(Gap.lg, 10, 14, 10),
      leading: leading,
      leadingSize: 30,
      title: Text(title,
          style: AppText.body.copyWith(color: destructive ? p.danger : p.label)),
      subtitle: subtitle == null
          ? null
          : Text(subtitle!, style: AppText.subheadline.copyWith(color: p.secondaryLabel)),
      trailing: trail,
      onTap: onTap,
    );
    if (onTap == null) return tile;
    // VoiceOver satırı düğme olarak okusun (CupertinoListTile bunu kendisi bildirmiyor).
    return Semantics(button: true, child: tile);
  }
}

/// iOS Ayarlar'daki renkli köşeli ikon kutusu (29 pt, köşe 7).
class TileIcon extends StatelessWidget {
  const TileIcon(this.glyph, {super.key, required this.color});
  TileIcon.icon(IconData icon, {super.key, required this.color}) : glyph = AppGlyph.icon(icon);

  final AppGlyph glyph;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 29,
      height: 29,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(7)),
      child: GlyphIcon(glyph, size: 18, color: Colors.white),
    );
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge(this.count);
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 22),
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: const Color(0xFFFF3B30), borderRadius: BorderRadius.circular(11)),
      child: Text(count > 99 ? '99+' : '$count',
          style: AppText.footnote.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
    );
  }
}

/// Türkçe büyük harf: "i" → "İ", "ı" → "I".
String trUpper(String s) => s.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();
