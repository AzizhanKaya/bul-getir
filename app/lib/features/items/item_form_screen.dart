import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/badges.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/models/category.dart';
import '../../data/models/item.dart';
import '../../data/repositories/auth_controller.dart';
import '../../data/repositories/item_repository.dart';
import '../../data/sync/sync_service.dart';
import 'item_form_rules.dart';
import 'location_pick.dart';
import 'widgets/category_picker.dart';
import 'widgets/mini_map.dart';
import 'widgets/photo_picker_field.dart';

/// Kayıp / Bulundu ilanı oluşturma ve düzenleme formu.
///
/// * `itemId == null` → yeni ilan ([type] türünde).
/// * `itemId` bir taslaksa → taslaktan devam (Yayınla / Taslak olarak kaydet).
/// * `itemId` yayınlanmış bir ilansa → düzenleme (ilan yayında kalır).
class ItemFormScreen extends StatefulWidget {
  const ItemFormScreen({super.key, this.type, this.itemId});

  final ItemType? type;
  final String? itemId;

  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

enum _Busy { publish, draft }

enum _LeaveChoice { stay, discard, saveDraft }

typedef _Snapshot = ({
  ItemType type,
  String title,
  String description,
  String? category,
  DateTime date,
  String place,
  LatLng? position,
  String? newPhoto,
  bool removePhoto,
});

class _ItemFormScreenState extends State<ItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleKey = GlobalKey();
  final _descKey = GlobalKey();
  final _categoryKey = GlobalKey();
  final _dateKey = GlobalKey();

  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _placeCtrl = TextEditingController();
  final _descFocus = FocusNode();

  Item? _item;
  bool _loading = true;
  Object? _loadError;
  String? _blockedMessage;

  ItemType _type = ItemType.lost;
  String? _category;
  DateTime _eventDate = DateTime.now();
  LatLng? _position;
  String? _newPhotoPath;
  bool _removePhoto = false;

  bool _submitted = false;
  _Busy? _busy;
  bool _closing = false;
  _Snapshot? _initial;

  bool get _isNew => widget.itemId == null;

  /// Yayınlanmış bir ilan düzenleniyor (taslak değil).
  bool get _isPublishedEdit => _item != null && !_item!.isDraft;

  bool get _dirty => _initial != null && _snapshot() != _initial;

