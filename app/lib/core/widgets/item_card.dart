import 'package:material_ui/material_ui.dart';

import '../../data/models/category.dart';
import '../../data/models/item.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'badges.dart';
import 'item_photo.dart';

/// İlan kartı (sunumdaki taslak): solda fotoğraf, sağda başlık, yer ve tarih.
class ItemCard extends StatelessWidget {
  const ItemCard({
    super.key,
    required this.item,
    this.onTap,
    this.showType = false,
    this.trailing,
    this.subtitle,
  });

  final Item item;
  final VoidCallback? onTap;

  /// Karışık listelerde (Profil, Favoriler) tür etiketini göster.
  final bool showType;
  final Widget? trailing;

  /// Yer adı yerine gösterilecek alt satır (ör. eşleşme gerekçesi).
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final resolved = item.status == ItemStatus.resolved;
    final place = item.locationName.isNotEmpty ? item.locationName : Category.byId(item.category).name;

    return Semantics(
      button: onTap != null,
      label: '${item.type.label}: ${item.title}, $place',
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(Gap.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Opacity(
                  opacity: resolved ? 0.55 : 1,
                  child: Hero(
                    tag: 'item-photo-${item.id}',
                    child: ItemPhoto(item: item, size: 76),
                  ),
                ),
                const SizedBox(width: Gap.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                decoration: resolved ? TextDecoration.lineThrough : null,
                                color: resolved ? muted : null,
                              ),
                            ),
                          ),
                          if (item.syncStatus != SyncStatus.synced) ...[
                            const SizedBox(width: Gap.xs),
                            const PendingBadge(),
                          ],
                          ?trailing,
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(Icons.place_outlined, size: 15, color: muted),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              subtitle ?? place,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                            ),
                          ),
                        ],
                      ),
                      if (item.description.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          item.description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                      const SizedBox(height: Gap.sm),
                      Wrap(
                        spacing: Gap.sm,
                        runSpacing: Gap.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (showType) TypeBadge(item.type, dense: true),
                          if (resolved) StatusBadge(item.status, dense: true),
                          Text(
                            Fmt.relativeDay(item.eventDate),
                            style: theme.textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ],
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
