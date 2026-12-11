import 'dart:convert';
import 'dart:typed_data';

import 'package:intl/intl.dart';

import '../core/app_strings.dart';
import '../core/categories.dart';
import '../models/transaction_model.dart';

class CsvService {
  CsvService._();

  static String _cell(String value) {
    var v = value;
    // Stop spreadsheet apps from treating text as a formula.
    if (v.isNotEmpty && '=+-@'.contains(v[0])) v = "'$v";
    if (v.contains(',') ||
        v.contains('"') ||
        v.contains('\n') ||
        v.contains('\r')) {
      v = '"${v.replaceAll('"', '""')}"';
    }
    return v;
  }

  /// CSV bytes with a UTF-8 BOM so Excel shows Gujarati text correctly.
  static Uint8List build(List<TransactionModel> list, String lang) {
    String t(String k) => AppStrings.get(lang, k);
    final df = DateFormat('yyyy-MM-dd');
    final buf = StringBuffer();
    buf.writeln([t('date'), t('type'), t('category'), t('amount'), t('csv_note')]
        .map(_cell)
        .join(','));
    for (final tx in list) {
      final cat = Categories.byId(tx.categoryId);
      buf.writeln([
        df.format(tx.date),
        tx.isIncome ? t('income') : t('expense'),
        cat.name(lang),
        tx.amount.toStringAsFixed(2),
        tx.note,
      ].map(_cell).join(','));
    }
    return Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(buf.toString())]);
  }
}
