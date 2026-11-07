import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/item_card.dart';
import '../../data/models/item.dart';
import '../../data/repositories/item_repository.dart';
import 'swipe_background.dart';

/// Takip edilen (favori) ilanlar. Kaydırarak veya basılı tutarak çıkarılır.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  late final Stream<List<Item>> _items;

  /// Kaldırılan ama veritabanı akışı henüz güncellenmemiş ilanlar.
  final _hidden = <String>{};

  @override
  void initState() {
    super.initState();
    _items = context.read<ItemRepository>().watchFavorites();
  }

  Future<void> _remove(Item item) async {
    final repo = context.read<ItemRepository>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _hidden.add(item.id));
    try {
      await repo.toggleFavorite(item.id);
    } catch (e) {
      if (mounted) setState(() => _hidden.remove(item.id));
      messenger.showSnackBar(const SnackBar(content: Text('Favorilerden çıkarılamadı. Tekrar dene.')));
      return;
    }
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: const Text('Favorilerden çıkarıldı'),
      persist: false,
      action: SnackBarAction(
        label: 'Geri al',
        onPressed: () async {
          try {
            await repo.toggleFavorite(item.id);
            if (mounted) setState(() => _hidden.remove(item.id));
          } catch (_) {
            messenger.showSnackBar(const SnackBar(content: Text('Geri alınamadı.')));
          }
        },
      ),
    ));
  }

  Future<void> _showActions(Item item) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Gap.lg, 0, Gap.lg, Gap.sm),
              child: Text(
                item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.open_in_new_rounded),
              title: const Text('İlanı aç'),
              onTap: () => Navigator.pop(context, 'open'),
            ),
            ListTile(
              leading: const Icon(Icons.heart_broken_outlined, color: AppColors.danger),
              title: const Text('Favorilerden çıkar', style: TextStyle(color: AppColors.danger)),
              onTap: () => Navigator.pop(context, 'remove'),
            ),
            const SizedBox(height: Gap.sm),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (action == 'open') context.push('/items/${item.id}');
    if (action == 'remove') _remove(item);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Favoriler')),
      body: StreamBuilder<List<Item>>(
        stream: _items,
        builder: (context, snap) {
          if (snap.hasError) {
            return const EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Favoriler yüklenemedi',
              message: 'Biraz sonra tekrar dene.',
            );
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final items = snap.data!.where((i) => !_hidden.contains(i.id)).toList();
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.favorite_border_rounded,
              color: AppColors.lost,
              title: 'Favori ilanın yok',
              message: 'İlan detayındaki kalp simgesiyle takip etmek istediğin ilanları buraya ekle.',
            );
          }
          final theme = Theme.of(context);
          return ListView.separated(
            padding: EdgeInsets.fromLTRB(Gap.lg, Gap.xs, Gap.lg, Gap.lg + MediaQuery.paddingOf(context).bottom),
            itemCount: items.length + 1,
            separatorBuilder: (_, i) => SizedBox(height: i == 0 ? Gap.md : Gap.sm),
            itemBuilder: (context, i) {
              if (i == 0) {
                return Text(
                  'Çıkarmak için sola kaydır veya basılı tut.',
                  style: theme.textTheme.bodySmall,
                );
              }
              final item = items[i - 1];
              return Dismissible(
                key: ValueKey('fav-${item.id}'),
                direction: DismissDirection.endToStart,
                background: const SwipeBackground(icon: Icons.heart_broken_outlined, label: 'Çıkar'),
                onDismissed: (_) => _remove(item),
                child: GestureDetector(
                  onLongPress: () => _showActions(item),
                  child: ItemCard(
                    item: item,
                    showType: true,
                    onTap: () => context.push('/items/${item.id}'),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
