import 'formatters.dart';

enum PeriodType { daily, weekly, monthly, yearly }

/// A time range. [end] is exclusive.
class DateRange {
  final DateTime start;
  final DateTime end;
  const DateRange(this.start, this.end);
}

class PeriodUtil {
  PeriodUtil._();

  static DateRange rangeFor(PeriodType type, DateTime anchor) {
    switch (type) {
      case PeriodType.daily:
        final s = DateTime(anchor.year, anchor.month, anchor.day);
        return DateRange(s, DateTime(s.year, s.month, s.day + 1));
      case PeriodType.weekly:
        // Week starts on Monday.
        final s = DateTime(
            anchor.year, anchor.month, anchor.day - (anchor.weekday - 1));
        return DateRange(s, DateTime(s.year, s.month, s.day + 7));
      case PeriodType.monthly:
        final s = DateTime(anchor.year, anchor.month, 1);
        return DateRange(s, DateTime(s.year, s.month + 1, 1));
      case PeriodType.yearly:
        final s = DateTime(anchor.year, 1, 1);
        return DateRange(s, DateTime(s.year + 1, 1, 1));
    }
  }

  static DateTime shift(PeriodType type, DateTime anchor, int dir) {
    switch (type) {
      case PeriodType.daily:
        return DateTime(anchor.year, anchor.month, anchor.day + dir);
      case PeriodType.weekly:
        return DateTime(anchor.year, anchor.month, anchor.day + 7 * dir);
      case PeriodType.monthly:
        return DateTime(anchor.year, anchor.month + dir, 1);
      case PeriodType.yearly:
        return DateTime(anchor.year + dir, 1, 1);
    }
  }

  static String label(PeriodType type, DateTime anchor, String lang) {
    final r = rangeFor(type, anchor);
    switch (type) {
      case PeriodType.daily:
        return Fmt.longDate(lang, r.start);
      case PeriodType.weekly:
        final last = DateTime(r.start.year, r.start.month, r.start.day + 6);
        return '${Fmt.dayMonth(lang, r.start)} – ${Fmt.date(lang, last)}';
      case PeriodType.monthly:
        return Fmt.monthYear(lang, r.start);
      case PeriodType.yearly:
        return r.start.year.toString();
    }
  }
}
