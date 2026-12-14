import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator, CupertinoTextField;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/glyph_icon.dart';
import '../../core/widgets/grouped.dart';
import '../../core/widgets/ios_dialogs.dart';
import '../../core/widgets/ios_page.dart';
import '../../data/models/category.dart';
import '../../data/models/qr_tag.dart';
import '../../data/repositories/tag_repository.dart';

/// Yeni QR etiket oluşturma / mevcut etiketi düzenleme (iOS gruplu form).
///
/// Düzenleme ekranı etiket silinince `TagFormScreen.deletedResult` ile kapanır.
class TagFormScreen extends StatefulWidget {
  const TagFormScreen({super.key, this.tagId});

  final String? tagId;

  /// Etiket silindiğinde ekranın `pop` sonucu.
  static const String deletedResult = 'deleted';

  @override
  State<TagFormScreen> createState() => _TagFormScreenState();
}

class _TagFormScreenState extends State<TagFormScreen> {
  final _label = TextEditingController();
  final _note = TextEditingController();
  String _category = Category.other.id;
  bool _active = true;

  QrTag? _original;
  late bool _loading = _isEdit;
  bool _saving = false;

  bool get _isEdit => widget.tagId != null;

  @override
  void initState() {
    super.initState();
    _label.addListener(_onChanged);
    _note.addListener(_onChanged);
    if (_isEdit) _load();
  }

  void _onChanged() => setState(() {});

