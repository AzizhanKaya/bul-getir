import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/section_header.dart';
import '../../data/models/category.dart';
import '../../data/models/qr_tag.dart';
import '../../data/repositories/tag_repository.dart';
import '../../core/widgets/glyph_icon.dart';

/// Yeni QR etiket oluşturma / mevcut etiketi düzenleme.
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
  final _formKey = GlobalKey<FormState>();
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
    if (_isEdit) _load();
  }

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

  static String? _validateLabel(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Eşyanın adını yaz';
    if (v.length < TagRepository.labelMin) return 'En az ${TagRepository.labelMin} karakter yaz';
    if (v.length > TagRepository.labelMax) return 'En fazla ${TagRepository.labelMax} karakter olabilir';
    return null;
  }

  static String? _validateNote(String? value) {
    final v = value?.trim() ?? '';
    if (v.length > TagRepository.noteMax) return 'En fazla ${TagRepository.noteMax} karakter olabilir';
    return null;
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final repo = context.read<TagRepository>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      final original = _original;
      if (original != null) {
        await repo.update(
          original.copyWith(label: _label.text, note: _note.text, category: _category, isActive: _active),
        );
        if (!mounted) return;
        messenger.showSnackBar(const SnackBar(content: Text('Etiket güncellendi')));
        context.pop();
      } else {
        final tag = await repo.create(label: _label.text, note: _note.text, category: _category);
        if (!mounted) return;
        context.pushReplacement('/tags/${tag.id}');
      }
    } on TagFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      debugPrint('Etiket kaydedilemedi: $e');
      messenger.showSnackBar(const SnackBar(content: Text('Etiket kaydedilemedi. Tekrar dene.')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final original = _original;
    if (original == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Etiket silinsin mi?'),
        content: const Text(
          'Bu QR kodu okutan kişiler artık sana ulaşamaz. Yapıştırdığın etiket geçersiz olur ve bu işlem geri alınamaz.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Vazgeç')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final repo = context.read<TagRepository>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await repo.delete(original);
      if (!mounted) return;
      messenger.showSnackBar(const SnackBar(content: Text('Etiket silindi')));
      context.pop(TagFormScreen.deletedResult);
    } catch (e) {
      debugPrint('Etiket silinemedi: $e');
      messenger.showSnackBar(const SnackBar(content: Text('Etiket silinemedi. Tekrar dene.')));
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _isEdit ? 'Etiketi düzenle' : 'Yeni etiket';
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_isEdit && _original == null) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: EmptyState(
          icon: Icons.qr_code_2_rounded,
          title: 'Etiket bulunamadı',
          message: 'Bu etiket silinmiş olabilir.',
          action: OutlinedButton(onPressed: () => context.pop(), child: const Text('Geri dön')),
        ),
      );
    }

    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Column(
        children: [
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.sm, Gap.lg, Gap.xl),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  if (!_isEdit) ...[
                    Text(
                      'Etiketi yazdırıp eşyana yapıştıracaksın. Bulan kişi okutunca adını ve notunu görür, telefon numaran görünmez.',
                      style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                    ),
                    const SizedBox(height: Gap.xl),
                  ],
                  TextFormField(
                    controller: _label,
                    enabled: !_saving,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    maxLength: TagRepository.labelMax,
                    decoration: const InputDecoration(labelText: 'Eşyanın adı', hintText: 'Ör. Siyah sırt çantası'),
                    validator: _validateLabel,
                  ),
                  const SectionHeader('Kategori', padding: EdgeInsets.fromLTRB(0, Gap.md, 0, Gap.sm)),
                  _CategoryPicker(
                    selected: _category,
                    onChanged: _saving ? null : (id) => setState(() => _category = id),
                  ),
                  const SizedBox(height: Gap.xl),
                  TextFormField(
                    controller: _note,
                    enabled: !_saving,
                    textCapitalization: TextCapitalization.sentences,
                    minLines: 2,
                    maxLines: 4,
                    maxLength: TagRepository.noteMax,
                    decoration: const InputDecoration(
                      labelText: 'Bulan kişiye not (isteğe bağlı)',
                      hintText: 'Ör. Bulursan lütfen uygulamadan yaz, teşekkürler!',
                      alignLabelWithHint: true,
                    ),
                    validator: _validateNote,
                  ),
                  if (_isEdit) ...[
                    const SizedBox(height: Gap.md),
                    Card(
                      child: SwitchListTile(
                        value: _active,
                        onChanged: _saving ? null : (v) => setState(() => _active = v),
                        title: const Text('Etiket aktif'),
                        subtitle: Text(
                          _active ? 'Okutan kişi sana haber verebilir.' : 'Kapalıyken okutan kişi etiketi göremez.',
                        ),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Gap.radius)),
                      ),
                    ),
                    const SizedBox(height: Gap.xl),
                    Center(
                      child: TextButton.icon(
                        style: TextButton.styleFrom(foregroundColor: AppColors.danger, minimumSize: const Size(44, 48)),
                        onPressed: _saving ? null : _delete,
                        icon: const Icon(Icons.delete_outline_rounded),
                        label: const Text('Etiketi sil'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          _BottomBar(
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.4))
                  : Text(_isEdit ? 'Kaydet' : 'Etiketi oluştur'),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryPicker extends StatelessWidget {
  const _CategoryPicker({required this.selected, required this.onChanged});

  final String selected;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Çiplerin 48 px dokunma alanı zaten dikey boşluk bırakır.
    return Wrap(
      spacing: Gap.sm,
      children: [
        for (final c in Category.all)
          Builder(
            builder: (context) {
              final isSelected = c.id == selected;
              final fg = isSelected ? Colors.white : scheme.onSurface;
              return ChoiceChip(
                selected: isSelected,
                onSelected: onChanged == null ? null : (_) => onChanged!(c.id),
                avatar: GlyphIcon(c.glyph, size: 18, color: isSelected ? Colors.white : scheme.onSurfaceVariant),
                label: Text(c.name),
                labelStyle: TextStyle(color: fg, fontWeight: FontWeight.w600),
              );
            },
          ),
      ],
    );
  }
}

/// Klavye açıldığında da görünen alt eylem çubuğu.
class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: Gap.sm),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.md, Gap.lg, Gap.sm),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
  }
}
