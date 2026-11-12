import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

/// Gün başlığı metni: "Bugün", "Dün", "12 Aralık" veya "12 Aralık 2025".
String chatDayLabel(DateTime d, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final days = DateTime.utc(n.year, n.month, n.day).difference(DateTime.utc(d.year, d.month, d.day)).inDays;
  if (days == 0) return 'Bugün';
  if (days == 1) return 'Dün';
  return DateFormat(d.year == n.year ? 'd MMMM' : 'd MMMM y', 'tr_TR').format(d);
}

/// İki tarih aynı takvim gününde mi.
bool isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// Türkçe kurallarına uygun büyük harf ("Nisan" → "NİSAN").
String upperTr(String s) => s.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();

/// Sohbette günler arasındaki ortalanmış ayraç.
class DaySeparator extends StatelessWidget {
  const DaySeparator({super.key, required this.date, this.now});

  final DateTime date;

  /// Testler için sabit "şimdi".
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Gap.md),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: Gap.xs),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Text(
            chatDayLabel(date, now: now),
            style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
      ),
    );
  }
}
