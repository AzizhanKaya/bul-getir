import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/badges.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/item_photo.dart';
import '../../data/models/item.dart';
import '../../data/repositories/item_repository.dart';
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
        messenger.showSnackBar(const SnackBar(content: Text('Taslak silinemedi. Tekrar dene.')));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Taslaklar')),
      body: StreamBuilder<List<Item>>(
        stream: _drafts,
        builder: (context, snap) {
          if (snap.hasError) {
            return const EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Taslaklar yüklenemedi',
              message: 'Biraz sonra tekrar dene.',
            );
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final drafts = snap.data!.where((d) => !_hidden.contains(d.id)).toList();
          if (drafts.isEmpty) {
            return const EmptyState(
              icon: Icons.edit_note_rounded,
              title: 'Taslak yok',
              message: 'İlan formunda taslak olarak kaydettiklerin burada durur. İnternet olmasa da kaydedebilirsin.',
            );
          }
          final theme = Theme.of(context);
          return ListView.separated(
            padding: EdgeInsets.fromLTRB(Gap.lg, Gap.xs, Gap.lg, Gap.lg + MediaQuery.paddingOf(context).bottom),
            itemCount: drafts.length + 1,
            separatorBuilder: (_, i) => SizedBox(height: i == 0 ? Gap.md : Gap.sm),
            itemBuilder: (context, i) {
              if (i == 0) {
                return Text(
                  'Taslaklar yalnızca bu cihazda saklanır. Silmek için sola kaydır.',
                  style: theme.textTheme.bodySmall,
                );
              }
              final item = drafts[i - 1];
              return Dismissible(
                key: ValueKey('draft-${item.id}'),
                direction: DismissDirection.endToStart,
                background: const SwipeBackground(icon: Icons.delete_outline_rounded, label: 'Sil'),
                onDismissed: (_) => _delete(item),
                child: _DraftTile(item: item, onTap: () => _open(item)),
              );
            },
          );
        },
      ),
    );
  }
}

class _DraftTile extends StatelessWidget {
  const _DraftTile({required this.item, required this.onTap});

  final Item item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final untitled = item.title.trim().isEmpty;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Gap.md),
          child: Row(
            children: [
              ItemPhoto(item: item, size: 60),
              const SizedBox(width: Gap.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      untitled ? 'Başlıksız taslak' : item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: untitled ? muted : null,
                        fontStyle: untitled ? FontStyle.italic : null,
                      ),
                    ),
                    const SizedBox(height: Gap.sm),
                    Wrap(
                      spacing: Gap.sm,
                      runSpacing: Gap.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        TypeBadge(item.type, dense: true),
                        Text('Düzenlendi: ${Fmt.chatTime(item.updatedAt)}', style: theme.textTheme.labelSmall),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Gap.xs),
              Icon(Icons.chevron_right_rounded, color: muted),
            ],
          ),
        ),
      ),
    );
  }
}