  @override
  void initState() {
    super.initState();
    for (final c in [_titleCtrl, _descCtrl, _placeCtrl]) {
      c.addListener(_onTextChanged);
    }
    if (_isNew) {
      final item = context.read<ItemRepository>().newItem(widget.type ?? ItemType.lost);
      _apply(item);
    } else {
      _load();
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _placeCtrl.dispose();
    _descFocus.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    if (mounted && !_loading) setState(() {});
  }

  Future<void> _load() async {
    final repo = context.read<ItemRepository>();
    final uid = context.read<AuthController>().uid;
    try {
      final item = await repo.getItem(widget.itemId!);
      if (!mounted) return;
      if (item == null || item.isDeleted) {
        setState(() {
          _loading = false;
          _blockedMessage = 'Bu ilan bulunamadı. Kaldırılmış olabilir.';
        });
        return;
      }
      if (item.ownerId.isNotEmpty && uid.isNotEmpty && item.ownerId != uid) {
        setState(() {
          _loading = false;
          _blockedMessage = 'Yalnızca kendi ilanlarınızı düzenleyebilirsiniz.';
        });
        return;
      }
      setState(() => _apply(item));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = e;
      });
    }
  }

  void _retry() {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    _load();
  }

  void _apply(Item item) {
    _item = item;
    _type = item.type;
    _titleCtrl.text = item.title;
    _descCtrl.text = item.description;
    _placeCtrl.text = item.locationName;
    // Yeni ilan şablonunda kategori varsayılan olarak "Diğer" gelir; kullanıcı seçsin.
    _category = (_isNew || item.category.isEmpty) ? null : item.category;
    _eventDate = item.eventDate;
    _position = item.hasLocation ? LatLng(item.lat!, item.lng!) : null;
    _newPhotoPath = null;
    _removePhoto = false;
    _loading = false;
    _initial = _snapshot();
  }

  _Snapshot _snapshot() => (
        type: _type,
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        category: _category,
        date: _eventDate,
        place: _placeCtrl.text.trim(),
        position: _position,
        newPhoto: _newPhotoPath,
        removePhoto: _removePhoto,
      );

  bool get _isBlankNew {
    final s = _snapshot();
    return _isNew &&
        s.title.isEmpty &&
        s.description.isEmpty &&
        s.category == null &&
        s.place.isEmpty &&
        s.position == null &&
        s.newPhoto == null;
  }

  Item _buildItem() => _item!.copyWith(
        type: _type,
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        // Kategorisi seçilmemiş taslaklar boş kategoriyle saklanır.
        category: _category ?? '',
        eventDate: _eventDate,
        locationName: _placeCtrl.text.trim(),
        lat: _position?.latitude,
        lng: _position?.longitude,
        clearLocation: _position == null,
      );

  // ------------------------------------------------------------- Eylemler

  Future<void> _publish() async {
    FocusScope.of(context).unfocus();
    setState(() => _submitted = true);
    final formOk = _formKey.currentState?.validate() ?? false;
    final categoryError = ItemFormRules.validateCategory(_category);
    final dateError = ItemFormRules.validateEventDate(_eventDate);
    if (!formOk || categoryError != null || dateError != null) {
      final GlobalKey target;
      if (ItemFormRules.validateTitle(_titleCtrl.text) != null) {
        target = _titleKey;
      } else if (categoryError != null) {
        target = _categoryKey;
      } else if (ItemFormRules.validateDescription(_descCtrl.text) != null) {
        target = _descKey;
      } else {
        target = _dateKey;
      }
      _scrollTo(target);
      return;
    }
    await _save(asDraft: false);
  }

  Future<void> _saveDraft() async {
    FocusScope.of(context).unfocus();
    if (_isBlankNew) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Kaydetmek için önce birkaç bilgi girin')));
      return;
    }
    await _save(asDraft: true);
  }

  Future<void> _save({required bool asDraft}) async {
    if (_busy != null) return;
    final repo = context.read<ItemRepository>();
    final online = context.read<SyncService>().isOnline;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final wasPublished = _isPublishedEdit;
    setState(() => _busy = asDraft ? _Busy.draft : _Busy.publish);
    try {
      final saved = await repo.save(
        _buildItem(),
        asDraft: asDraft,
        newPhotoPath: _newPhotoPath,
        removePhoto: _removePhoto && _newPhotoPath == null,
      );
      if (!mounted) return;
      setState(() {
        _busy = null;
        _closing = true;
      });
      messenger.hideCurrentSnackBar();
      if (asDraft) {
        messenger.showSnackBar(SnackBar(
          content: const Text('Taslak kaydedildi'),
          action: SnackBarAction(label: 'Taslaklar', onPressed: () => router.push('/drafts')),
        ));
        _close(router, fallback: '/${saved.type.value}');
      } else if (wasPublished) {
        messenger.showSnackBar(SnackBar(
          content: Text(online
              ? 'Değişiklikler kaydedildi'
              : 'Değişiklikler kaydedildi. İnternet gelince gönderilecek.'),
        ));
        _close(router, fallback: '/items/${saved.id}');
      } else {
        messenger.showSnackBar(SnackBar(
          content: Text(online ? 'İlan yayınlandı' : 'İlan kaydedildi. İnternet gelince yayınlanacak.'),
        ));
        router.pushReplacement('/items/${saved.id}');
      }
    } catch (e) {
      debugPrint('İlan kaydedilemedi: $e');
      if (!mounted) return;
      setState(() => _busy = null);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Kaydedilemedi. Tekrar deneyin.')));
    }
  }

  void _close(GoRouter router, {required String fallback}) {
    if (router.canPop()) {
      router.pop();
    } else {
      router.go(fallback);
    }
  }

  Future<void> _onPopBlocked() async {
    if (_busy != null) return;
    final choice = await showDialog<_LeaveChoice>(
      context: context,
      builder: (context) => _isPublishedEdit
          ? AlertDialog(
              title: const Text('Değişiklikler kaydedilmedi'),
              content: const Text('Çıkarsanız yaptığınız değişiklikler kaybolur.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, _LeaveChoice.stay),
                  child: const Text('Düzenlemeye devam et'),
                ),
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                  onPressed: () => Navigator.pop(context, _LeaveChoice.discard),
                  child: const Text('Çık'),
                ),
              ],
            )
          : AlertDialog(
              title: const Text('Taslak olarak kaydedilsin mi?'),
              content: const Text('Kaydetmeden çıkarsanız girdiğiniz bilgiler kaybolur.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, _LeaveChoice.stay),
                  child: const Text('Vazgeç'),
                ),
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                  onPressed: () => Navigator.pop(context, _LeaveChoice.discard),
                  child: const Text('Çık'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, _LeaveChoice.saveDraft),
                  child: const Text('Kaydet'),
                ),
              ],
            ),
    );
    if (!mounted) return;
    switch (choice) {
      case _LeaveChoice.discard:
        setState(() => _closing = true);
        _close(GoRouter.of(context), fallback: '/${_type.value}');
      case _LeaveChoice.saveDraft:
        await _save(asDraft: true);
      case _LeaveChoice.stay:
      case null:
        break;
    }
  }

  void _scrollTo(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(ctx,
        duration: const Duration(milliseconds: 300), curve: Curves.easeOut, alignment: 0.1);
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final range = ItemFormRules.datePickerRange(_eventDate);
    final picked = await showDatePicker(
      context: context,
      initialDate: range.initial,
      firstDate: range.first,
      lastDate: range.last,
      helpText: ItemFormRules.eventDateLabel(_type),
      cancelText: 'Vazgeç',
      confirmText: 'Tamam',
    );
    if (picked == null || !mounted) return;
    setState(() => _eventDate = ItemFormRules.normalizePickedDate(picked));
  }

  void _setQuickDate(int daysAgo) {
    final now = DateTime.now();
    setState(() {
      _eventDate = daysAgo == 0
          ? now
          : ItemFormRules.normalizePickedDate(now.subtract(Duration(days: daysAgo)), now: now);
    });
  }

  void _togglePlace(CampusPlace place) {
    final text = _placeCtrl.text;
    if (ItemFormRules.isPlaceSelected(text, place)) {
      _placeCtrl.text = ItemFormRules.removePlace(text);
      if (_position == place.position) _position = null;
    } else {
      _placeCtrl.text = ItemFormRules.applyPlace(text, place);
      _position = place.position;
    }
    _placeCtrl.selection = TextSelection.collapsed(offset: _placeCtrl.text.length);
    setState(() {});
  }

  Future<void> _pickOnMap() async {
    FocusScope.of(context).unfocus();
    final text = _placeCtrl.text.trim();
    LocationPick? initial;
    if (_position != null) {
      initial = LocationPick(position: _position!, name: text);
    } else {
      final place = ItemFormRules.placePrefix(text);
      if (place != null) initial = LocationPick(position: place.position, name: text);
    }
    final pick = await context.push<LocationPick>('/location-picker', extra: initial);
    if (pick == null || !mounted) return;
    final name = pick.name.trim();
    if (name.isNotEmpty) {
      _placeCtrl.text = name;
      _placeCtrl.selection = TextSelection.collapsed(offset: name.length);
    }
    setState(() => _position = pick.position);
  }

  // ------------------------------------------------------------- Arayüz

  @override
  Widget build(BuildContext context) {
    final String title;
    if (_isNew) {
      title = 'Yeni ilan';
    } else if (_item?.isDraft ?? false) {
      title = 'Taslak';
    } else {
      title = 'İlanı düzenle';
    }

    if (_loading || _loadError != null || _blockedMessage != null || _item == null) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _blockedMessage != null
                ? EmptyState(icon: Icons.search_off_rounded, title: _blockedMessage!)
                : EmptyState(
                    icon: Icons.cloud_off_rounded,
                    title: 'İlan yüklenemedi',
                    message: 'İnternet bağlantınızı kontrol edip tekrar deneyin.',
                    action: FilledButton(onPressed: _retry, child: const Text('Tekrar dene')),
                  ),
      );
    }

    return PopScope<Object?>(
      canPop: _closing || !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onPopBlocked();
      },
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Scaffold(
          appBar: AppBar(
            title: Text(title),
            actions: [
              if (_isPublishedEdit)
                Padding(
                  padding: const EdgeInsets.only(right: Gap.lg),
                  child: Center(child: TypeBadge(_type)),
                ),
            ],
          ),
          body: Form(
            key: _formKey,
            autovalidateMode: _submitted ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.only(top: Gap.sm, bottom: Gap.xxl),
              children: _buildFields(context),
            ),
          ),
          bottomNavigationBar: _ActionBar(
            busy: _busy,
            showDraft: !_isPublishedEdit,
            primaryLabel: _isPublishedEdit ? 'Kaydet' : 'Yayınla',
            onPublish: _publish,
            onDraft: _saveDraft,
          ),
        ),
      ),
    );
  }

  List<Widget> _buildFields(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = AppColors.forType(_type);
    const pad = EdgeInsets.symmetric(horizontal: Gap.lg);
    final dateError = _submitted ? ItemFormRules.validateEventDate(_eventDate) : null;
    final categoryError = _submitted ? ItemFormRules.validateCategory(_category) : null;

    return [
      if (!_isPublishedEdit) ...[
        Padding(
          padding: pad,
          child: SegmentedButton<ItemType>(
            expandedInsets: EdgeInsets.zero,
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: ItemType.lost, label: Text('Kayıp'), icon: Icon(Icons.search_rounded)),
              ButtonSegment(
                  value: ItemType.found, label: Text('Bulundu'), icon: Icon(Icons.volunteer_activism_rounded)),
            ],
            selected: {_type},
            onSelectionChanged: (s) => setState(() => _type = s.first),
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: accent,
              selectedForegroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
              textStyle: theme.textTheme.labelLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.sm, Gap.lg, 0),
          child: Text(
            _type == ItemType.lost
                ? 'Kaybettiğiniz bir eşya için ilan açın.'
                : 'Bulduğunuz bir eşyayı sahibine ulaştırın.',
            style: theme.textTheme.bodySmall,
          ),
        ),
        const SizedBox(height: Gap.lg),
      ],
      Padding(
        padding: pad,
        child: PhotoPickerField(
          item: _item!,
          type: _type,
          newPhotoPath: _newPhotoPath,
          removed: _removePhoto,
          onPicked: (path) => setState(() {
            _newPhotoPath = path;
            _removePhoto = false;
          }),
          onRemoved: () => setState(() {
            _newPhotoPath = null;
            _removePhoto = true;
          }),
        ),
      ),
      const SizedBox(height: Gap.xl),
      Padding(
        padding: pad,
        child: TextFormField(
          key: _titleKey,
          controller: _titleCtrl,
          maxLength: ItemFormRules.titleMax,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          onFieldSubmitted: (_) => _descFocus.requestFocus(),
          validator: ItemFormRules.validateTitle,
          decoration: InputDecoration(
            labelText: 'Başlık',
            hintText: _type == ItemType.lost ? 'Örn. Siyah sırt çantası' : 'Örn. Mavi kalemlik',
          ),
        ),
      ),
      const SizedBox(height: Gap.md),
      _SectionLabel('Kategori', key: _categoryKey),
      Padding(
        padding: pad,
        child: CategoryPicker(
          selected: _category,
          type: _type,
          errorText: categoryError,
          onSelected: (id) => setState(() => _category = id),
        ),
      ),
      const SizedBox(height: Gap.xl),
      Padding(
        padding: pad,
        child: TextFormField(
          key: _descKey,
          controller: _descCtrl,
          focusNode: _descFocus,
          minLines: 3,
          maxLines: 6,
          maxLength: ItemFormRules.descriptionMax,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          validator: ItemFormRules.validateDescription,
          decoration: InputDecoration(
            labelText: 'Açıklama (isteğe bağlı)',
            alignLabelWithHint: true,
            hintText: 'Renk, marka, ayırt edici özellikler…',
            helperText: _type == ItemType.found
                ? 'Bir ayrıntıyı yazmayın; sahibini doğrulamak için sorarsınız.'
                : 'Telefon numarası paylaşmayın, iletişim uygulama içinden olur.',
            helperMaxLines: 2,
          ),
        ),
      ),
      const SizedBox(height: Gap.lg),
      Padding(
        padding: pad,
        child: KeyedSubtree(
          key: _dateKey,
          child: _DateField(
            label: ItemFormRules.eventDateLabel(_type),
            date: _eventDate,
            errorText: dateError,
            onTap: _pickDate,
          ),
        ),
      ),
      const SizedBox(height: Gap.sm),
      Padding(
        padding: pad,
        child: Wrap(
          spacing: Gap.sm,
          children: [
            _QuickChip(
              label: 'Bugün',
              selected: _isSameDay(_eventDate, DateTime.now()),
              type: _type,
              onTap: () => _setQuickDate(0),
            ),
            _QuickChip(
              label: 'Dün',
              selected: _isSameDay(_eventDate, DateTime.now().subtract(const Duration(days: 1))),
              type: _type,
              onTap: () => _setQuickDate(1),
            ),
          ],
        ),
      ),
      const SizedBox(height: Gap.md),
      const _SectionLabel('Yer'),
      SizedBox(
        height: 48,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: pad,
          itemCount: CampusPlace.all.length,
          separatorBuilder: (_, _) => const SizedBox(width: Gap.sm),
          itemBuilder: (context, i) {
            final place = CampusPlace.all[i];
            return _QuickChip(
              label: place.name,
              selected: ItemFormRules.isPlaceSelected(_placeCtrl.text, place),
              type: _type,
              onTap: () => _togglePlace(place),
            );
          },
        ),
      ),
      const SizedBox(height: Gap.md),
      Padding(
        padding: pad,
        child: TextFormField(
          controller: _placeCtrl,
          maxLength: ItemFormRules.placeMax,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            labelText: 'Yer tarifi',
            hintText: 'Örn. Kütüphane 2. kat, cam kenarı',
            prefixIcon: Icon(Icons.place_outlined),
            counterText: '',
          ),
        ),
      ),
      const SizedBox(height: Gap.md),
      Padding(
        padding: pad,
        child: _position == null
            ? OutlinedButton.icon(
                onPressed: _pickOnMap,
                icon: const Icon(Icons.map_outlined),
                label: const Text('Haritada işaretle'),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MiniMap(
                    position: _position!,
                    markerColor: accent,
                    height: 150,
                    onTap: _pickOnMap,
                    semanticLabel: 'Haritada işaretlenen yer. Değiştirmek için dokunun.',
                    overlay: Positioned(
                      top: Gap.sm,
                      right: Gap.sm,
                      child: IconButton.filledTonal(
                        tooltip: 'Konumu kaldır',
                        style: IconButton.styleFrom(
                          backgroundColor: scheme.surface.withValues(alpha: 0.92),
                          foregroundColor: scheme.onSurface,
                          side: BorderSide(color: scheme.outlineVariant),
                        ),
                        onPressed: () => setState(() => _position = null),
                        icon: const Icon(Icons.close_rounded, size: 20),
                      ),
                    ),
                  ),
                  const SizedBox(height: Gap.xs),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: _pickOnMap,
                      icon: const Icon(Icons.edit_location_alt_outlined, size: 18),
                      label: const Text('Konumu değiştir'),
                    ),
                  ),
                ],
              ),
      ),
    ];
  }

  static bool _isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.sm, Gap.lg, Gap.sm),
      child: Text(text, style: Theme.of(context).textTheme.titleSmall),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({required this.label, required this.date, required this.onTap, this.errorText});

  final String label;
  final DateTime date;
  final VoidCallback onTap;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$label: ${Fmt.date(date)}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Gap.radiusSm),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            errorText: errorText,
            prefixIcon: const Icon(Icons.event_outlined),
            suffixIcon: const Icon(Icons.expand_more_rounded),
          ),
          child: Text(Fmt.date(date), style: Theme.of(context).textTheme.bodyLarge),
        ),
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({required this.label, required this.selected, required this.type, required this.onTap});

  final String label;
  final bool selected;
  final ItemType type;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = AppColors.forType(type);
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      backgroundColor: scheme.surface,
      selectedColor: AppColors.softForType(type, theme.brightness),
      side: BorderSide(color: selected ? accent : scheme.outlineVariant),
      shape: const StadiumBorder(),
      labelStyle: theme.textTheme.labelLarge?.copyWith(
        color: selected ? accent : scheme.onSurface,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.busy,
    required this.showDraft,
    required this.primaryLabel,
    required this.onPublish,
    required this.onDraft,
  });

  final _Busy? busy;
  final bool showDraft;
  final String primaryLabel;
  final VoidCallback onPublish;
  final VoidCallback onDraft;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const spinner = SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.4));
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.md, Gap.lg, Gap.md),
          child: Row(
            children: [
              if (showDraft) ...[
                Expanded(
                  flex: 5,
                  child: OutlinedButton(
                    onPressed: busy == null ? onDraft : null,
                    child: busy == _Busy.draft
                        ? spinner
                        : const FittedBox(fit: BoxFit.scaleDown, child: Text('Taslak olarak kaydet')),
                  ),
                ),
                const SizedBox(width: Gap.md),
              ],
              Expanded(
                flex: 4,
                child: FilledButton(
                  onPressed: busy == null ? onPublish : null,
                  child: busy == _Busy.publish
                      ? SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.4, color: scheme.onPrimary),
                        )
                      : Text(primaryLabel),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