  Future<void> _load() async {
    final tag = await context.read<TagRepository>().getLocal(widget.tagId!);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (tag == null || tag.isDeleted) return;
      _original = tag;
      _label.text = tag.label;
      _note.text = tag.note;
      _category = Category.byId(tag.category).id;
      _active = tag.isActive;
    });
  }

  @override
  void dispose() {
    _label.dispose();
    _note.dispose();
    super.dispose();
  }

  bool get _labelValid {
    final v = _label.text.trim().length;
    return v >= TagRepository.labelMin && v <= TagRepository.labelMax;
  }

  bool get _dirty {
    final o = _original;
    if (o == null) {
      return _label.text.trim().isNotEmpty || _note.text.trim().isNotEmpty || _category != Category.other.id;
    }
    return _label.text.trim() != o.label ||
        _note.text.trim() != o.note ||
        _category != Category.byId(o.category).id ||
        _active != o.isActive;
  }

  Future<void> _save() async {
    if (!_labelValid || _saving) return;
    FocusScope.of(context).unfocus();
    final repo = context.read<TagRepository>();
    setState(() => _saving = true);
    try {
      final original = _original;
      if (original != null) {
        await repo.update(
          original.copyWith(label: _label.text, note: _note.text, category: _category, isActive: _active),
        );
        if (!mounted) return;
        context.pop();
      } else {
        final tag = await repo.create(label: _label.text, note: _note.text, category: _category);
        if (!mounted) return;
        context.pushReplacement('/tags/${tag.id}');
      }
    } on TagFailure catch (e) {
      if (mounted) await showIosAlert(context, title: 'Etiket kaydedilemedi', message: e.message);
    } catch (e) {
      debugPrint('Etiket kaydedilemedi: $e');
      if (mounted) {
        await showIosAlert(
          context,
          title: 'Etiket kaydedilemedi',
          message: 'Bağlantınızı kontrol edip tekrar deneyin.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _cancel() async {
    if (_dirty) {
      final discard = await showIosActionSheet<bool>(
        context,
        message: 'Yaptığınız değişiklikler kaydedilmedi.',
        actions: const [SheetAction(label: 'Değişikliklerden vazgeçin', value: true, destructive: true)],
        cancelLabel: 'Düzenlemeye devam edin',
      );
      if (discard != true) return;
    }
    if (mounted) context.pop();
  }

  Future<void> _delete() async {
    final original = _original;
    if (original == null) return;
    final ok = await showIosActionSheet<bool>(
      context,
      title: 'Etiket silinsin mi?',
      message:
          'Bu QR kodu okutan kişiler artık size ulaşamaz. Yapıştırdığınız etiket geçersiz olur; '
          'bu işlem geri alınamaz.',
      actions: const [SheetAction(label: 'Etiketi silin', value: true, destructive: true)],
    );
    if (ok != true || !mounted) return;
    final repo = context.read<TagRepository>();
    setState(() => _saving = true);
    try {
      await repo.delete(original);
      if (!mounted) return;
      context.pop(TagFormScreen.deletedResult);
    } catch (e) {
      debugPrint('Etiket silinemedi: $e');
      if (!mounted) return;
      setState(() => _saving = false);
      await showIosAlert(context, title: 'Etiket silinemedi', message: 'Bağlantınızı kontrol edip tekrar deneyin.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _isEdit ? 'Etiket düzenleme' : 'Yeni etiket';
    if (_loading) {
      return InlinePage(
        title: title,
        body: const Center(child: CupertinoActivityIndicator()),
      );
    }
    if (_isEdit && _original == null) {
      return InlinePage(
        title: title,
        body: EmptyState(
          icon: AppIcons.qr,
          title: 'Etiket bulunamadı',
          message: 'Bu etiket silinmiş olabilir.',
          action: OutlinedButton(onPressed: () => context.pop(), child: const Text('Geri dönün')),
        ),
      );
    }

    final p = AppPalette.of(context);
    return InlinePage(
      title: title,
      leading: TextButton(
        onPressed: _saving ? null : _cancel,
        style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: Gap.sm)),
        child: const Text('Vazgeç'),
      ),
      trailing: _saving
          ? const SizedBox(width: Gap.minTap, height: Gap.minTap, child: CupertinoActivityIndicator())
          : TextButton(
              onPressed: _labelValid ? _save : null,
              style: TextButton.styleFrom(
                foregroundColor: p.tint,
                disabledForegroundColor: p.tertiaryLabel,
                padding: const EdgeInsets.symmetric(horizontal: Gap.sm),
                textStyle: AppText.headline,
              ),
              child: const Text('Kaydet'),
            ),
      body: ListView(
        padding: const EdgeInsets.only(top: Gap.lg, bottom: Gap.xxl),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          GroupedSection(
            hasLeading: false,
            header: 'Eşyanın adı',
            children: [
              _FieldCell(
                child: _field(
                  p,
                  controller: _label,
                  placeholder: 'Ör. Siyah sırt çantası',
                  maxLength: TagRepository.labelMax,
                  autofocus: !_isEdit,
                  textInputAction: TextInputAction.next,
                ),
              ),
            ],
          ),
          GroupedSection(
            hasLeading: false,
            header: 'Kategori',
            children: [
              // Wrap yalnızca satır genişliği kadar yer kaplar; hücre tam genişlikte kalsın.
              SizedBox(
                width: double.infinity,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: Gap.xs),
                  child: _CategoryPicker(
                    selected: _category,
                    onChanged: _saving ? null : (id) => setState(() => _category = id),
                  ),
                ),
              ),
            ],
          ),
          GroupedSection(
            hasLeading: false,
            header: 'Bulan kişiye not',
            footer:
                'İsteğe bağlı. Etiketi okutan kişi yalnızca adınızı ve bu notu görür; '
                'telefon numaranız görünmez.',
            children: [
              _FieldCell(
                child: _field(
                  p,
                  controller: _note,
                  placeholder: 'Ör. Lütfen uygulamadan yazın, teşekkürler.',
                  maxLength: TagRepository.noteMax,
                  minLines: 3,
                  maxLines: 6,
                ),
              ),
            ],
          ),
          if (_isEdit) ...[
            GroupedSection(
              hasLeading: false,
              footer: _active ? 'Okutan kişi size haber verebilir.' : 'Kapalıyken okutan kişi etiketi göremez.',
              children: [
                GroupedTile(
                  title: 'Etiket etkin',
                  trailing: Switch.adaptive(
                    value: _active,
                    onChanged: _saving ? null : (v) => setState(() => _active = v),
                  ),
                ),
              ],
            ),
            GroupedSection(
              hasLeading: false,
              children: [
                GroupedTile(
                  title: 'Etiketi silin',
                  destructive: true,
                  showChevron: false,
                  onTap: _saving ? null : _delete,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _field(
    AppPalette p, {
    required TextEditingController controller,
    required String placeholder,
    required int maxLength,
    int minLines = 1,
    int maxLines = 1,
    bool autofocus = false,
    TextInputAction? textInputAction,
  }) {
    return CupertinoTextField.borderless(
      controller: controller,
      enabled: !_saving,
      autofocus: autofocus,
      placeholder: placeholder,
      maxLength: maxLength,
      minLines: maxLines == 1 ? null : minLines,
      maxLines: maxLines,
      textInputAction: textInputAction,
      textCapitalization: TextCapitalization.sentences,
      keyboardType: maxLines == 1 ? TextInputType.text : TextInputType.multiline,
      cursorColor: p.tint,
      padding: const EdgeInsets.symmetric(vertical: 11),
      style: AppText.body.copyWith(color: p.label),
      placeholderStyle: AppText.body.copyWith(color: p.placeholder),
    );
  }
}

/// Gruplu bölüm içindeki metin alanı hücresi.
class _FieldCell extends StatelessWidget {
  const _FieldCell({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Gap.lg),
      child: child,
    );
  }
}

/// Kategori seçimi: glifli kapsül çipler. Seçili çip vurgu renginde.
class _CategoryPicker extends StatelessWidget {
  const _CategoryPicker({required this.selected, required this.onChanged});

  final String selected;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Wrap(
      spacing: Gap.sm,
      children: [
        for (final c in Category.all)
          Semantics(
            button: true,
            selected: c.id == selected,
            label: c.name,
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onChanged == null ? null : () => onChanged!(c.id),
              child: ConstrainedBox(
                // Görünen kapsül 34 pt; dokunma alanı 44 pt.
                constraints: const BoxConstraints(minHeight: Gap.minTap),
                child: Center(
                  widthFactor: 1,
                  child: AnimatedContainer(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 150),
                    height: 34,
                    padding: const EdgeInsets.symmetric(horizontal: Gap.md),
                    decoration: BoxDecoration(
                      color: c.id == selected ? p.tintFill : p.tertiaryFill,
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GlyphIcon(c.glyph, size: 16, color: c.id == selected ? p.onTint : p.secondaryLabel),
                        const SizedBox(width: 6),
                        Text(
                          c.name,
                          style: AppText.subheadline.copyWith(
                            color: c.id == selected ? p.onTint : p.label,
                            fontWeight: c.id == selected ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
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
