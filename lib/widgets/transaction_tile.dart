import 'package:flutter/material.dart';

import '../core/app_strings.dart';
import '../core/app_theme.dart';
import '../core/categories.dart';
import '../core/formatters.dart';
import '../models/transaction_model.dart';
import 'common.dart';

class TransactionTile extends StatelessWidget {
  final TransactionModel tx;
  final VoidCallback? onTap;
  final bool showDate;

  const TransactionTile({
    super.key,
    required this.tx,
    this.onTap,
    this.showDate = false,
  });

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final cat = Categories.byId(tx.categoryId);
    final color = tx.isIncome ? AppColors.income : AppColors.expense;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    final parts = <String>[];
    if (showDate) parts.add(Fmt.date(lang, tx.date));
    if (tx.note.isNotEmpty) parts.add(tx.note);
    final sub = parts.join(' • ');

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: onTap,
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: cat.color.withValues(alpha: 0.15),
            child: Icon(cat.icon, color: cat.color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cat.name(lang),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600),
                ),
                if (sub.isNotEmpty)
                  Text(
                    sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: muted),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${tx.isIncome ? '+' : '-'}${Fmt.money(tx.amount)}',
            style: TextStyle(
                color: color, fontWeight: FontWeight.w700, fontSize: 16),
          ),
        ],
      ),
    );
  }
}
