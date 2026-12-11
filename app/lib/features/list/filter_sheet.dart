import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/glyph_icon.dart';
import '../../core/widgets/grouped.dart';
import '../../data/local/item_dao.dart';
import '../items/widgets/ios_controls.dart';
import 'item_filter.dart';

/// Filtre sayfasını açar. "Uygulayın" ile yeni filtre, kapatılırsa `null` döner.
Future<ItemFilter?> showItemFilterSheet(BuildContext context, {required ItemFilter filter}) {
  return showModalBottomSheet<ItemFilter>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    builder: (_) => FilterSheet(initial: filter),
  );
}

/// iOS sayfası: tarih aralığı, durum ve sıralama gruplu bölümlerde.
class FilterSheet extends StatefulWidget {
  const FilterSheet({super.key, required this.initial});

  final ItemFilter initial;

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

enum _RangeEnd { from, to }

class _FilterSheetState extends State<FilterSheet> {
  late ItemFilter _draft = widget.initial;

  void _update(ItemFilter next) => setState(() => _draft = next);

  DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  /// Hazır aralığa dokunmak seçer; seçiliyse kaldırır.
  void _togglePreset(DatePreset preset) {
    final current = _draft.effectiveDatePreset;
    if (current == preset) {
      _update(_draft.withDatePreset(DatePreset.any));
    } else if (preset == DatePreset.custom) {
      final from = _draft.customFrom ?? _today.subtract(const Duration(days: 6));
      final to = _draft.customTo ?? _today;
      _update(_draft.withDatePreset(DatePreset.custom, from: from, to: to));
    } else {
      _update(_draft.withDatePreset(preset));
    }
  }

  Future<void> _pickRangeEnd(_RangeEnd end) async {
    final today = _today;
    final first = DateTime(today.year - 2, 1, 1);
    final from = _draft.customFrom ?? today;
    final to = _draft.customTo ?? today;
    final initial = end == _RangeEnd.from ? from : to;
    final picked = await showIosDatePicker(
      context,
      title: end == _RangeEnd.from ? 'Başlangıç' : 'Bitiş',
      initial: initial.isAfter(today) ? today : initial,
      minimum: first,
      maximum: today,
    );
    if (picked == null || !mounted) return;
    var nextFrom = end == _RangeEnd.from ? picked : from;
    var nextTo = end == _RangeEnd.to ? picked : to;
    if (nextFrom.isAfter(nextTo)) {
      // Başlangıç bitişten sonraya alınırsa aralık tek güne iner.
      if (end == _RangeEnd.from) {
        nextTo = nextFrom;
      } else {
        nextFrom = nextTo;
      }
    }
    _update(_draft.withDatePreset(DatePreset.custom, from: nextFrom, to: nextTo));
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final date = _draft.effectiveDatePreset;
    final custom = date == DatePreset.custom;

    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetGrabber(),
          SizedBox(
            height: Gap.minTap,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Semantics(
                  header: true,
                  child: Text('Filtrele', style: AppText.headline.copyWith(color: p.label)),
                ),
                Positioned(
                  left: Gap.sm,
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Vazgeç'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.sm),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GroupedSection(
                    header: 'Tarih',
                    footer: date == DatePreset.any ? 'Seçmezseniz tüm tarihler gösterilir.' : null,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(Gap.md, Gap.xs, Gap.md, Gap.xs),
                            child: Wrap(
                              spacing: Gap.sm,
                              children: [
                                for (final preset in DatePreset.values)
                                  if (preset != DatePreset.any)
                                    CapsuleChip(
                                      key: ValueKey('date-${preset.name}'),
                                      label: preset.label,
                                      glyph: preset == DatePreset.custom
                                          ? const AppGlyph.icon(AppIcons.date)
                                          : null,
                                      selected: date == preset,
                                      onTap: () => _togglePreset(preset),
                                    ),
                              ],
                            ),
                          ),
                          if (custom) ...[
                            const InsetDivider(),
                            GroupedTile(
                              key: const ValueKey('range-from'),
                              title: 'Başlangıç',
                              value: Fmt.date(_draft.customFrom!),
                              onTap: () => _pickRangeEnd(_RangeEnd.from),
                            ),
                            const InsetDivider(),
                            GroupedTile(
                              key: const ValueKey('range-to'),
                              title: 'Bitiş',
                              value: Fmt.date(_draft.customTo!),
                              onTap: () => _pickRangeEnd(_RangeEnd.to),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                  GroupedSection(
                    header: 'Durum',
                    children: [
                      _SegmentCell<StatusFilter>(
                        groupValue: _draft.status,
                        values: StatusFilter.values,
                        label: (s) => s.label,
                        keyFor: (s) => ValueKey('status-${s.name}'),
                        onChanged: (s) => _update(_draft.copyWith(status: s)),
                      ),
                    ],
                  ),
                  GroupedSection(
                    header: 'Sıralama',
                    children: [
                      _SegmentCell<ItemSort>(
                        groupValue: _draft.sort,
                        values: ItemSort.values,
                        label: (s) => s.label,
                        keyFor: (s) => ValueKey('sort-${s.name}'),
                        onChanged: (s) => _update(_draft.copyWith(sort: s)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, Gap.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(_draft),
                  child: const Text('Uygulayın'),
                ),
                const SizedBox(height: Gap.xs),
                TextButton(
                  onPressed: _draft.sheetFilterCount == 0 ? null : () => _update(_draft.clearSheet()),
                  child: const Text('Filtreleri temizleyin'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Gruplu hücre içinde iOS bölümlü denetim.
class _SegmentCell<T extends Object> extends StatelessWidget {
  const _SegmentCell({
    required this.groupValue,
    required this.values,
    required this.label,
    required this.keyFor,
    required this.onChanged,
  });

  final T groupValue;
  final List<T> values;
  final String Function(T) label;
  final Key Function(T) keyFor;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(Gap.sm),
      child: IosSegmented<T>(
        groupValue: groupValue,
        children: {for (final v in values) v: Text(label(v), key: keyFor(v))},
        onChanged: onChanged,
      ),
    );
  }
}
