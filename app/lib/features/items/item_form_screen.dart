import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/badges.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/grouped.dart';
import '../../core/widgets/ios_dialogs.dart';
import '../../core/widgets/ios_page.dart';
import '../../core/widgets/section_header.dart';
import '../../data/models/category.dart';
import '../../data/models/item.dart';
import '../../data/repositories/auth_controller.dart';
import '../../data/repositories/item_repository.dart';
import '../../data/sync/sync_service.dart';
import 'item_form_rules.dart';
import 'location_pick.dart';
import 'widgets/category_picker.dart';
import 'widgets/ios_controls.dart';
import 'widgets/mini_map.dart';
import 'widgets/photo_picker_field.dart';

/// Kayıp / Bulundu ilanı oluşturma ve düzenleme formu (iOS gruplu form).
///
/// * `itemId == null` → yeni ilan ([type] türünde).
/// * `itemId` bir taslaksa → taslaktan devam.
/// * `itemId` yayınlanmış bir ilansa → düzenleme (ilan yayında kalır).
class ItemFormScreen extends StatefulWidget {
  const ItemFormScreen({super.key, this.type, this.itemId});

  final ItemType? type;
  final String? itemId;

  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

enum _Busy { publish, draft }

enum _LeaveChoice { discard, saveDraft }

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

  bool get _dirty => _initial != null && _snapshot() != _initial && !_isBlankNew;

