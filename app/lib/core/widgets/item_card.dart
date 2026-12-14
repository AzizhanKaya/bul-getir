import 'package:material_ui/material_ui.dart';

import '../../data/models/item.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'app_icons.dart';
import 'badges.dart';
import 'item_photo.dart';

/// İlan satırı (Sahibinden/letgo yoğunluğu, iOS liste düzeni): solda 80 pt
/// fotoğraf, sağda başlık, yer ve tür etiketiyle tarih. Düz listede alt
/// ayırıcıyla, gruplu bölümde ayırıcısız kullanılır.
class ItemCard extends StatelessWidget {
  const ItemCard({
    super.key,
    required this.item,
    this.onTap,
    this.showType = true,
    this.trailing,
    this.subtitle,
    this.separator = true,
    this.highlight = false,
  });

  final Item item;
  final VoidCallback? onTap;

  /// Tür etiketini (Kayıp/Bulundu) göster.
  final bool showType;
  final Widget? trailing;

  /// Yer adı yerine gösterilecek alt satır (ör. eşleşme gerekçesi).
  final String? subtitle;

  /// Satırın altında (fotoğraf hizasından başlayan) ayırıcı çizgi.
  final bool separator;

  /// Yeni eşleşme gibi, açılana kadar vurgulanan satır.
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final resolved = item.status == ItemStatus.resolved;
    final hasPlace = item.locationName.isNotEmpty;
    final place = hasPlace ? item.locationName : 'Yer belirtilmedi';

    return Semantics(
      button: onTap != null,
      label: '${item.type.label}: ${item.title}, $place, ${Fmt.relativeDay(item.eventDate)}'
          '${resolved ? ', teslim edildi' : ''}',
      excludeSemantics: true,
      child: Material(
        color: highlight ? p.matchSoft : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.only(left: Gap.page),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Gap.md),
                  child: Opacity(
                    opacity: resolved ? 0.5 : 1,
                    child: Hero(
                      tag: 'item-photo-${item.id}',
                      child: ItemPhoto(item: item, size: Gap.thumb, borderRadius: Gap.radiusSm),
                    ),
                  ),
                ),
                const SizedBox(width: Gap.md),
                Expanded(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: separator
                          ? Border(bottom: BorderSide(color: p.separator, width: 0.5))
                          : null,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(0, Gap.md, Gap.page, Gap.md),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: Gap.thumb),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    item.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.headline.copyWith(
                                      color: resolved ? p.secondaryLabel : p.label,
                                    ),
                                  ),
                                ),
                                if (item.syncStatus != SyncStatus.synced) ...[
                                  const SizedBox(width: Gap.xs),
                                  const PendingBadge(),
                                ],
                                if (trailing != null) ...[const SizedBox(width: Gap.xs), trailing!],
                              ],
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                // Yer girilmemişse iğne gösterilmez; kategori yer gibi sunulmaz.
                                if (hasPlace || subtitle != null) ...[
                                  Icon(AppIcons.place, size: 13, color: p.secondaryLabel),
                                  const SizedBox(width: 3),
                                ],
                                Expanded(
                                  child: Text(
                                    subtitle ?? place,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.subheadline.copyWith(
                                      color: hasPlace || subtitle != null ? p.secondaryLabel : p.tertiaryLabel,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: Gap.sm),
                            Wrap(
                              spacing: Gap.sm,
                              runSpacing: Gap.xs,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if (resolved)
                                  StatusBadge(item.status, dense: true)
                                else if (showType)
                                  TypeBadge(item.type, dense: true),
                                Text(Fmt.relativeDay(item.eventDate),
                                    style: AppText.footnote.copyWith(color: p.secondaryLabel)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
