import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/illustration.dart';
import '../../core/widgets/ios_dialogs.dart';
import '../../core/widgets/ios_page.dart';
import '../../core/widgets/item_card.dart';
import '../../data/models/item.dart';
import '../../data/repositories/item_repository.dart';
import 'profile_widgets.dart';
import 'swipe_background.dart';

/// Takip edilen (favori) ilanlar. Sola kaydırarak veya basılı tutarak çıkarılır.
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
      messenger.showSnackBar(const SnackBar(content: Text('Favorilerden çıkarılamadı. Lütfen tekrar deneyin.')));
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
            messenger.showSnackBar(const SnackBar(content: Text('Geri alınamadı. Lütfen tekrar deneyin.')));
          }
        },
      ),
    ));
  }

  Future<void> _showActions(Item item) async {
    final action = await showIosActionSheet<String>(
      context,
      title: item.title,
      actions: const [
        SheetAction(label: 'İlanı aç', value: 'open'),
        SheetAction(label: 'Favorilerden çıkar', value: 'remove', destructive: true),
      ],
    );
    if (!mounted) return;
    if (action == 'open') context.push('/items/${item.id}');
    if (action == 'remove') _remove(item);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return InlinePage(
      title: 'Favoriler',
      grouped: false,
      body: StreamBuilder<List<Item>>(
        stream: _items,
        builder: (context, snap) {
          if (snap.hasError) {
            return const ScrollableEmpty(
              child: EmptyState(
                icon: AppIcons.warning,
                title: 'Favoriler yüklenemedi',
                message: 'Bağlantınızı kontrol edip biraz sonra tekrar deneyin.',
              ),
            );
          }
          if (!snap.hasData) return const Center(child: CupertinoActivityIndicator());
          final items = snap.data!.where((i) => !_hidden.contains(i.id)).toList();
          if (items.isEmpty) {
            return ScrollableEmpty(
              child: EmptyState(
                icon: AppIcons.favorite,
                illustration: Illustrations.emptyFavorites,
                color: p.secondaryLabel,
                title: 'Favori ilanınız yok',
                message: 'Takip etmek istediğiniz ilanları, ilan ayrıntısındaki kalp simgesiyle buraya ekleyin.',
              ),
            );
          }
          return ListView.builder(
            padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + Gap.lg),
            itemCount: items.length,
            itemBuilder: (context, i) {
              final item = items[i];
              return Dismissible(
                key: ValueKey('fav-${item.id}'),
                direction: DismissDirection.endToStart,
                background: const SwipeBackground(icon: AppIcons.unfavorite, label: 'Çıkar'),
                onDismissed: (_) => _remove(item),
                child: ColoredBox(
                  color: p.background,
                  child: GestureDetector(
                    onLongPress: () => _showActions(item),
                    child: ItemCard(
                      item: item,
                      separator: i < items.length - 1,
                      onTap: () => context.push('/items/${item.id}'),
                    ),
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