  /// Yayınlamak için gereken her şey doğru mu (gezinme çubuğundaki düğme için).
  bool get _valid =>
      ItemFormRules.validateTitle(_titleCtrl.text) == null &&
      ItemFormRules.validateCategory(_category) == null &&
      ItemFormRules.validateDescription(_descCtrl.text) == null &&
      ItemFormRules.validateEventDate(_eventDate) == null;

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
    final titleError = ItemFormRules.validateTitle(_titleCtrl.text);
    final descriptionError = ItemFormRules.validateDescription(_descCtrl.text);
    final categoryError = ItemFormRules.validateCategory(_category);
    final dateError = ItemFormRules.validateEventDate(_eventDate);
    if (titleError != null || descriptionError != null || categoryError != null || dateError != null) {
      final GlobalKey target;
      if (titleError != null) {
        target = _titleKey;
      } else if (categoryError != null) {
        target = _categoryKey;
      } else if (descriptionError != null) {
        target = _descKey;
      } else {
        target = _dateKey;
      }
      _scrollTo(target);
      return;
    }
    await _save(asDraft: false);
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
        messenger.showSnackBar(
          SnackBar(
            content: const Text('Taslak kaydedildi'),
            action: SnackBarAction(label: 'Taslaklar', onPressed: () => router.push('/drafts')),
          ),
        );
        _close(router, fallback: '/${saved.type.value}');
      } else if (wasPublished) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              online ? 'Değişiklikler kaydedildi' : 'Değişiklikler kaydedildi. İnternet gelince gönderilecek.',
            ),
          ),
        );
        _close(router, fallback: '/items/${saved.id}');
      } else {
        messenger.showSnackBar(
          SnackBar(content: Text(online ? 'İlan yayınlandı' : 'İlan kaydedildi. İnternet gelince yayınlanacak.')),
        );
        router.pushReplacement('/items/${saved.id}');
      }
    } catch (e) {
      debugPrint('İlan kaydedilemedi: $e');
      if (!mounted) return;
      setState(() => _busy = null);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('İlan kaydedilemedi. Tekrar deneyin.')));
    }
  }

  void _close(GoRouter router, {required String fallback}) {
    if (router.canPop()) {
      router.pop();
    } else {
      router.go(fallback);
    }
  }

  /// "Vazgeç": değişiklik yoksa kapanır, varsa ne yapılacağı sorulur.
  void _cancel() {
    FocusScope.of(context).unfocus();
    if (_closing || !_dirty) {
      setState(() => _closing = true);
      _close(GoRouter.of(context), fallback: '/${_type.value}');
      return;
    }
    _onPopBlocked();
  }

  Future<void> _onPopBlocked() async {
    if (_busy != null) return;
    final choice = await showIosActionSheet<_LeaveChoice>(
      context,
      message: _isPublishedEdit
          ? 'Kaydetmeden çıkarsanız yaptığınız değişiklikler kaybolur.'
          : 'Kaydetmeden çıkarsanız girdiğiniz bilgiler kaybolur.',
      actions: [
        if (!_isPublishedEdit) const SheetAction(label: 'Taslak olarak kaydedin', value: _LeaveChoice.saveDraft),
        const SheetAction(label: 'Değişiklikleri silin', value: _LeaveChoice.discard, destructive: true),
      ],
      cancelLabel: 'Düzenlemeye devam edin',
    );
    if (!mounted) return;
    switch (choice) {
      case _LeaveChoice.discard:
        setState(() => _closing = true);
        _close(GoRouter.of(context), fallback: '/${_type.value}');
      case _LeaveChoice.saveDraft:
        await _save(asDraft: true);
      case null:
        break;
    }
  }

  void _scrollTo(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 250), curve: Curves.easeOut, alignment: 0.1);
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final range = ItemFormRules.datePickerRange(_eventDate);
    final picked = await showIosDatePicker(
      context,
      title: ItemFormRules.eventDateLabel(_type),
      initial: range.initial,
      minimum: range.first,
      maximum: range.last,
    );
    if (picked == null || !mounted) return;
    setState(() => _eventDate = ItemFormRules.normalizePickedDate(picked));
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
    final title = _isPublishedEdit ? 'İlanı düzenleyin' : 'Yeni ilan';

    if (_loading || _loadError != null || _blockedMessage != null || _item == null) {
      final p = AppPalette.of(context);
      return InlinePage(
        title: title,
        body: _loading
            ? const Center(child: CupertinoActivityIndicator(radius: 12))
            : _blockedMessage != null
            ? EmptyState(icon: AppIcons.search, color: p.secondaryLabel, title: _blockedMessage!)
            : EmptyState(
                icon: AppIcons.offline,
                title: 'İlan yüklenemedi',
                message: 'İnternet bağlantınızı kontrol edip tekrar deneyin.',
                action: FilledButton(onPressed: _retry, child: const Text('Tekrar deneyin')),
              ),
      );
    }

    final busy = _busy != null;
    return PopScope<Object?>(
      canPop: _closing || !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onPopBlocked();
      },
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: InlinePage(
          title: title,
          leading: TextButton(
            onPressed: busy ? null : _cancel,
            style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(44, 44)),
            child: const Text('Vazgeç'),
          ),
          trailing: _NavPublishButton(
            label: _isPublishedEdit ? 'Kaydet' : 'Yayınla',
            busy: _busy == _Busy.publish,
            onPressed: _valid && !busy ? _publish : null,
          ),
          body: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.only(top: Gap.lg, bottom: Gap.xxl),
            children: _buildFields(context),
          ),
          bottom: BottomActionBar(
            child: FilledButton(
              key: const ValueKey('publish-bottom'),
              onPressed: busy ? null : _publish,
              child: _busy == _Busy.publish
                  ? CupertinoActivityIndicator(color: AppPalette.of(context).secondaryLabel)
                  : Text(_isPublishedEdit ? 'Değişiklikleri kaydedin' : 'İlanı yayınlayın'),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildFields(BuildContext context) {
    final p = AppPalette.of(context);
    const pad = EdgeInsets.symmetric(horizontal: Gap.page);
    final dateError = _submitted ? ItemFormRules.validateEventDate(_eventDate) : null;
    final categoryError = _submitted ? ItemFormRules.validateCategory(_category) : null;
    InputDecoration field(String hint, {String? counter}) => InputDecoration(
      hintText: hint,
      filled: false,
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      errorBorder: InputBorder.none,
      focusedErrorBorder: InputBorder.none,
      contentPadding: const EdgeInsets.fromLTRB(Gap.lg, 12, Gap.lg, 12),
      counterText: counter,
      // Hata metni alanın altında [InlineError] ile gösterilir.
      errorStyle: const TextStyle(fontSize: 0, height: 0),
    );
    final titleError = _submitted ? ItemFormRules.validateTitle(_titleCtrl.text) : null;

    return [
      if (!_isPublishedEdit) ...[
        Padding(
          padding: pad,
          child: IosSegmented<ItemType>(
            groupValue: _type,
            children: const {
              ItemType.lost: Text('Kayıp', key: ValueKey('type-lost')),
              ItemType.found: Text('Bulundu', key: ValueKey('type-found')),
            },
            onChanged: (t) => setState(() => _type = t),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(Gap.page + Gap.xs, Gap.sm, Gap.page, 0),
          child: Text(
            _type == ItemType.lost
                ? 'Kaybettiğiniz bir eşya için ilan verin.'
                : 'Bulduğunuz bir eşyayı sahibine ulaştırın.',
            style: AppText.footnote.copyWith(color: p.secondaryLabel),
          ),
        ),
      ] else
        Padding(
          padding: const EdgeInsets.fromLTRB(Gap.page + Gap.xs, 0, Gap.page, 0),
          child: Align(alignment: Alignment.centerLeft, child: TypeBadge(_type)),
        ),
      const SizedBox(height: Gap.lg),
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
      GroupedSection(
        header: 'Başlık',
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: _titleKey,
                controller: _titleCtrl,
                maxLength: ItemFormRules.titleMax,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                onFieldSubmitted: (_) => _descFocus.requestFocus(),
                style: AppText.body.copyWith(color: p.label),
                decoration: field(
                  _type == ItemType.lost ? 'Örn. Siyah sırt çantası' : 'Örn. Mavi kalemlik',
                  counter: '',
                ),
              ),
              if (titleError != null)
                Padding(padding: const EdgeInsets.fromLTRB(Gap.lg, 0, Gap.lg, Gap.md), child: InlineError(titleError)),
            ],
          ),
        ],
      ),
      KeyedSubtree(
        key: _categoryKey,
        child: const SectionHeader('Kategori', padding: EdgeInsets.fromLTRB(Gap.page + Gap.lg, Gap.lg, 20, 6)),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, Gap.lg),
        child: CategoryPicker(
          selected: _category,
          errorText: categoryError,
          onSelected: (id) => setState(() => _category = id),
        ),
      ),
      GroupedSection(
        header: 'Açıklama',
        footer: _type == ItemType.found
            ? 'Ayırt edici bir ayrıntıyı yazmayın; sahibini doğrulamak için sorabilirsiniz.'
            : 'Telefon numaranızı paylaşmayın; iletişim uygulama içinden yapılır.',
        children: [
          TextFormField(
            key: _descKey,
            controller: _descCtrl,
            focusNode: _descFocus,
            minLines: 3,
            maxLines: 6,
            maxLength: ItemFormRules.descriptionMax,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            style: AppText.body.copyWith(color: p.label),
            decoration: field('Renk, marka, ayırt edici özellikler (isteğe bağlı)'),
          ),
        ],
      ),
      KeyedSubtree(
        key: _dateKey,
        child: GroupedSection(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GroupedTile(
                  key: const ValueKey('date-row'),
                  leading: Icon(AppIcons.date, size: 22, color: p.secondaryLabel),
                  title: ItemFormRules.eventDateLabel(_type),
                  value: _dateLabel(_eventDate),
                  onTap: _pickDate,
                ),
                if (dateError != null)
                  Padding(padding: const EdgeInsets.fromLTRB(Gap.lg, 0, Gap.lg, Gap.md), child: InlineError(dateError)),
              ],
            ),
          ],
        ),
      ),
      GroupedSection(
        header: 'Yer',
        footer: 'Kampüs yerini seçip ayrıntıyı yazabilirsiniz; örneğin "Merkez Kütüphane, 2. kat".',
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: CapsuleChip.extent + Gap.sm,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: Gap.xs),
                  itemCount: CampusPlace.all.length,
                  separatorBuilder: (_, _) => const SizedBox(width: Gap.sm),
                  itemBuilder: (context, i) {
                    final place = CampusPlace.all[i];
                    return CapsuleChip(
                      key: ValueKey('place-${place.name}'),
                      label: place.name,
                      selected: ItemFormRules.isPlaceSelected(_placeCtrl.text, place),
                      onTap: () => _togglePlace(place),
                    );
                  },
                ),
              ),
              const InsetDivider(),
              TextFormField(
                key: const ValueKey('place-field'),
                controller: _placeCtrl,
                maxLength: ItemFormRules.placeMax,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                style: AppText.body.copyWith(color: p.label),
                decoration: field('Yer tarifi, örn. Kütüphane 2. kat', counter: ''),
              ),
              InsetDivider(indent: _position == null ? Gap.lg : 0),
              if (_position != null) ...[
                MiniMap(
                  position: _position!,
                  markerColor: p.forType(_type),
                  height: 140,
                  borderRadius: 0,
                  onTap: _pickOnMap,
                  semanticLabel: 'Haritada işaretlenen yer. Değiştirmek için dokunun.',
                ),
                const InsetDivider(indent: 0),
              ],
              GroupedTile(
                leading: Icon(AppIcons.map, size: 22, color: p.tint),
                title: _position == null ? 'Haritada işaretleyin' : 'Konumu değiştirin',
                onTap: _pickOnMap,
              ),
              if (_position != null) ...[
                const InsetDivider(indent: 62),
                GroupedTile(
                  leading: Icon(AppIcons.delete, size: 22, color: p.danger),
                  title: 'Konumu kaldırın',
                  destructive: true,
                  showChevron: false,
                  onTap: () => setState(() => _position = null),
                ),
              ],
            ],
          ),
        ],
      ),
    ];
  }

  static String _dateLabel(DateTime d) {
    final rel = Fmt.relativeDay(d);
    return rel == 'Bugün' || rel == 'Dün' ? rel : Fmt.date(d);
  }
}

/// Gezinme çubuğundaki kalın "Yayınla": form geçerli olana kadar pasif.
class _NavPublishButton extends StatelessWidget {
  const _NavPublishButton({required this.label, required this.busy, required this.onPressed});

  final String label;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    if (busy) {
      return const SizedBox(width: 44, height: 44, child: Center(child: CupertinoActivityIndicator()));
    }
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        padding: EdgeInsets.zero,
        minimumSize: const Size(44, 44),
        disabledForegroundColor: p.tertiaryLabel,
        textStyle: AppText.headline,
      ),
      child: Text(label),
    );
  }
}
