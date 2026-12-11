class TransactionModel {
  final int? id;
  final String type; // 'income' or 'expense'
  final double amount;
  final String categoryId;
  final String note;
  final DateTime date;

  const TransactionModel({
    this.id,
    required this.type,
    required this.amount,
    required this.categoryId,
    this.note = '',
    required this.date,
  });

  bool get isIncome => type == 'income';

  Map<String, Object?> toMap() => {
        'id': id,
        'type': type,
        'amount': amount,
        'category_id': categoryId,
        'note': note,
        'date': date.millisecondsSinceEpoch,
      };

  factory TransactionModel.fromMap(Map<String, Object?> m) => TransactionModel(
        id: m['id'] as int?,
        type: m['type'] as String,
        amount: (m['amount'] as num).toDouble(),
        categoryId: m['category_id'] as String,
        note: (m['note'] as String?) ?? '',
        date: DateTime.fromMillisecondsSinceEpoch(m['date'] as int),
      );
}
