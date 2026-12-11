import 'package:flutter/foundation.dart';

import '../database/database_helper.dart';
import '../models/transaction_model.dart';

class TransactionProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;

  List<TransactionModel> _all = [];
  Map<String, double> _budgets = {};

  List<TransactionModel> get all => _all;

  Future<void> load() async {
    _all = await _db.getAllTransactions();
    _budgets = await _db.getAllBudgets();
    notifyListeners();
  }

  Future<void> add(TransactionModel t) async {
    await _db.insertTransaction(t);
    await load();
  }

  Future<void> update(TransactionModel t) async {
    await _db.updateTransaction(t);
    await load();
  }

  /// Removes from the screen immediately, then from the database.
  Future<void> remove(int id) async {
    _all = _all.where((t) => t.id != id).toList();
    notifyListeners();
    await _db.deleteTransaction(id);
  }

  // ---------- Budget ----------

  static String monthKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}';

  /// The budget for [month]. If none was set for that month, the most recent
  /// earlier budget is used. Returns null when there is no budget.
  double? budgetFor(DateTime month) {
    final key = monthKey(month);
    String? best;
    for (final k in _budgets.keys) {
      if (k.compareTo(key) <= 0 && (best == null || k.compareTo(best) > 0)) {
        best = k;
      }
    }
    if (best == null) return null;
    final v = _budgets[best]!;
    return v > 0 ? v : null;
  }

  Future<void> setBudget(DateTime month, double amount) async {
    final key = monthKey(month);
    await _db.setBudget(key, amount);
    _budgets[key] = amount;
    notifyListeners();
  }

  // ---------- Queries ----------

  List<TransactionModel> inRange(DateTime start, DateTime endExclusive) {
    return _all
        .where((t) => !t.date.isBefore(start) && t.date.isBefore(endExclusive))
        .toList();
  }

  static double sum(Iterable<TransactionModel> list, String type) {
    double total = 0;
    for (final t in list) {
      if (t.type == type) total += t.amount;
    }
    return total;
  }

  static Map<String, double> byCategory(
      Iterable<TransactionModel> list, String type) {
    final m = <String, double>{};
    for (final t in list) {
      if (t.type == type) {
        m[t.categoryId] = (m[t.categoryId] ?? 0) + t.amount;
      }
    }
    return m;
  }

  double get totalIncome => sum(_all, 'income');
  double get totalExpense => sum(_all, 'expense');
  double get balance => totalIncome - totalExpense;
}
