import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/grouped.dart';
import '../../core/widgets/ios_page.dart';
import '../../data/models/item.dart' show SyncStatus;
import '../../data/models/qr_tag.dart';
import '../../data/repositories/tag_repository.dart';
import 'tag_form_screen.dart';
import 'widgets/sticker_export.dart';
import 'widgets/tag_sticker.dart';

/// Etiketin QR kodu, Cüzdan kartı gibi: paylaşma/kaydetme, düzenleme ve
/// etiket bağlantısı.
class TagDetailScreen extends StatefulWidget {
  const TagDetailScreen({super.key, required this.tagId});

  final String tagId;

  @override
  State<TagDetailScreen> createState() => _TagDetailScreenState();
}

class _TagDetailScreenState extends State<TagDetailScreen> {
  final _stickerKey = GlobalKey();
  late final Stream<QrTag?> _tag;
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    _tag = context.read<TagRepository>().watchLocal(widget.tagId);
  }

  Future<void> _share(BuildContext buttonContext, QrTag tag) async {
    final origin = StickerExporter.originOf(buttonContext);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _sharing = true);
    try {
      await StickerExporter.share(boundaryKey: _stickerKey, tag: tag, origin: origin);
    } catch (e) {
      debugPrint('Etiket paylaşılamadı: $e');
      messenger.showSnackBar(const SnackBar(content: Text('Etiket paylaşılamadı. Tekrar deneyin.')));
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _edit(QrTag tag) async {
    final result = await context.push<Object?>('/tags/${tag.id}/edit');
    if (!mounted || result != TagFormScreen.deletedResult) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/tags');
    }
  }

  Future<void> _copyLink(String link) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: link));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Bağlantı kopyalandı')));
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QrTag?>(
      stream: _tag,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
          return const InlinePage(
            title: 'QR etiket',
            body: Center(child: CupertinoActivityIndicator()),
          );
        }
        final tag = snap.data;
        if (tag == null) {
          return InlinePage(
            title: 'QR etiket',
            body: EmptyState(
              icon: AppIcons.qr,
              title: 'Etiket bulunamadı',
              message: 'Bu etiket silinmiş olabilir.',
              action: OutlinedButton(
                onPressed: () => context.canPop() ? context.pop() : context.go('/tags'),
                child: const Text('Etiketlerime dönün'),
              ),
            ),
          );
        }
        return _buildTag(context, tag);
      },
    );
  }

  Widget _buildTag(BuildContext context, QrTag tag) {
    final p = AppPalette.of(context);
    final link = AppConfig.tagUri(tag.id);
    final pending = tag.syncStatus != SyncStatus.synced;
    return InlinePage(
      title: 'QR etiket',
      body: ListView(
        padding: const EdgeInsets.only(top: Gap.lg, bottom: Gap.xxl),
        children: [
          if (!tag.isActive || pending)
            GroupedSection(
              children: [
                if (!tag.isActive)
                  GroupedTile(
                    leading: TileIcon.icon(AppIcons.paused, color: p.secondaryLabel),
                    title: 'Etiket devre dışı',
                    subtitle: 'Okutan kişi size haber veremez.',
                    onTap: () => _edit(tag),
                  ),
                if (pending)
                  GroupedTile(
                    leading: TileIcon.icon(AppIcons.pending, color: p.secondaryLabel),
                    title: 'İnternet gelince kaydedilecek',
                    subtitle: 'QR kodu şimdiden yazdırabilirsiniz.',
                  ),
              ],
            ),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.page),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Opacity(
                  opacity: tag.isActive ? 1 : 0.5,
                  child: RepaintBoundary(
                    key: _stickerKey,
                    child: TagSticker(tagId: tag.id, label: tag.label, note: tag.note),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.xxl, Gap.md, Gap.xxl, Gap.xl),
            child: Text(
              'Yazdırıp eşyanın görünür bir yerine yapıştırın. QR kod en az 2,5 cm genişliğinde olsun.',
              textAlign: TextAlign.center,
              style: AppText.footnote.copyWith(color: p.secondaryLabel),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.page),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Builder(
                  builder: (buttonContext) => FilledButton.icon(
                    onPressed: _sharing ? null : () => _share(buttonContext, tag),
                    icon: _sharing
                        ? CupertinoActivityIndicator(color: p.tertiaryLabel)
                        : const Icon(AppIcons.share, size: 20),
                    label: const Text('Paylaşın'),
                  ),
                ),
                const SizedBox(height: Gap.md),
                OutlinedButton.icon(
                  onPressed: () => _edit(tag),
                  icon: const Icon(AppIcons.edit, size: 20),
                  label: const Text('Düzenleyin'),
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.xl),
          GroupedSection(
            hasLeading: false,
            header: 'Etiket bağlantısı',
            footer: 'Test için bu bağlantıyı QR okut ekranındaki "Kodu elle girin" alanına yapıştırabilirsiniz.',
            children: [
              GroupedTile(
                title: link,
                trailing: Icon(AppIcons.copy, size: 20, color: p.tint, semanticLabel: 'Bağlantıyı kopyalayın'),
                onTap: () => _copyLink(link),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
