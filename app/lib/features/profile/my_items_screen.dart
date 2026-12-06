import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoActivityIndicator, CupertinoSlidingSegmentedControl;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/illustration.dart';
import '../../core/widgets/ios_page.dart';
import '../../core/widgets/item_card.dart';
import '../../data/models/item.dart';
import '../../data/repositories/item_repository.dart';
import 'profile_widgets.dart';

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

/// Kullanıcının kendi ilanları: durum süzgeci ve düz ilan listesi.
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
    return InlinePage(
      title: 'İlanlarım',
      grouped: false,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, Gap.sm),
            child: SizedBox(
              width: double.infinity,
              child: CupertinoSlidingSegmentedControl<MyItemsFilter>(
                groupValue: _filter,
                onValueChanged: (f) {
                  if (f != null) setState(() => _filter = f);
                },
                children: {
                  for (final f in MyItemsFilter.values)
                    f: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Gap.xs, vertical: 6),
                      child: Text(f.label, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                },
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Item>>(
              stream: _items,
              builder: (context, snap) {
                if (snap.hasError) {
                  return const ScrollableEmpty(
                    child: EmptyState(
                      icon: AppIcons.warning,
                      title: 'İlanlar yüklenemedi',
                      message: 'Bağlantınızı kontrol edip biraz sonra tekrar deneyin.',
                    ),
                  );
                }
                if (!snap.hasData) return const Center(child: CupertinoActivityIndicator());
                final all = snap.data!;
                if (all.isEmpty) return const ScrollableEmpty(child: _NoItems());
                final visible = all.where(_filter.matches).toList();
                if (visible.isEmpty) {
                  final open = _filter == MyItemsFilter.open;
                  return ScrollableEmpty(
                    child: EmptyState(
                      icon: open ? AppIcons.myItems : AppIcons.resolved,
                      title: open ? 'Açık ilanınız yok' : 'Teslim edilen ilan yok',
                      message: open
                          ? 'Tüm ilanlarınız "Teslim edildi" olarak kapanmış.'
                          : 'Eşya sahibine ulaştığında ilanı "Teslim edildi" olarak işaretleyin.',
                    ),
                  );
                }
                return ListView.builder(
                  padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + Gap.lg),
                  itemCount: visible.length,
                  itemBuilder: (context, i) {
                    final item = visible[i];
                    return ItemCard(
                      item: item,
                      separator: i < visible.length - 1,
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
      icon: AppIcons.myItems,
      illustration: Illustrations.emptyLost,
      color: AppPalette.of(context).secondaryLabel,
      title: 'Henüz ilanınız yok',
      message: 'Kaybettiğiniz ya da bulduğunuz bir eşya için ilan açın.',
      action: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 280),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton(
              onPressed: () => context.push('/items/new?type=${ItemType.lost.value}'),
              child: const Text('Kayıp ilanı aç'),
            ),
            const SizedBox(height: Gap.sm),
            OutlinedButton(
              onPressed: () => context.push('/items/new?type=${ItemType.found.value}'),
              child: const Text('Bulundu ilanı aç'),
            ),
          ],
        ),
      ),
    );
  }
}
