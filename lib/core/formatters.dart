import 'package:intl/intl.dart';

/// Number and date formatting. Rupee amounts use Indian digit grouping.
class Fmt {
  Fmt._();

  static final NumberFormat _m0 =
      NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
  static final NumberFormat _m2 =
      NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);

  static String money(double v) {
    final bool whole = (v * 100).round() % 100 == 0;
    return whole ? _m0.format(v) : _m2.format(v);
  }

  static String plainNumber(double v) {
    final bool whole = (v * 100).round() % 100 == 0;
    return whole ? v.round().toString() : v.toStringAsFixed(2);
  }

  static String date(String lang, DateTime d) =>
      DateFormat('d MMM yyyy', lang).format(d);

  static String dayMonth(String lang, DateTime d) =>
      DateFormat('d MMM', lang).format(d);

  static String monthYear(String lang, DateTime d) =>
      DateFormat('MMMM yyyy', lang).format(d);

  static String longDate(String lang, DateTime d) =>
      DateFormat('d MMMM yyyy', lang).format(d);

  static String weekday(String lang, DateTime d) =>
      DateFormat('E', lang).format(d);

  static String monthShort(String lang, DateTime d) =>
      DateFormat('MMM', lang).format(d);
}
