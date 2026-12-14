import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/badges.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/glyph_icon.dart';
import '../../core/widgets/grouped.dart';
import '../../core/widgets/illustration.dart';
import '../../core/widgets/ios_page.dart';
import '../../core/widgets/item_photo.dart';
import '../../data/models/app_notification.dart';
import '../../data/models/category.dart';
import '../../data/models/item.dart';
import '../../data/repositories/chat_repository.dart';
import '../../data/repositories/item_repository.dart';
import '../../data/repositories/notification_repository.dart';
import 'matcher.dart';

/// Eşleşme ekranı: kullanıcının ilanı ile benzer ilan yan yana.
///
/// Kayıp ilanı her zaman solda, Bulundu ilanı sağda durur (hangisinin
/// kullanıcıya ait olduğundan bağımsız); benzerlik yüzdesi ikisinin
/// arasındadır. Altında benzerliğin gerekçeleri ve sonraki adım: ilan
/// sahibine mesaj göndermek.
class MatchScreen extends StatefulWidget {
  const MatchScreen({super.key, required this.mineId, required this.theirsId});

  /// Kullanıcının kendi ilanı.
  final String mineId;

  /// Benzer bulunan (karşı taraftaki) ilan.
  final String theirsId;

  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _entrance =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 200));

  Item? _mine;
  Item? _theirs;
  bool _loading = true;
  Object? _error;
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant MatchScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mineId != widget.mineId || oldWidget.theirsId != widget.theirsId) {
      _entrance.value = 0;
      _load();
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final repo = context.read<ItemRepository>();
    Future<Item?> get(String id) => id.isEmpty ? Future.value(null) : repo.getItem(id);
    try {
      final results = await Future.wait([get(widget.mineId), get(widget.theirsId)]);
      if (!mounted) return;
      setState(() {
        _mine = results[0];
        _theirs = results[1];
        _loading = false;
      });
    } catch (e) {
      debugPrint('Eşleşme yüklenemedi: $e');
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  void _startEntrance() {
    if (_entrance.isAnimating || _entrance.value > 0) return;
    // Uygulamanın imza anı: eşleşme ekranı açılırken tek bir dokunsal vuruş.
    HapticFeedback.mediumImpact();
    if (MediaQuery.disableAnimationsOf(context)) {
      _entrance.value = 1;
    } else {
      _entrance.forward();
    }
  }

  /// Bu iki ilanı anlatan okunmamış eşleşme bildirimlerini okundu sayar.
  Future<void> _markRelatedRead() async {
    final notifications = context.read<NotificationRepository>();
    try {
      final all = await notifications.watchAll().first.timeout(const Duration(seconds: 3));
      final related = all.where((n) => n.kind == NotificationKind.match && !n.isRead && _isAboutPair(n));
      for (final n in related) {
        await notifications.markRead(n.id);
      }
    } catch (e) {
      debugPrint('Eşleşme bildirimleri okundu sayılamadı: $e');
    }
  }

  bool _isAboutPair(AppNotification n) =>
      (n.itemId == widget.mineId && n.relatedItemId == widget.theirsId) ||
      (n.itemId == widget.theirsId && n.relatedItemId == widget.mineId);

  Future<void> _message(Item theirs) async {
    if (_opening) return;
    final chat = context.read<ChatRepository>();
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _opening = true);
    try {
      final id = await chat.openConversation(
        subjectId: theirs.id,
        subjectType: 'item',
        subjectTitle: theirs.title,
        otherUserId: theirs.ownerId,
        otherUserName: theirs.ownerName,
      );
      unawaited(_markRelatedRead());
      if (!mounted) return;
      router.push('/chats/$id');
    } catch (e) {
      debugPrint('Sohbet açılamadı: $e');
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(
          content: Text('Sohbet açılamadı. İnternet bağlantınızı kontrol edip tekrar deneyin.'),
        ));
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<void> _notMine() async {
    final router = GoRouter.of(context);
    await _markRelatedRead();
    if (!mounted) return;
    if (router.canPop()) {
      router.pop();
    } else {
      router.go('/${_mine?.type.value ?? ItemType.lost.value}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final mine = _mine;
    final theirs = _theirs;

    Widget body;
    Widget? bottom;
    if (_loading) {
      body = const Center(child: CupertinoActivityIndicator(radius: 12));
    } else if (_error != null) {
      body = EmptyState(
        icon: AppIcons.offline,
        title: 'Eşleşme yüklenemedi',
        message: 'İnternet bağlantınızı kontrol edip tekrar deneyin.',
        action: FilledButton(onPressed: _load, child: const Text('Tekrar deneyin')),
      );
    } else if (mine == null || theirs == null || mine.isDeleted || theirs.isDeleted) {
      final canOpen = theirs != null && !theirs.isDeleted;
      body = EmptyState(
        icon: AppIcons.match,
        illustration: Illustrations.match,
        color: AppPalette.of(context).match,
        title: 'Eşleşme bulunamadı',
        message: 'İlanlardan biri kaldırılmış olabilir.',
        action: canOpen
            ? OutlinedButton(
                onPressed: () => context.push('/items/${theirs.id}'),
                child: const Text('İlanı görüntüleyin'),
              )
            : null,
      );
    } else {
      final result = const ItemMatcher().score(mine, theirs);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startEntrance();
      });
      body = _MatchBody(mine: mine, theirs: theirs, result: result, entrance: _entrance);
      bottom = _MatchActions(
        mine: mine,
        opening: _opening,
        onMessage: theirs.ownerId.isEmpty ? null : () => _message(theirs),
        onOpen: () => context.push('/items/${theirs.id}'),
        onNotMine: _notMine,
      );
    }

    return InlinePage(title: 'Eşleşme', body: body, bottom: bottom);
  }
}

class _MatchBody extends StatelessWidget {
  const _MatchBody({required this.mine, required this.theirs, required this.result, required this.entrance});

  final Item mine;
  final Item theirs;
  final MatchResult result;
  final Animation<double> entrance;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final lost = mine.type == ItemType.lost ? mine : theirs;
    final found = mine.type == ItemType.lost ? theirs : mine;
    final closed = !mine.isOpen || !theirs.isOpen;
    final reasons = [for (final r in result.reasons) _Reason.parse(r, mine)];

    final String headline;
    final String message;
    if (closed) {
      headline = 'Bu eşleşme kapandı';
      message = 'İlanlardan biri teslim edildi olarak işaretlenmiş.';
    } else if (mine.type == ItemType.lost) {
      headline = 'Eşyanız bulunmuş olabilir';
      message = 'Eşyanın size ait olup olmadığını, ilanı verene mesaj göndererek doğrulayabilirsiniz.';
    } else {
      headline = 'Eşyanın sahibi bu olabilir';
      message = 'Teslim etmeden önce, ilan sahibine eşyayı tarif etmesini isteyerek doğrulayabilirsiniz.';
    }

    return ListView(
      padding: const EdgeInsets.only(top: Gap.xl, bottom: Gap.xl),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Gap.page),
          child: _MatchPair(
            lost: lost,
            found: found,
            mineId: mine.id,
            percent: closed ? null : result.percent,
            entrance: entrance,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(Gap.xxl, Gap.xl, Gap.xxl, Gap.xl),
          child: Column(
            children: [
              Semantics(
                header: true,
                child: Text(headline, textAlign: TextAlign.center, style: AppText.title3.copyWith(color: p.label)),
              ),
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppText.subheadline.copyWith(color: p.secondaryLabel),
              ),
            ],
          ),
        ),
        if (reasons.isNotEmpty)
          GroupedSection(
            header: 'Neden benzer?',
            children: [
              for (final r in reasons)
                GroupedTile(
                  leading: Center(child: GlyphIcon(r.glyph, size: 22, color: p.match)),
                  title: r.title,
                  subtitle: r.detail,
                ),
            ],
          ),
      ],
    );
  }
}

