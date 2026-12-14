import 'package:material_ui/material_ui.dart';

import '../../data/models/item.dart';
import '../theme/app_theme.dart';
import 'app_icons.dart';
import 'item_photo.dart';

/// Uygulamanın imza anı: eşleşme bandı. Listenin tepesinde, siz açana kadar
/// çivit zeminde durur. İki ilanın küçük resmi üst üste, benzerlik yüzdesi sağda.
class MatchBanner extends StatelessWidget {
  const MatchBanner({
    super.key,
    required this.theirs,
    this.mine,
    this.percent,
    required this.onTap,
    this.count = 1,
  });

  /// Karşı taraftaki (yeni eklenen) ilan.
  final Item theirs;

  /// Kullanıcının kendi ilanı.
  final Item? mine;
  final int? percent;
  final VoidCallback onTap;

  /// Okunmamış eşleşme sayısı (1'den fazlaysa başlıkta belirtilir).
  final int count;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final title = count > 1 ? '$count yeni eşleşme' : 'Eşleşme bulundu';
    final place = theirs.locationName.isEmpty ? '' : ' · ${theirs.locationName}';
    return Semantics(
      button: true,
      label: '$title. ${theirs.title}$place${percent != null ? ', yüzde $percent benzer' : ''}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, Gap.sm),
        child: Material(
          color: p.matchSoft,
          borderRadius: BorderRadius.circular(Gap.radiusLg),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(Gap.md),
              child: Row(
                children: [
                  SizedBox(
                    width: 64,
                    height: 48,
                    child: Builder(builder: (context) {
                      // Fotoğrafı olan ilan önde durur; yer tutucu gerçek fotoğrafı kapatmasın.
                      final m = mine;
                      final theirsFront = m == null || theirs.hasPhoto || !m.hasPhoto;
                      final front = theirsFront ? theirs : m;
                      final back = theirsFront ? m : theirs;
                      return Stack(
                        children: [
                          if (back != null)
                            Positioned(left: 0, top: 0, child: _Thumb(item: back, ring: p.matchSoft, back: true)),
                          Positioned(right: 0, bottom: 0, child: _Thumb(item: front, ring: p.matchSoft)),
                        ],
                      );
                    }),
                  ),
                  const SizedBox(width: Gap.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(AppIcons.match, size: 15, color: p.match),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.headline.copyWith(color: p.match)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text('${theirs.title}$place',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.subheadline.copyWith(color: p.label)),
                      ],
                    ),
                  ),
                  if (percent != null) ...[
                    const SizedBox(width: Gap.sm),
                    Text('%$percent', style: AppText.title3.copyWith(color: p.match, fontWeight: FontWeight.w700)),
                  ],
                  const SizedBox(width: Gap.xs),
                  Icon(AppIcons.forward, size: 16, color: p.match.withValues(alpha: 0.6)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.item, required this.ring, this.back = false});
  final Item item;
  final Color ring;

  /// Arkadaki kart: fotoğrafı yoksa ikon çizilmez (yarısı görünen ikon
  /// kenarda anlamsız bir iz bırakır); düz dolgu kalır.
  final bool back;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(color: ring, borderRadius: BorderRadius.circular(9)),
      child: back && !item.hasPhoto
          ? Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: p.tertiaryFill, borderRadius: BorderRadius.circular(7)),
            )
          : ItemPhoto(item: item, size: 40, borderRadius: 7),
    );
  }
}
