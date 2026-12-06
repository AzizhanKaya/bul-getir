import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';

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

/// Sohbette, mesajlar arasında bu kadar süre geçince yeni bir zaman ayracı
/// çizilir (iMessage gibi).
const Duration kChatTimeGap = Duration(minutes: 15);

/// [current] mesajının üstünde zaman ayracı gerekiyor mu: ilk mesaj, gün
/// değişimi ya da [kChatTimeGap] kadar ara.
bool startsTimeSection(DateTime? previous, DateTime current) =>
    previous == null || !isSameDay(previous, current) || current.difference(previous) >= kChatTimeGap;

/// Sohbetteki ortalanmış gün ve saat ayracı: "**Bugün** 17:56".
class DaySeparator extends StatelessWidget {
  const DaySeparator({super.key, required this.date, this.now});

  final DateTime date;

  /// Testler için sabit "şimdi".
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final day = chatDayLabel(date, now: now);
    final time = Fmt.time(date);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.page, Gap.md, Gap.page, Gap.sm),
      child: Semantics(
        header: true,
        label: '$day $time',
        excludeSemantics: true,
        child: Text.rich(
          TextSpan(children: [
            TextSpan(text: day, style: const TextStyle(fontWeight: FontWeight.w600)),
            TextSpan(text: ' $time'),
          ]),
          textAlign: TextAlign.center,
          style: AppText.footnote.copyWith(color: p.secondaryLabel),
        ),
      ),
    );
  }
}