/// İki ilan yan yana; aralarında benzerlik yüzdesi. Fotoğraflar aynı ölçekte
/// kare; açılışta kendi taraflarından içeri kayar.
class _MatchPair extends StatelessWidget {
  const _MatchPair({
    required this.lost,
    required this.found,
    required this.mineId,
    required this.percent,
    required this.entrance,
  });

  final Item lost;
  final Item found;
  final String mineId;
  final int? percent;
  final Animation<double> entrance;

  static const double _center = 104;

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(parent: entrance, curve: Curves.easeOut);
    Widget slide(Widget child, {required bool fromLeft}) => FadeTransition(
          opacity: curve,
          child: SlideTransition(
            position: Tween(begin: Offset(fromLeft ? -0.12 : 0.12, 0), end: Offset.zero).animate(curve),
            child: child,
          ),
        );

    return LayoutBuilder(
      builder: (context, constraints) {
        final side = ((constraints.maxWidth - _center) / 2).clamp(96.0, 220.0);
        Widget column(Item item) => SizedBox(
              width: side,
              child: _PairSide(item: item, isMine: item.id == mineId, photoSize: side),
            );
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            slide(column(lost), fromLeft: true),
            SizedBox(
              width: _center,
              child: _PercentSlot(percent: percent, photoSize: side, entrance: curve),
            ),
            slide(column(found), fromLeft: false),
          ],
        );
      },
    );
  }
}

