import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator, CupertinoListTileChevron;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/badges.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/ios_page.dart';
import '../../core/widgets/item_photo.dart';
import '../../data/models/item.dart';
import '../../data/repositories/item_repository.dart';
import 'profile_widgets.dart';
import 'swipe_background.dart';

/// Yalnızca bu cihazda saklanan, henüz yayınlanmamış ilanlar.
class DraftsScreen extends StatefulWidget {
  const DraftsScreen({super.key});

  @override
  State<DraftsScreen> createState() => _DraftsScreenState();
}

class _DraftsScreenState extends State<DraftsScreen> {
  late final Stream<List<Item>> _drafts;

  /// Silinmek üzere gizlenen taslaklar ("Geri al" süresi dolunca silinir).
  final _hidden = <String>{};

  @override
  void initState() {
    super.initState();
    _drafts = context.read<ItemRepository>().watchDrafts();
  }

  void _open(Item item) {
    context.push('/items/new?type=${item.type.value}&draft=${item.id}');
  }

  void _delete(Item item) {
    final repo = context.read<ItemRepository>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _hidden.add(item.id));
    messenger.hideCurrentSnackBar();
    final controller = messenger.showSnackBar(SnackBar(
      content: const Text('Taslak silindi'),
      persist: false,
      action: SnackBarAction(
        label: 'Geri al',
        onPressed: () {
          if (mounted) setState(() => _hidden.remove(item.id));
        },
      ),
    ));
    // Geri alınmazsa SnackBar kapanınca gerçekten sil.
    controller.closed.then((reason) async {
      if (reason == SnackBarClosedReason.action) return;
      try {
        await repo.delete(item);
      } catch (e) {
        if (mounted) setState(() => _hidden.remove(item.id));
        messenger.showSnackBar(const SnackBar(content: Text('Taslak silinemedi. Lütfen tekrar deneyin.')));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return InlinePage(
      title: 'Taslaklar',
      grouped: false,
      body: StreamBuilder<List<Item>>(
        stream: _drafts,
        builder: (context, snap) {
          if (snap.hasError) {
            return const ScrollableEmpty(
              child: EmptyState(
                icon: AppIcons.warning,
                title: 'Taslaklar yüklenemedi',
                message: 'Uygulamayı kapatıp açtıktan sonra tekrar deneyin.',
              ),
            );
          }
          if (!snap.hasData) return const Center(child: CupertinoActivityIndicator());
          final drafts = snap.data!.where((d) => !_hidden.contains(d.id)).toList();
          if (drafts.isEmpty) {
            return const ScrollableEmpty(
              child: EmptyState(
                icon: AppIcons.drafts,
                title: 'Taslak yok',
                message: 'İlan formunda taslak olarak kaydettikleriniz burada durur. '
                    'İnternet bağlantısı olmadan da kaydedebilirsiniz.',
              ),
            );
          }
          return ListView.builder(
            padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + Gap.lg),
            itemCount: drafts.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, Gap.sm),
                  child: Text(
                    'Taslaklar yalnızca bu cihazda saklanır. Silmek için sola kaydırın.',
                    style: AppText.footnote.copyWith(color: p.secondaryLabel),
                  ),
                );
              }
              final item = drafts[i - 1];
              return Dismissible(
                key: ValueKey('draft-${item.id}'),
                direction: DismissDirection.endToStart,
                background: const SwipeBackground(icon: AppIcons.delete, label: 'Sil'),
                onDismissed: (_) => _delete(item),
                child: _DraftRow(item: item, separator: i < drafts.length, onTap: () => _open(item)),
              );
            },
          );
        },
      ),
    );
  }
}

/// Taslak satırı: küçük resim, başlık, tür etiketi ve son düzenleme zamanı.
class _DraftRow extends StatelessWidget {
  const _DraftRow({required this.item, required this.separator, required this.onTap});

  final Item item;
  final bool separator;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final untitled = item.title.trim().isEmpty;
    final title = untitled ? 'Başlıksız taslak' : item.title;
    final edited = 'Düzenlendi: ${Fmt.chatTime(item.updatedAt)}';
    return Semantics(
      button: true,
      label: '$title, ${item.type.label} taslağı, $edited',
      excludeSemantics: true,
      child: Material(
        color: p.background,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.only(left: Gap.page),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: ItemPhoto(item: item, size: 60, borderRadius: Gap.radiusSm),
                ),
                const SizedBox(width: Gap.md),
                Expanded(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: separator ? Border(bottom: BorderSide(color: p.separator, width: 0.5)) : null,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 80),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(0, 10, 14, 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.headline.copyWith(
                                      color: untitled ? p.secondaryLabel : p.label,
                                    ),
                                  ),
                                  const SizedBox(height: Gap.xs + 2),
                                  Wrap(
                                    spacing: Gap.sm,
                                    runSpacing: Gap.xs,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      TypeBadge(item.type, dense: true),
                                      Text(edited, style: AppText.footnote.copyWith(color: p.secondaryLabel)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: Gap.sm),
                            const CupertinoListTileChevron(),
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
