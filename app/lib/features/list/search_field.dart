import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import 'filter_bar.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/glyph_icon.dart';

/// Yuvarlatılmış arama kutusu.
///
/// * Yazarken [debounce] kadar ara verilince [onChanged] çağrılır; klavyeden
///   "Ara" ile gönderince hemen çağrılır ve arama [onSave] ile geçmişe yazılır.
/// * Odaktayken ve kutu boşken son aramalar hap olarak gösterilir.
class ItemSearchField extends StatefulWidget {
  const ItemSearchField({
    super.key,
    required this.controller,
    required this.recentSearches,
    required this.onChanged,
    required this.onSave,
    required this.onClearRecent,
    this.focusNode,
    this.hintText = 'Ara',
    this.debounce = const Duration(milliseconds: 300),
  });

  final TextEditingController controller;

  /// Bir kez oluşturulmuş akış verilmelidir (her build'de yeni akış değil).
  final Stream<List<String>> recentSearches;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSave;
  final VoidCallback onClearRecent;
  final FocusNode? focusNode;
  final String hintText;
  final Duration debounce;

  /// Geçmişe yazılacak en kısa arama.
  static const int minSavedLength = 2;

  @override
  State<ItemSearchField> createState() => _ItemSearchFieldState();
}

class _ItemSearchFieldState extends State<ItemSearchField> {
  FocusNode? _ownFocus;
  Timer? _debounce;
  late bool _empty = widget.controller.text.isEmpty;
  bool _focused = false;

  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChange);
    widget.controller.addListener(_onTextChange);
  }

  @override
  void didUpdateWidget(covariant ItemSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onTextChange);
      widget.controller.addListener(_onTextChange);
      _empty = widget.controller.text.isEmpty;
    }
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownFocus)?.removeListener(_onFocusChange);
      _focus.addListener(_onFocusChange);
      _focused = _focus.hasFocus;
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    widget.controller.removeListener(_onTextChange);
    _focus.removeListener(_onFocusChange);
    _ownFocus?.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (_focus.hasFocus != _focused) setState(() => _focused = _focus.hasFocus);
  }

  void _onTextChange() {
    final empty = widget.controller.text.isEmpty;
    if (empty != _empty) setState(() => _empty = empty);
  }

  void _schedule(String _) {
    _debounce?.cancel();
    _debounce = Timer(widget.debounce, _emit);
  }

  /// Zamanlayıcı dolduğunda o anki metni bildirir (bu arada dışarıdan
  /// temizlenmişse boş metin gider).
  void _emit() {
    _debounce?.cancel();
    widget.onChanged(widget.controller.text);
  }

  void _submit(String text) {
    _emit();
    final q = text.trim();
    if (q.length >= ItemSearchField.minSavedLength) widget.onSave(q);
  }

  void _useRecent(String q) {
    widget.controller.value = TextEditingValue(
      text: q,
      selection: TextSelection.collapsed(offset: q.length),
    );
    _emit();
    widget.onSave(q);
    _focus.unfocus();
  }

  /// Temizleyince yeni arama yazılacağı varsayılır: kutu odağa alınır ve
  /// son aramalar görünür.
  void _clear() {
    widget.controller.clear();
    _emit();
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final radius = BorderRadius.circular(Gap.radius);
    OutlineInputBorder border(Color c, [double w = 1]) =>
        OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: c, width: w));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: widget.controller,
          focusNode: _focus,
          onChanged: _schedule,
          onSubmitted: _submit,
          textInputAction: TextInputAction.search,
          autocorrect: false,
          style: theme.textTheme.bodyLarge,
          decoration: InputDecoration(
            hintText: widget.hintText,
            filled: true,
            fillColor: scheme.surface,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            prefixIcon: Icon(Icons.search_rounded, color: scheme.onSurfaceVariant),
            suffixIcon: _empty
                ? null
                : IconButton(
                    tooltip: 'Aramayı temizle',
                    onPressed: _clear,
                    icon: Icon(Icons.close_rounded, color: scheme.onSurfaceVariant),
                  ),
            border: border(scheme.outlineVariant),
            enabledBorder: border(scheme.outlineVariant),
            focusedBorder: border(scheme.primary, 1.6),
          ),
        ),
        StreamBuilder<List<String>>(
          stream: widget.recentSearches,
          builder: (context, snap) {
            final recent = snap.data ?? const <String>[];
            final show = _focused && _empty && recent.isNotEmpty;
            return AnimatedSize(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: show
                  ? _RecentSearches(recent: recent, onUse: _useRecent, onClear: widget.onClearRecent)
                  : const SizedBox(width: double.infinity),
            );
          },
        ),
      ],
    );
  }
}

class _RecentSearches extends StatelessWidget {
  const _RecentSearches({required this.recent, required this.onUse, required this.onClear});

  final List<String> recent;
  final ValueChanged<String> onUse;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Gap.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Son aramalar',
                  style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
              TextButton(
                onPressed: onClear,
                style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                child: const Text('Temizle'),
              ),
            ],
          ),
          Wrap(
            spacing: Gap.sm,
            runSpacing: 2,
            children: [
              for (final q in recent.take(8))
                FilterPill(
                  key: ValueKey('recent-$q'),
                  label: q,
                  icon: const AppGlyph.icon(AppIcons.time),
                  onTap: () => onUse(q),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
