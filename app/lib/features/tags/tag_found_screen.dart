import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator, CupertinoTextField;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/glyph_icon.dart';
import '../../core/widgets/grouped.dart';
import '../../core/widgets/illustration.dart';
import '../../core/widgets/ios_dialogs.dart';
import '../../core/widgets/ios_page.dart';
import '../../data/models/category.dart';
import '../../data/models/qr_tag.dart';
import '../../data/repositories/auth_controller.dart';
import '../../data/repositories/tag_repository.dart';
import 'tag_utils.dart';
import 'tags_screen.dart' show kTagTileColor;

/// Okutulan etiket (QR okutma veya `bulgetir://app/tag/<id>` derin bağlantısı).
/// Bulan kişi sahibine haber verir ve sohbet başlar; telefon numarası görünmez.
class TagFoundScreen extends StatefulWidget {
  const TagFoundScreen({super.key, required this.tagId});

  final String tagId;

  static const String defaultMessage = 'Merhaba, eşyanızı buldum. Nerede teslim edebilirim?';

  /// Bulan kişinin mesajı için üst sınır.
  static const int messageMax = 500;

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
      if (mounted) await showIosAlert(context, title: 'Sahibine haber verilemedi', message: e.message);
    } catch (e) {
      debugPrint('Sahibine haber verilemedi: $e');
      if (mounted) {
        await showIosAlert(
          context,
          title: 'Sahibine haber verilemedi',
          message: 'İnternet bağlantınızı kontrol edip tekrar deneyin.',
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final myId = context.select<AuthController, String>((a) => a.uid);
    return FutureBuilder<QrTag?>(
      future: _tag,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const InlinePage(
            title: 'QR etiket',
            body: Center(child: CupertinoActivityIndicator()),
          );
        }
        if (snap.hasError) {
          return InlinePage(
            title: 'QR etiket',
            body: EmptyState(
              icon: AppIcons.offline,
              title: 'Etiket yüklenemedi',
              message: 'Sunucuya ulaşılamadı. İnternet bağlantınızı kontrol edip tekrar deneyin.',
              action: FilledButton(onPressed: _retry, child: const Text('Tekrar deneyin')),
            ),
          );
        }
        final tag = snap.data;
        if (tag == null) {
          return InlinePage(
            title: 'QR etiket',
            body: EmptyState(
              icon: AppIcons.qr,
              title: 'Etiket bulunamadı',
              message: 'Bu etiket silinmiş ya da sahibi tarafından devre dışı bırakılmış olabilir.',
              action: OutlinedButton.icon(
                onPressed: () => context.pushReplacement('/scan'),
                icon: const Icon(AppIcons.qrScan, size: 20),
                label: const Text('Başka kod okutun'),
              ),
            ),
          );
        }
        if (tag.ownerId == myId) {
          return InlinePage(
            title: 'QR etiket',
            body: EmptyState(
              icon: AppIcons.qr,
              title: 'Bu etiket sizin',
              message: 'Biri bu kodu okuttuğunda size bildirim gelir ve uygulama içinden yazışabilirsiniz.',
              action: FilledButton(
                onPressed: () => context.pushReplacement('/tags/${tag.id}'),
                child: const Text('Etiketi görüntüleyin'),
              ),
            ),
          );
        }
        return _buildFound(context, tag);
      },
    );
  }

  Widget _buildFound(BuildContext context, QrTag tag) {
    final p = AppPalette.of(context);
    final category = Category.byId(tag.category);
    final owner = TagText.firstName(tag.ownerName);
    return InlinePage(
      title: 'QR etiket',
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(top: Gap.lg, bottom: Gap.xl),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                const Illustration(Illustrations.tagFound, fallback: AppGlyph.icon(AppIcons.qr), height: 96),
                Padding(
                  padding: const EdgeInsets.fromLTRB(Gap.xxl, Gap.md, Gap.xxl, Gap.xl),
                  child: Column(
                    children: [
                      Text(
                        'Bu eşyanın sahibi var',
                        textAlign: TextAlign.center,
                        style: AppText.title2.copyWith(color: p.label),
                      ),
                      const SizedBox(height: Gap.xs),
                      Text(
                        'Sahibine haber verin; teslim yerini uygulama içinden birlikte kararlaştırın.',
                        textAlign: TextAlign.center,
                        style: AppText.subheadline.copyWith(color: p.secondaryLabel),
                      ),
                    ],
                  ),
                ),
                GroupedSection(
                  children: [
                    GroupedTile(
                      leading: TileIcon(category.glyph, color: kTagTileColor),
                      title: tag.label,
                      subtitle: 'Sahibi: $owner',
                    ),
                    if (tag.note.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(Gap.lg, 10, Gap.lg, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Sahibinin notu', style: AppText.subheadline.copyWith(color: p.secondaryLabel)),
                            const SizedBox(height: 2),
                            Text(tag.note, style: AppText.body.copyWith(color: p.label)),
                          ],
                        ),
                      ),
                  ],
                ),
                GroupedSection(
                  hasLeading: false,
                  header: 'Mesajınız',
                  footer: 'Telefon numaraları paylaşılmaz; yazışma uygulama içinde olur.',
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Gap.lg),
                      child: CupertinoTextField.borderless(
                        controller: _message,
                        enabled: !_sending,
                        minLines: 3,
                        maxLines: 6,
                        maxLength: TagFoundScreen.messageMax,
                        keyboardType: TextInputType.multiline,
                        textCapitalization: TextCapitalization.sentences,
                        placeholder: 'Nerede bulduğunuzu ve nasıl teslim edebileceğinizi yazın',
                        cursorColor: p.tint,
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        style: AppText.body.copyWith(color: p.label),
                        placeholderStyle: AppText.body.copyWith(color: p.placeholder),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          BottomActionBar(
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _sending ? null : () => _notifyOwner(tag),
                child: _sending
                    ? CupertinoActivityIndicator(color: p.tertiaryLabel)
                    : const Text('Sahibine haber verin'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
