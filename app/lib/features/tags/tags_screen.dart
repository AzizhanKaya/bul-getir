import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/badges.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/grouped.dart';
import '../../core/widgets/illustration.dart';
import '../../core/widgets/ios_page.dart';
import '../../data/models/category.dart';
import '../../data/models/item.dart' show SyncStatus;
import '../../data/models/qr_tag.dart';
import '../../data/repositories/tag_repository.dart';
import 'widgets/tag_qr.dart';

/// QR etiket satırlarının ikon rengi (iOS sistem camgöbeği). Kategori ikonu
/// burada anlam değil yalnızca satırın türünü gösterir.
const Color kTagTileColor = Color(0xFF30B0C7);

/// "QR etiketlerim": kullanıcının oluşturduğu etiketler.
class TagsScreen extends StatefulWidget {
  const TagsScreen({super.key});

  static const String explainer = 'Eşyalarınıza QR etiket yapıştırın. Bulan kişi okuttuğunda size haber '
      'gelir; telefon numaranız gizli kalır.';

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
        return LargeTitlePage(
          title: 'QR etiketlerim',
          trailing: [
            NavIconButton(icon: AppIcons.qrScan, tooltip: 'QR okut', onPressed: () => context.push('/scan')),
            NavIconButton(icon: AppIcons.add, tooltip: 'Yeni etiket', onPressed: () => context.push('/tags/new')),
          ],
          slivers: [_body(snap)],
        );
      },
    );
  }

  Widget _body(AsyncSnapshot<List<QrTag>> snap) {
    if (snap.hasError) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: EmptyState(
          icon: AppIcons.warning,
          title: 'Etiketler yüklenemedi',
          message: 'Bağlantınızı kontrol edip biraz sonra tekrar deneyin.',
        ),
      );
    }
    final tags = snap.data;
    if (tags == null) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: CupertinoActivityIndicator()),
      );
    }
    if (tags.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: EmptyState(
          icon: AppIcons.qr,
          illustration: Illustrations.emptyTags,
          title: 'Henüz etiketiniz yok',
          message: TagsScreen.explainer,
          action: FilledButton(
            onPressed: () => context.push('/tags/new'),
            child: const Text('Etiket oluşturun'),
          ),
        ),
      );
    }
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.only(top: Gap.sm, bottom: Gap.xl),
        child: GroupedSection(
          footer: TagsScreen.explainer,
          children: [
            for (final tag in tags) TagTile(tag: tag, onTap: () => context.push('/tags/${tag.id}')),
          ],
        ),
      ),
    );
  }
}

/// Etiket satırı: kategori ikonu, ad, oluşturma tarihi ve küçük QR önizlemesi.
class TagTile extends StatelessWidget {
  const TagTile({super.key, required this.tag, this.onTap});

  final QrTag tag;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final category = Category.byId(tag.category);
    final date = Fmt.date(tag.createdAt);
    final pending = tag.syncStatus != SyncStatus.synced;
    return Semantics(
      button: onTap != null,
      label: 'QR etiket: ${tag.label}, ${category.name}, $date'
          '${tag.isActive ? '' : ', devre dışı'}${pending ? ', kaydedilmeyi bekliyor' : ''}',
      excludeSemantics: true,
      child: GroupedTile(
        leading: Opacity(
          opacity: tag.isActive ? 1 : 0.4,
          child: TileIcon(category.glyph, color: kTagTileColor),
        ),
        title: tag.label,
        subtitle: tag.isActive ? date : 'Devre dışı · $date',
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (pending) ...[const PendingBadge(), const SizedBox(width: Gap.sm)],
            TagQrThumbnail(tagId: tag.id, dimmed: !tag.isActive),
          ],
        ),
        showChevron: onTap != null,
        onTap: onTap,
      ),
    );
  }
}
