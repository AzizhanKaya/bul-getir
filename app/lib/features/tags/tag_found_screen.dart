import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/user_avatar.dart';
import '../../data/models/category.dart';
import '../../data/models/qr_tag.dart';
import '../../data/repositories/auth_controller.dart';
import '../../data/repositories/tag_repository.dart';
import 'tag_utils.dart';
import '../../core/widgets/glyph_icon.dart';

/// Okutulan etiket (QR okutma veya `bulgetir://app/tag/<id>` derin bağlantısı).
/// Bulan kişi sahibine haber verir ve sohbet başlar; telefon numarası görünmez.
class TagFoundScreen extends StatefulWidget {
  const TagFoundScreen({super.key, required this.tagId});

  final String tagId;

  static const String defaultMessage = 'Merhaba, eşyanı buldum. Nerede teslim edebilirim?';

  @override
  State<TagFoundScreen> createState() => _TagFoundScreenState();
}

class _TagFoundScreenState extends State<TagFoundScreen> {
  late Future<QrTag?> _tag;
  final _message = TextEditingController(text: TagFoundScreen.defaultMessage);
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _tag = _load();
  }

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<QrTag?> _load() => context.read<TagRepository>().fetchTag(widget.tagId);

  void _retry() => setState(() => _tag = _load());

  Future<void> _notifyOwner(QrTag tag) async {
    FocusScope.of(context).unfocus();
    final repo = context.read<TagRepository>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _sending = true);
    try {
      final cid = await repo.reportFound(tag, message: _message.text);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('${TagText.firstName(tag.ownerName)} bilgilendirildi. Buradan yazışabilirsiniz.')),
      );
      context.pushReplacement('/chats/$cid');
    } on TagFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      debugPrint('Sahibine haber verilemedi: $e');
      messenger.showSnackBar(
        const SnackBar(content: Text('Haber verilemedi. İnternet bağlantını kontrol edip tekrar dene.')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final myId = context.select<AuthController, String>((a) => a.uid);
    return Scaffold(
      appBar: AppBar(title: const Text('QR etiket')),
      body: FutureBuilder<QrTag?>(
        future: _tag,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            final e = snap.error;
            return EmptyState(
              icon: Icons.cloud_off_rounded,
              title: 'Etiket yüklenemedi',
              message: e is TagFailure ? e.message : 'Bir sorun oluştu. Tekrar dene.',
              action: FilledButton(onPressed: _retry, child: const Text('Tekrar dene')),
            );
          }
          final tag = snap.data;
          if (tag == null) {
            return EmptyState(
              icon: Icons.link_off_rounded,
              title: 'Etiket bulunamadı veya devre dışı',
              message: 'Bu etiket silinmiş ya da sahibi tarafından kapatılmış olabilir.',
              color: AppColors.lost,
              action: OutlinedButton.icon(
                onPressed: () => context.pushReplacement('/scan'),
                icon: const Icon(Icons.qr_code_scanner_rounded),
                label: const Text('Başka kod okut'),
              ),
            );
          }
          if (tag.ownerId == myId) {
            return EmptyState(
              icon: Icons.verified_user_outlined,
              title: 'Bu senin etiketin',
              message: 'Biri bu kodu okuttuğunda sana bildirim gelir ve uygulama içinden yazışabilirsiniz.',
              color: AppColors.resolved,
              action: FilledButton(
                onPressed: () => context.pushReplacement('/tags/${tag.id}'),
                child: const Text('Etiketi görüntüle'),
              ),
            );
          }
          return _buildFound(context, tag);
        },
      ),
    );
  }

  Widget _buildFound(BuildContext context, QrTag tag) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = scheme.onSurfaceVariant;
    final category = Category.byId(tag.category);
    final owner = TagText.firstName(tag.ownerName);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.sm, Gap.lg, Gap.xl),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              Text('Bu eşyanın sahibi var', style: theme.textTheme.headlineSmall),
              const SizedBox(height: Gap.xs),
              Text(
                'Sahibine haber ver; teslim yerini uygulama içinden birlikte kararlaştırın.',
                style: theme.textTheme.bodyMedium?.copyWith(color: muted),
              ),
              const SizedBox(height: Gap.lg),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(Gap.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: scheme.tertiaryContainer,
                              borderRadius: BorderRadius.circular(Gap.radius),
                            ),
                            child: GlyphIcon(category.glyph, color: AppColors.found, size: 26),
                          ),
                          const SizedBox(width: Gap.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(tag.label, style: theme.textTheme.titleLarge),
                                const SizedBox(height: 2),
                                Text(category.name, style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: Gap.lg),
                      const Divider(),
                      const SizedBox(height: Gap.md),
                      Row(
                        children: [
                          UserAvatar(name: owner, size: 36),
                          const SizedBox(width: Gap.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(owner, style: theme.textTheme.titleSmall),
                                Text('Eşyanın sahibi', style: theme.textTheme.bodySmall),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (tag.note.isNotEmpty) ...[
                        const SizedBox(height: Gap.md),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(Gap.md),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(Gap.radiusSm),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('$owner adlı kişinin notu', style: theme.textTheme.labelSmall),
                              const SizedBox(height: Gap.xs),
                              Text(tag.note, style: theme.textTheme.bodyMedium),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SectionHeader('Mesajın', padding: EdgeInsets.fromLTRB(0, Gap.xl, 0, Gap.sm)),
              TextField(
                controller: _message,
                enabled: !_sending,
                minLines: 3,
                maxLines: 6,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Nerede bulduğunu ve nasıl teslim edebileceğini yaz'),
              ),
              const SizedBox(height: Gap.xs),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(Icons.lock_outline_rounded, size: 16, color: muted),
                  ),
                  const SizedBox(width: Gap.sm),
                  Expanded(
                    child: Text(
                      'Telefon numaraları paylaşılmaz. Yazışma uygulama içinde olur.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            border: Border(top: BorderSide(color: scheme.outlineVariant)),
          ),
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.only(bottom: Gap.sm),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.md, Gap.lg, Gap.sm),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _sending ? null : () => _notifyOwner(tag),
                  icon: _sending
                      ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2.2))
                      : const Icon(Icons.notifications_active_outlined),
                  label: Text(_sending ? 'Gönderiliyor…' : 'Sahibine haber ver'),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