/// Tür etiketiyle aynı yükseklikte boşluk bırakıp fotoğrafların ortasına
/// hizalanan yüzde.
class _PercentSlot extends StatelessWidget {
  const _PercentSlot({required this.percent, required this.photoSize, required this.entrance});

  final int? percent;
  final double photoSize;
  final Animation<double> entrance;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final value = percent;
    return Column(
      children: [
        // Tür etiketinin yüksekliği kadar (metin ölçeğiyle birlikte büyür).
        const Opacity(opacity: 0, child: ExcludeSemantics(child: TypeBadge(ItemType.lost))),
        const SizedBox(height: Gap.sm),
        SizedBox(
          height: photoSize,
          child: FadeTransition(
            opacity: entrance,
            child: Padding(
              // Yüzde, iki fotoğrafa değmesin.
              padding: const EdgeInsets.symmetric(horizontal: Gap.sm),
              child: Center(
              child: value == null || value == 0
                  ? Icon(AppIcons.match, size: 24, color: p.tertiaryLabel)
                  : Semantics(
                      label: 'Yüzde $value benzer',
                      excludeSemantics: true,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ScaleTransition(
                            scale: Tween<double>(begin: 0.4, end: 1)
                                .animate(CurvedAnimation(parent: entrance, curve: Curves.easeOutBack)),
                            child: Icon(AppIcons.match, size: 20, color: p.match),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '%$value',
                              maxLines: 1,
                              style: AppText.title1.copyWith(
                                color: p.match,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                          Text('benzer', style: AppText.footnote.copyWith(color: p.match)),
                        ],
                      ),
                    ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PairSide extends StatelessWidget {
  const _PairSide({required this.item, required this.isMine, required this.photoSize});

  final Item item;
  final bool isMine;
  final double photoSize;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final place = item.locationName.isNotEmpty ? item.locationName : 'Yer belirtilmedi';
    final owner = isMine ? 'Sizin ilanınız' : (item.ownerName.isNotEmpty ? item.ownerName : 'İlan sahibi');
    final date = Fmt.relativeDay(item.eventDate);

    return Semantics(
      label: '${item.type.label}: ${item.title}, $place, $date, $owner',
      excludeSemantics: true,
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: item.isOpen ? TypeBadge(item.type) : StatusBadge(item.status),
          ),
          const SizedBox(height: Gap.sm),
          ItemPhoto(item: item, size: photoSize, borderRadius: Gap.radiusLg),
          const SizedBox(height: 10),
          Text(
            item.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppText.headline.copyWith(color: p.label),
          ),
          const SizedBox(height: 2),
          Text(
            place,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppText.subheadline.copyWith(color: p.secondaryLabel),
          ),
          Text(date, style: AppText.footnote.copyWith(color: p.secondaryLabel)),
          const SizedBox(height: Gap.xs),
          Text(
            owner,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppText.footnote.copyWith(
              color: isMine ? p.label : p.secondaryLabel,
              fontWeight: isMine ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class _MatchActions extends StatelessWidget {
  const _MatchActions({
    required this.mine,
    required this.opening,
    required this.onMessage,
    required this.onOpen,
    required this.onNotMine,
  });

  final Item mine;
  final bool opening;
  final VoidCallback? onMessage;
  final VoidCallback onOpen;
  final VoidCallback onNotMine;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    const secondary = Size(0, 50);
    Widget oneLine(String text) => FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1));
    return BottomActionBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton(
            onPressed: opening ? null : onMessage,
            child: opening
                ? CupertinoActivityIndicator(color: p.secondaryLabel)
                : const Text('Mesaj gönderin'),
          ),
          const SizedBox(height: Gap.sm),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onOpen,
                  style: OutlinedButton.styleFrom(
                    minimumSize: secondary,
                    padding: const EdgeInsets.symmetric(horizontal: Gap.md),
                  ),
                  child: oneLine('İlanı görüntüleyin'),
                ),
              ),
              const SizedBox(width: Gap.sm),
              Expanded(
                child: TextButton(
                  onPressed: onNotMine,
                  style: TextButton.styleFrom(
                    minimumSize: secondary,
                    padding: const EdgeInsets.symmetric(horizontal: Gap.md),
                  ),
                  // Bulan kişi için "benim eşyam" anlamsızdır.
                  child: oneLine(mine.type == ItemType.lost ? 'Benim eşyam değil' : 'Aynı eşya değil'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Eşleştiricinin gerekçe metni ("Aynı kategori: Cüzdan") → satır.
class _Reason {
  const _Reason(this.glyph, this.title, [this.detail]);

  final AppGlyph glyph;
  final String title;
  final String? detail;

  static _Reason parse(String raw, Item mine) {
    String? after(String prefix) {
      final rest = raw.substring(prefix.length).replaceFirst(RegExp(r'^:\s*'), '').trim();
      return rest.isEmpty ? null : rest;
    }

    if (raw.startsWith('Aynı kategori')) {
      return _Reason(Category.byId(mine.category).glyph, 'Aynı kategori', after('Aynı kategori'));
    }
    if (raw.startsWith('Ortak kelime')) {
      final words = after('Ortak kelime');
      return _Reason(
        const AppGlyph.icon(AppIcons.keyword),
        'Ortak kelimeler',
        words == null ? null : _displayWords(words, '${mine.title} ${mine.description}'),
      );
    }
    if (raw == 'Aynı gün' || raw.endsWith('gün arayla')) {
      return _Reason(const AppGlyph.icon(AppIcons.date), 'Yakın tarihler', raw);
    }
    if (raw.endsWith('mesafede')) {
      return _Reason(const AppGlyph.icon(AppIcons.place), 'Yakın konum', raw);
    }
    if (raw.startsWith('Benzer yer')) {
      return _Reason(const AppGlyph.icon(AppIcons.place), 'Benzer yer', after('Benzer yer'));
    }
    return _Reason(const AppGlyph.icon(AppIcons.match), raw);
  }

  /// Eşleştirici kelimeleri sadeleştirilmiş biçimde verir ("cuzdan"); ilan
  /// metnindeki asıl yazılışı geri bulunur ("cüzdan").
  static String _displayWords(String tokens, String source) {
    final originals = <String, String>{};
    for (final w in source.split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))) {
      if (w.isEmpty) continue;
      originals.putIfAbsent(Item.normalize(w), () => _trLower(w));
    }
    return tokens.split(',').map((t) => t.trim()).map((t) => originals[t] ?? t).join(', ');
  }

  static String _trLower(String s) => s.replaceAll('I', 'ı').replaceAll('İ', 'i').toLowerCase();
}
