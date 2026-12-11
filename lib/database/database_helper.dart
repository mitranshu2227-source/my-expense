import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/transaction_model.dart';

/// Offline SQLite storage. Everything stays on the phone.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const String _dbName = 'my_expense.db';
  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<String> getDbPath() async => p.join(await getDatabasesPath(), _dbName);

  Future<Database> _open() async {
    final path = await getDbPath();
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE transactions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            type TEXT NOT NULL,
            amount REAL NOT NULL,
            category_id TEXT NOT NULL,
            note TEXT NOT NULL DEFAULT '',
            date INTEGER NOT NULL
          )
        ''');
        await db.execute('CREATE INDEX idx_tx_date ON transactions(date)');
        await db.execute('''
          CREATE TABLE budgets (
            month TEXT PRIMARY KEY,
            amount REAL NOT NULL
          )
        ''');
      },
    );
  }

  // ---------- Transactions ----------

  Future<int> insertTransaction(TransactionModel t) async {
    final db = await database;
    final map = t.toMap()..remove('id');
    return db.insert('transactions', map);
  }

  Future<void> updateTransaction(TransactionModel t) async {
    final db = await database;
    final map = t.toMap()..remove('id');
    await db.update('transactions', map, where: 'id = ?', whereArgs: [t.id]);
  }

  Future<void> deleteTransaction(int id) async {
    final db = await database;
    await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<TransactionModel>> getAllTransactions() async {
    final db = await database;
    final rows = await db.query('transactions', orderBy: 'date DESC, id DESC');
    return rows.map(TransactionModel.fromMap).toList();
  }

  // ---------- Budgets ----------

  Future<Map<String, double>> getAllBudgets() async {
    final db = await database;
    final rows = await db.query('budgets');
    final result = <String, double>{};
    for (final r in rows) {
      result[r['month'] as String] = (r['amount'] as num).toDouble();
    }
    return result;
  }

  Future<void> setBudget(String month, double amount) async {
    final db = await database;
    await db.insert(
      'budgets',
      {'month': month, 'amount': amount},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------- Backup and restore ----------

  Future<Uint8List> readDatabaseBytes() async {
    final db = await database;
    try {
      await db.rawQuery('PRAGMA wal_checkpoint(TRUNCATE)');
    } catch (_) {}
    return File(await getDbPath()).readAsBytes();
  }

  static bool _looksLikeSqlite(Uint8List b) {
    const header = 'SQLite format 3';
    if (b.length < 100) return false;
    for (var i = 0; i < header.length; i++) {
      if (b[i] != header.codeUnitAt(i)) return false;
    }
    return true;
  }

  /// Replaces the live database with [bytes]. Throws [FormatException]
  /// if the file is not a valid My Expense backup.
  Future<void> restoreFromBytes(Uint8List bytes) async {
    if (!_looksLikeSqlite(bytes)) {
      throw const FormatException('not a sqlite file');
    }
    final dir = await getDatabasesPath();
    final tmpPath = p.join(dir, 'restore_check.db');
    final tmp = File(tmpPath);
    if (await tmp.exists()) await tmp.delete();
    await tmp.writeAsBytes(bytes, flush: true);

    var valid = false;
    try {
      final check = await openDatabase(tmpPath, readOnly: true);
      final rows = await check.rawQuery(
          "SELECT name FROM sqlite_master WHERE type='table' AND name IN ('transactions','budgets')");
      await check.close();
      valid = rows.length == 2;
    } catch (_) {
      valid = false;
    }
    if (!valid) {
      if (await tmp.exists()) await tmp.delete();
      throw const FormatException('not a My Expense backup');
    }

    final livePath = await getDbPath();
    await _db?.close();
    _db = null;
    for (final suffix in ['', '-wal', '-shm', '-journal']) {
      final f = File('$livePath$suffix');
      if (await f.exists()) await f.delete();
    }
    await tmp.rename(livePath);
  }
}
