import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_strings.dart';
import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../providers/transaction_provider.dart';
import '../widgets/common.dart';
import '../widgets/transaction_tile.dart';
import 'add_transaction_screen.dart';

class DashboardScreen extends StatelessWidget {
  final VoidCallback onSeeAll;
  const DashboardScreen({super.key, required this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    final tp = context.watch<TransactionProvider>();
    final lang = context.lang;
    final cs = Theme.of(context).colorScheme;
    final now = DateTime.now();

    final monthTx =
        tp.inRange(DateTime(now.year, now.month, 1), DateTime(now.year, now.month + 1, 1));
    final mIncome = TransactionProvider.sum(monthTx, 'income');
    final mExpense = TransactionProvider.sum(monthTx, 'expense');
    final savings = mIncome - mExpense;
    final budget = tp.budgetFor(now);
    final recent = tp.all.take(5).toList();

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: cs.primaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(Icons.account_balance_wallet_rounded,
                      color: cs.onPrimaryContainer),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.tr('greeting'),
                          style: TextStyle(color: cs.onSurfaceVariant)),
                      Text(context.tr('app_name'),
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Balance hero card
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.heroStart, AppColors.heroEnd],
              ),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: AppColors.heroEnd.withValues(alpha: 0.25),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('total_balance'),
                    style: const TextStyle(color: Colors.white70, fontSize: 14)),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    Fmt.money(tp.balance),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 38,
                        fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 6),
                Text(context.tr('tagline'),
                    style: const TextStyle(color: Colors.white60, fontSize: 13)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: context.tr('total_income'),
                  amount: tp.totalIncome,
                  icon: Icons.south_west_rounded,
                  color: AppColors.income,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  label: context.tr('total_expense'),
                  amount: tp.totalExpense,
                  icon: Icons.north_east_rounded,
                  color: AppColors.expense,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Monthly savings
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.savings_outlined, color: cs.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(context.tr('monthly_savings'),
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                    ),
                    Text(Fmt.monthYear(lang, now),
                        style: TextStyle(color: cs.onSurfaceVariant)),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  Fmt.money(savings),
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: savings >= 0 ? AppColors.income : AppColors.expense,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${context.tr('income')}: ${Fmt.money(mIncome)}   •   ${context.tr('expense')}: ${Fmt.money(mExpense)}',
                  style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
                ),
                if (budget != null) ...[
                  const SizedBox(height: 14),
                  _BudgetBar(spent: mExpense, budget: budget),
                ],
              ],
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: Text(context.tr('recent'),
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              TextButton(onPressed: onSeeAll, child: Text(context.tr('see_all'))),
            ],
          ),
          const SizedBox(height: 4),
          if (recent.isEmpty)
            EmptyState(text: context.tr('no_transactions'))
          else
            for (final t in recent)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TransactionTile(
                  tx: t,
                  showDate: true,
                  onTap: () => AddTransactionScreen.open(context, existing: t),
                ),
              ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final double amount;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.amount,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: color.withValues(alpha: 0.14),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(label, style: TextStyle(color: muted, fontSize: 13)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              Fmt.money(amount),
              style: TextStyle(
                  color: color, fontSize: 20, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

/// Progress bar showing how much of the monthly budget is used.
class _BudgetBar extends StatelessWidget {
  final double spent;
  final double budget;
  const _BudgetBar({required this.spent, required this.budget});

  @override
  Widget build(BuildContext context) {
    final ratio = budget <= 0 ? 0.0 : spent / budget;
    final color = ratio >= 1
        ? AppColors.expense
        : ratio >= 0.8
            ? Colors.orange
            : AppColors.income;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LinearProgressIndicator(
          value: ratio.clamp(0.0, 1.0).toDouble(),
          minHeight: 8,
          borderRadius: BorderRadius.circular(8),
          color: color,
          backgroundColor: color.withValues(alpha: 0.15),
        ),
        const SizedBox(height: 6),
        Text(
          '${context.tr('monthly_budget')}: ${Fmt.money(budget)}  •  ${(ratio * 100).round()}% ${context.tr('budget_used')}',
          style: TextStyle(color: muted, fontSize: 12),
        ),
      ],
    );
  }
}
