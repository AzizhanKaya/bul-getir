import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/item_card.dart';
import '../../data/models/item.dart';
import '../../data/repositories/item_repository.dart';

/// İlanlarım ekranındaki durum filtresi.
enum MyItemsFilter {
  all('Tümü'),
  open('Açık'),
  resolved('Teslim edildi');

  const MyItemsFilter(this.label);
  final String label;

  bool matches(Item item) => switch (this) {
        MyItemsFilter.all => true,
        MyItemsFilter.open => item.isOpen,
        MyItemsFilter.resolved => !item.isOpen,
      };
}

/// Kullanıcının kendi ilanları.
class MyItemsScreen extends StatefulWidget {
  const MyItemsScreen({super.key});

  @override
  State<MyItemsScreen> createState() => _MyItemsScreenState();
}

class _MyItemsScreenState extends State<MyItemsScreen> {
  late final Stream<List<Item>> _items;
  MyItemsFilter _filter = MyItemsFilter.all;

  @override
  void initState() {
    super.initState();
    _items = context.read<ItemRepository>().watchMyItems();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('İlanlarım')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.xs, Gap.lg, Gap.md),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<MyItemsFilter>(
                showSelectedIcon: false,
                segments: [
                  for (final f in MyItemsFilter.values)
                    ButtonSegment(value: f, label: Text(f.label, maxLines: 1, overflow: TextOverflow.ellipsis)),
                ],
                selected: {_filter},
                onSelectionChanged: (s) => setState(() => _filter = s.first),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Item>>(
              stream: _items,
              builder: (context, snap) {
                if (snap.hasError) {
                  return const EmptyState(
                    icon: Icons.error_outline_rounded,
                    title: 'İlanlar yüklenemedi',
                    message: 'Biraz sonra tekrar dene.',
                  );
                }
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final all = snap.data!;
                if (all.isEmpty) return const _NoItems();
                final visible = all.where(_filter.matches).toList();
                if (visible.isEmpty) {
                  return EmptyState(
                    icon: _filter == MyItemsFilter.open ? Icons.inbox_outlined : Icons.check_circle_outline_rounded,
                    color: _filter == MyItemsFilter.resolved ? AppColors.resolved : null,
                    title: _filter == MyItemsFilter.open ? 'Açık ilanın yok' : 'Henüz teslim edilen yok',
                    message: _filter == MyItemsFilter.open
                        ? 'Tüm ilanların teslim edildi olarak kapanmış.'
                        : 'Eşya sahibine ulaşınca ilanı "Teslim edildi" olarak işaretle.',
                  );
                }
                return ListView.separated(
                  padding: EdgeInsets.fromLTRB(
                      Gap.lg, 0, Gap.lg, Gap.lg + MediaQuery.paddingOf(context).bottom),
                  itemCount: visible.length,
                  separatorBuilder: (_, _) => const SizedBox(height: Gap.sm),
                  itemBuilder: (context, i) {
                    final item = visible[i];
                    return ItemCard(
                      item: item,
                      showType: true,
                      onTap: () => context.push('/items/${item.id}'),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _NoItems extends StatelessWidget {
  const _NoItems();

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.inventory_2_outlined,
      title: 'Henüz ilanın yok',
      message: 'Kaybettiğin ya da bulduğun bir eşya için ilan aç.',
      action: Wrap(
        alignment: WrapAlignment.center,
        spacing: Gap.sm,
        runSpacing: Gap.sm,
        children: [
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.lost, foregroundColor: Colors.white),
            onPressed: () => context.push('/items/new?type=${ItemType.lost.value}'),
            icon: const Icon(Icons.search_rounded),
            label: const Text('Kayıp ilanı'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.found, foregroundColor: Colors.white),
            onPressed: () => context.push('/items/new?type=${ItemType.found.value}'),
            icon: const Icon(Icons.volunteer_activism_rounded),
            label: const Text('Bulundu ilanı'),
          ),
        ],
      ),
    );
  }
}
