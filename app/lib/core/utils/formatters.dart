import 'package:intl/intl.dart';

/// Türkçe tarih ve mesafe biçimlendirme.
class Fmt {
  Fmt._();

  static final DateFormat _day = DateFormat('d MMMM y', 'tr_TR');
  static final DateFormat _dayShort = DateFormat('d MMM', 'tr_TR');
  static final DateFormat _time = DateFormat('HH:mm', 'tr_TR');
  static final DateFormat _dayTime = DateFormat('d MMM, HH:mm', 'tr_TR');

  /// "14 Aralık 2026"
  static String date(DateTime d) => _day.format(d);

  /// "14 Ara"
  static String dateShort(DateTime d) => _dayShort.format(d);

  /// "09:41"
  static String time(DateTime d) => _time.format(d);

  /// "14 Ara, 09:41"
  static String dateTime(DateTime d) => _dayTime.format(d);

  /// "Bugün", "Dün", "3 gün önce", "14 Ara"
  static String relativeDay(DateTime d, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    final that = DateTime(d.year, d.month, d.day);
    final days = today.difference(that).inDays;
    if (days == 0) return 'Bugün';
    if (days == 1) return 'Dün';
    if (days > 1 && days < 7) return '$days gün önce';
    if (days < 0) return dateShort(d);
    return d.year == n.year ? dateShort(d) : _day.format(d);
  }

  /// Sohbet listesi için: bugünse saat, değilse göreli gün.
  static String chatTime(DateTime d, {DateTime? now}) {
    final n = now ?? DateTime.now();
    if (d.year == n.year && d.month == n.month && d.day == n.day) return time(d);
    return relativeDay(d, now: n);
  }

  /// "350 m", "1,2 km"
  static String distance(double meters) {
    if (meters < 1000) return '${meters.round()} m';
    return '${(meters / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
  }
}
