import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoSearchTextField;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icons.dart';

/// iOS arama alanı.
///
/// * Yazarken [debounce] kadar ara verilince [onChanged] çağrılır; klavyeden
///   "Ara" ile gönderince hemen çağrılır ve arama [onSave] ile geçmişe yazılır.
/// * Odaktayken ve alan boşken son aramalar liste olarak gösterilir.
class ItemSearchField extends StatefulWidget {
  const ItemSearchField({
    super.key,
    required this.controller,
    required this.recentSearches,
    required this.onChanged,
    required this.onSave,
    required this.onClearRecent,
    this.focusNode,
    this.placeholder = 'Arayın',
    this.debounce = const Duration(milliseconds: 300),
  });

  final TextEditingController controller;

  /// Bir kez oluşturulmuş akış verilmelidir (her build'de yeni akış değil).
  final Stream<List<String>> recentSearches;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSave;
  final VoidCallback onClearRecent;
  final FocusNode? focusNode;
  final String placeholder;
  final Duration debounce;

  /// Geçmişe yazılacak en kısa arama.
  static const int minSavedLength = 2;

  /// Gösterilen en fazla son arama.
  static const int maxRecent = 5;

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

  /// Temizleyince yeni arama yazılacağı varsayılır: alan odakta kalır ve
  /// son aramalar görünür.
  void _clear() {
    widget.controller.clear();
    _emit();
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        CupertinoSearchTextField(
          controller: widget.controller,
          focusNode: _focus,
          placeholder: widget.placeholder,
          onChanged: _schedule,
          onSubmitted: _submit,
          onSuffixTap: _clear,
          autocorrect: false,
          style: AppText.body.copyWith(color: p.label),
          placeholderStyle: AppText.body.copyWith(color: p.placeholder),
          backgroundColor: p.tertiaryFill,
          itemColor: p.secondaryLabel,
          borderRadius: BorderRadius.circular(Gap.radius),
        ),
        StreamBuilder<List<String>>(
          stream: widget.recentSearches,
          builder: (context, snap) {
            final recent = snap.data ?? const <String>[];
            final show = _focused && _empty && recent.isNotEmpty;
            return AnimatedSize(
              duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: show
                  ? _RecentSearches(
                      recent: recent.take(ItemSearchField.maxRecent).toList(),
                      onUse: _useRecent,
                      onClear: widget.onClearRecent,
                    )
                  : const SizedBox(width: double.infinity),
            );
          },
        ),
      ],
    );
  }
}

/// iOS "Son Aramalar" listesi: başlık, sağda "Temizleyin", altında satırlar.
class _RecentSearches extends StatelessWidget {
  const _RecentSearches({required this.recent, required this.onUse, required this.onClear});

  final List<String> recent;
  final ValueChanged<String> onUse;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Gap.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text('Son aramalar', style: AppText.headline.copyWith(color: p.label)),
                ),
              ),
              TextButton(
                onPressed: onClear,
                style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: Gap.sm)),
                child: const Text('Temizleyin'),
              ),
            ],
          ),
          for (var i = 0; i < recent.length; i++)
            _RecentRow(
              key: ValueKey('recent-${recent[i]}'),
              query: recent[i],
              separator: i < recent.length - 1,
              onTap: () => onUse(recent[i]),
            ),
        ],
      ),
    );
  }
}

class _RecentRow extends StatelessWidget {
  const _RecentRow({super.key, required this.query, required this.separator, required this.onTap});

  final String query;
  final bool separator;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Semantics(
      button: true,
      label: 'Son arama: $query',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Gap.minTap),
          child: Row(
            children: [
              Icon(AppIcons.time, size: 18, color: p.secondaryLabel),
              const SizedBox(width: Gap.md),
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: separator ? Border(bottom: BorderSide(color: p.separator, width: 0.5)) : null,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Text(
                      query,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body.copyWith(color: p.tint),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
