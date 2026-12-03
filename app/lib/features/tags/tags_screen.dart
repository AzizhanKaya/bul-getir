import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/badges.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/models/category.dart';
import '../../data/models/item.dart' show SyncStatus;
import '../../data/models/qr_tag.dart';
import '../../data/repositories/tag_repository.dart';
import 'widgets/tag_qr.dart';
import '../../core/widgets/glyph_icon.dart';

/// "QR etiketlerim": kullanıcının oluşturduğu etiketler.
class TagsScreen extends StatefulWidget {
  const TagsScreen({super.key});

  @override
  State<TagsScreen> createState() => _TagsScreenState();
}

class _TagsScreenState extends State<TagsScreen> {
  late final Stream<List<QrTag>> _tags;

  @override
  void initState() {
    super.initState();
    _tags = context.read<TagRepository>().watchMyTags();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<QrTag>>(
      stream: _tags,
      builder: (context, snap) {
        final tags = snap.data;
        return Scaffold(
          appBar: AppBar(
            title: const Text('QR etiketlerim'),
            actions: [
              IconButton(
                tooltip: 'QR okut',
                icon: const Icon(Icons.qr_code_scanner_rounded),
                onPressed: () => context.push('/scan'),
              ),
              const SizedBox(width: Gap.xs),
            ],
          ),
          // Boş listede oluşturma düğmesi zaten ortada; FAB tekrar etmesin.
          floatingActionButton: tags == null || tags.isEmpty
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => context.push('/tags/new'),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Yeni etiket'),
                ),
          body: CustomScrollView(
            slivers: [
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(Gap.lg, Gap.sm, Gap.lg, Gap.lg),
                sliver: SliverToBoxAdapter(child: _Explainer()),
              ),
              if (snap.hasError)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    icon: Icons.error_outline_rounded,
                    title: 'Etiketler yüklenemedi',
                    message: '${snap.error}',
                    color: AppColors.danger,
                  ),
                )
              else if (tags == null)
                const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator()))
              else if (tags.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    icon: Icons.qr_code_2_rounded,
                    title: 'Henüz etiketin yok',
                    message: 'Çantan, anahtarlığın ya da laptopun için ilk etiketini oluştur.',
                    action: FilledButton.icon(
                      onPressed: () => context.push('/tags/new'),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Etiket oluştur'),
                    ),
                  ),
                )
              else
                SliverPadding(
                  // Alttaki boşluk, son kartın FAB'ın altında kalmaması için.
                  padding: const EdgeInsets.fromLTRB(Gap.lg, 0, Gap.lg, 96),
                  sliver: SliverList.separated(
                    itemCount: tags.length,
                    separatorBuilder: (_, _) => const SizedBox(height: Gap.sm),
                    itemBuilder: (context, i) =>
                        TagTile(tag: tags[i], onTap: () => context.push('/tags/${tags[i].id}')),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Explainer extends StatelessWidget {
  const _Explainer();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(Gap.lg),
      decoration: BoxDecoration(color: scheme.tertiaryContainer, borderRadius: BorderRadius.circular(Gap.radius)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.found.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(Gap.radiusSm),
            ),
            child: const Icon(Icons.qr_code_2_rounded, color: AppColors.found),
          ),
          const SizedBox(width: Gap.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Eşyan kaybolursa haberin olsun', style: theme.textTheme.titleSmall),
                const SizedBox(height: Gap.xs),
                Text(
                  'Eşyalarına QR etiket yapıştır. Bulan kişi okutunca sana haber gelir; numaran gizli kalır.',
                  style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onTertiaryContainer),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Etiket listesi satırı: QR önizlemesi, ad, kategori, tarih ve durum.
class TagTile extends StatelessWidget {
  const TagTile({super.key, required this.tag, this.onTap});

  final QrTag tag;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final category = Category.byId(tag.category);
    return Semantics(
      button: onTap != null,
      label: 'QR etiket: ${tag.label}, ${category.name}${tag.isActive ? '' : ', devre dışı'}',
      excludeSemantics: true,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(Gap.md),
            child: Row(
              children: [
                TagQrThumbnail(tagId: tag.id, dimmed: !tag.isActive),
                const SizedBox(width: Gap.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              tag.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: tag.isActive ? null : muted,
                              ),
                            ),
                          ),
                          if (tag.syncStatus != SyncStatus.synced) ...[
                            const SizedBox(width: Gap.xs + 2),
                            const PendingBadge(),
                          ],
                        ],
                      ),
                      const SizedBox(height: Gap.xs),
                      Row(
                        children: [
                          GlyphIcon(category.glyph, size: 15, color: muted),
                          const SizedBox(width: Gap.xs),
                          Flexible(
                            child: Text(
                              '${category.name} · ${Fmt.relativeDay(tag.createdAt)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                            ),
                          ),
                        ],
                      ),
                      if (!tag.isActive) ...[const SizedBox(height: Gap.sm), const _InactivePill()],
                    ],
                  ),
                ),
                const SizedBox(width: Gap.xs),
                Icon(Icons.chevron_right_rounded, color: muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InactivePill extends StatelessWidget {
  const _InactivePill();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Gap.sm, vertical: 3),
      decoration: BoxDecoration(color: scheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.pause_circle_outline_rounded, size: 13, color: scheme.onSurfaceVariant),
          const SizedBox(width: Gap.xs),
          Text(
            'Devre dışı',
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
