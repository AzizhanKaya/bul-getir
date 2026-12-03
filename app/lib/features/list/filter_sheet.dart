import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/local/item_dao.dart';
import 'filter_bar.dart';
import 'item_filter.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/glyph_icon.dart';

/// Filtre sayfasını açar. "Uygula" ile yeni filtre, kapatılırsa `null` döner.
Future<ItemFilter?> showItemFilterSheet(BuildContext context, {required ItemFilter filter}) {
  return showModalBottomSheet<ItemFilter>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => FilterSheet(initial: filter),
  );
}

/// Tarih aralığı, durum ve sıralama seçimi.
class FilterSheet extends StatefulWidget {
  const FilterSheet({super.key, required this.initial});

  final ItemFilter initial;

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  late ItemFilter _draft = widget.initial;

  void _update(ItemFilter next) => setState(() => _draft = next);

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final first = DateTime(today.year - 2, 1, 1);
    DateTime clamp(DateTime d) => d.isBefore(first) ? first : (d.isAfter(today) ? today : d);

    final from = _draft.customFrom;
    final to = _draft.customTo;
    final initial = from != null && to != null
        ? DateTimeRange(start: clamp(from), end: clamp(to))
        : DateTimeRange(start: today.subtract(const Duration(days: 6)), end: today);

    final picked = await showDateRangePicker(
      context: context,
      firstDate: first,
      lastDate: today,
      initialDateRange: initial,
      helpText: 'Tarih aralığı seç',
      saveText: 'Seç',
    );
    if (picked == null || !mounted) return;
    _update(_draft.withDatePreset(DatePreset.custom, from: picked.start, to: picked.end));
  }

  String _dateLabel(DatePreset p) {
    if (p != DatePreset.custom) return p.label;
    final from = _draft.customFrom;
    final to = _draft.customTo;
    if (_draft.effectiveDatePreset != DatePreset.custom || from == null || to == null) return p.label;
    final sameDay = from.year == to.year && from.month == to.month && from.day == to.day;
    return sameDay ? Fmt.dateShort(from) : '${Fmt.dateShort(from)} – ${Fmt.dateShort(to)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = _draft.effectiveDatePreset;

    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.lg, 0, Gap.sm, 0),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(header: true, child: Text('Filtrele', style: theme.textTheme.titleLarge)),
                ),
                TextButton(
                  onPressed: _draft.sheetFilterCount == 0 ? null : () => _update(_draft.clearSheet()),
                  style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                  child: const Text('Filtreleri temizle'),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: Gap.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Section(
                    title: 'Tarih',
                    children: [
                      for (final p in DatePreset.values)
                        FilterPill(
                          key: ValueKey('date-${p.name}'),
                          label: _dateLabel(p),
                          icon: p == DatePreset.custom ? const AppGlyph.icon(AppIcons.date) : null,
                          selected: date == p,
                          onTap: p == DatePreset.custom
                              ? _pickCustomRange
                              : () => _update(_draft.withDatePreset(p)),
                        ),
                    ],
                  ),
                  _Section(
                    title: 'Durum',
                    children: [
                      for (final s in StatusFilter.values)
                        FilterPill(
                          key: ValueKey('status-${s.name}'),
                          label: s.label,
                          selected: _draft.status == s,
                          onTap: () => _update(_draft.copyWith(status: s)),
                        ),
                    ],
                  ),
                  _Section(
                    title: 'Sıralama',
                    children: [
                      for (final s in ItemSort.values)
                        FilterPill(
                          key: ValueKey('sort-${s.name}'),
                          label: s.label,
                          selected: _draft.sort == s,
                          onTap: () => _update(_draft.copyWith(sort: s)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.xl, Gap.lg, Gap.lg),
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(_draft),
              child: const Text('Uygula'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Gap.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(header: true, child: Text(title, style: theme.textTheme.titleSmall)),
          const SizedBox(height: Gap.xs),
          Wrap(spacing: Gap.sm, runSpacing: 2, children: children),
        ],
      ),
    );
  }
}
