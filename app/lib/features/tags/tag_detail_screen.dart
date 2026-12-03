import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/section_header.dart';
import '../../data/models/category.dart';
import '../../data/models/item.dart' show SyncStatus;
import '../../data/models/qr_tag.dart';
import '../../data/repositories/tag_repository.dart';
import 'tag_form_screen.dart';
import 'widgets/sticker_export.dart';
import 'widgets/tag_sticker.dart';
import '../../core/widgets/glyph_icon.dart';

/// Etiketin QR kodu: yazdırılabilir etiket, paylaşma/kaydetme ve düzenleme.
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
      messenger.showSnackBar(const SnackBar(content: Text('Etiket paylaşılamadı. Tekrar dene.')));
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
    messenger.showSnackBar(const SnackBar(content: Text('Bağlantı kopyalandı')));
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QrTag?>(
      stream: _tag,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
          return Scaffold(
            appBar: AppBar(title: const Text('QR etiket')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        final tag = snap.data;
        if (tag == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('QR etiket')),
            body: EmptyState(
              icon: Icons.qr_code_2_rounded,
              title: 'Etiket bulunamadı',
              message: 'Bu etiket silinmiş olabilir.',
              action: OutlinedButton(
                onPressed: () => context.canPop() ? context.pop() : context.go('/tags'),
                child: const Text('Etiketlerime dön'),
              ),
            ),
          );
        }
        return _buildTag(context, tag);
      },
    );
  }

  Widget _buildTag(BuildContext context, QrTag tag) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final link = AppConfig.tagUri(tag.id);
    return Scaffold(
      appBar: AppBar(title: const Text('QR etiket')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.sm, Gap.lg, Gap.xxl),
        children: [
          if (!tag.isActive) ...[
            _Notice(
              icon: Icons.pause_circle_outline_rounded,
              color: AppColors.lost,
              text: 'Etiket devre dışı. Okutan kişi sana haber veremez.',
              action: TextButton(onPressed: () => _edit(tag), child: const Text('Aç')),
            ),
            const SizedBox(height: Gap.md),
          ],
          if (tag.syncStatus != SyncStatus.synced) ...[
            const _Notice(
              icon: Icons.cloud_upload_outlined,
              text: 'Etiket internet gelince kaydedilecek. QR kodunu şimdiden yazdırabilirsin.',
            ),
            const SizedBox(height: Gap.md),
          ],
          const SizedBox(height: Gap.sm),
          Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: RepaintBoundary(
                key: _stickerKey,
                child: TagSticker(tagId: tag.id, label: tag.label),
              ),
            ),
          ),
          const SizedBox(height: Gap.md),
          Text(
            'Yazdırıp eşyanın görünür bir yerine yapıştır. QR kod en az 2,5 cm genişliğinde olsun.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: Gap.xl),
          Builder(
            builder: (buttonContext) => FilledButton.icon(
              onPressed: _sharing ? null : () => _share(buttonContext, tag),
              icon: _sharing
                  ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2.2))
                  : const Icon(Icons.ios_share_rounded),
              label: const Text('Paylaş / Kaydet'),
            ),
          ),
          const SizedBox(height: Gap.md),
          OutlinedButton.icon(
            onPressed: () => _edit(tag),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Düzenle'),
          ),
          const SectionHeader('Bulan kişi ne görür?', padding: EdgeInsets.fromLTRB(0, Gap.xl, 0, Gap.sm)),
          _FinderPreview(tag: tag),
          const SectionHeader('Etiket bağlantısı', padding: EdgeInsets.fromLTRB(0, Gap.xl, 0, Gap.sm)),
          Container(
            padding: const EdgeInsets.fromLTRB(Gap.md, Gap.xs, Gap.xs, Gap.xs),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(Gap.radiusSm),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: Row(
              children: [
                Expanded(
                  child: SelectableText(
                    link,
                    onTap: () => _copyLink(link),
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'Menlo',
                      fontFamilyFallback: const ['RobotoMono', 'Courier', 'monospace'],
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Bağlantıyı kopyala',
                  icon: Icon(Icons.copy_rounded, size: 20, color: muted),
                  onPressed: () => _copyLink(link),
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.sm),
          Text(
            'Test için: bu bağlantıyı "QR okut → Kodu elle gir" alanına yapıştırabilirsin.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Bulan kişinin göreceği bilgilerin özeti (gizlilik için).
class _FinderPreview extends StatelessWidget {
  const _FinderPreview({required this.tag});
  final QrTag tag;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final category = Category.byId(tag.category);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Gap.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GlyphIcon(category.glyph, size: 20, color: muted),
                const SizedBox(width: Gap.sm),
                Expanded(child: Text(tag.label, style: theme.textTheme.titleSmall)),
              ],
            ),
            const SizedBox(height: Gap.sm),
            Text(
              tag.note.isEmpty ? 'Not eklemedin.' : '"${tag.note}"',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tag.note.isEmpty ? muted : null,
                fontStyle: tag.note.isEmpty ? null : FontStyle.italic,
              ),
            ),
            const SizedBox(height: Gap.md),
            Row(
              children: [
                Icon(Icons.lock_outline_rounded, size: 16, color: muted),
                const SizedBox(width: Gap.sm),
                Expanded(
                  child: Text(
                    'Yalnızca adın görünür; e-posta ve telefonun gizli kalır.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text, this.color, this.action});

  final IconData icon;
  final String text;
  final Color? color;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = color ?? theme.colorScheme.onSurfaceVariant;
    return Container(
      padding: action == null
          ? const EdgeInsets.all(Gap.md)
          : const EdgeInsets.fromLTRB(Gap.md, Gap.xs, Gap.xs, Gap.xs),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(Gap.radiusSm),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: c),
          const SizedBox(width: Gap.md),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
          ?action,
        ],
      ),
    );
  }
}
