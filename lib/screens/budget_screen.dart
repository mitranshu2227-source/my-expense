import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/app_strings.dart';
import '../core/app_theme.dart';
import '../core/categories.dart';
import '../core/formatters.dart';
import '../providers/transaction_provider.dart';
import '../widgets/common.dart';

class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key});

  Future<void> _editBudget(
      BuildContext context, TransactionProvider tp, double? current) async {
    final ctrl =
        TextEditingController(text: current == null ? '' : Fmt.plainNumber(current));
    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('monthly_budget')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: ctrl,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              decoration: InputDecoration(
                labelText: ctx.tr('budget_amount'),
                prefixText: '₹ ',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 10),
            Text(ctx.tr('budget_hint'),
                style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(ctx).colorScheme.onSurfaceVariant)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.tr('cancel')),
          ),
          FilledButton(
            onPressed: () {
              final v = double.tryParse(ctrl.text.trim()) ?? 0;
              Navigator.pop(ctx, v);
            },
            child: Text(ctx.tr('save')),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (result != null) {
      await tp.setBudget(DateTime.now(), result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tp = context.watch<TransactionProvider>();
    final lang = context.lang;
    final cs = Theme.of(context).colorScheme;
    final now = DateTime.now();

    final monthTx = tp.inRange(
        DateTime(now.year, now.month, 1), DateTime(now.year, now.month + 1, 1));
    final spent = TransactionProvider.sum(monthTx, 'expense');
    final budget = tp.budgetFor(now);
    final byCat = TransactionProvider.byCategory(monthTx, 'expense');
    final entries = byCat.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final double ratio =
        (budget == null || budget <= 0) ? 0.0 : spent / budget;
    final barColor = ratio >= 1
        ? AppColors.expense
        : ratio >= 0.8
            ? Colors.orange
            : AppColors.income;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
        children: [
          PageTitle(context.tr('budget')),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${context.tr('monthly_budget')} • ${Fmt.monthYear(lang, now)}',
                        style: TextStyle(color: cs.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (budget == null) ...[
                  Text(context.tr('no_budget'),
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: () => _editBudget(context, tp, null),
                    icon: const Icon(Icons.add),
                    label: Text(context.tr('set_budget')),
                  ),
                ] else ...[
                  Text(Fmt.money(budget),
                      style: const TextStyle(
                          fontSize: 32, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 14),
                  LinearProgressIndicator(
                    value: ratio.clamp(0.0, 1.0).toDouble(),
                    minHeight: 12,
                    borderRadius: BorderRadius.circular(8),
                    color: barColor,
                    backgroundColor: barColor.withValues(alpha: 0.15),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${(ratio * 100).round()}% ${context.tr('budget_used')}',
                    style: TextStyle(
                        color: barColor, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _Figure(
                            label: context.tr('spent'),
                            value: Fmt.money(spent),
                            color: AppColors.expense),
                      ),
                      Expanded(
                        child: _Figure(
                          label: spent > budget
                              ? context.tr('over_budget')
                              : context.tr('remaining'),
                          value: Fmt.money((budget - spent).abs()),
                          color: spent > budget
                              ? AppColors.expense
                              : AppColors.income,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => _editBudget(context, tp, budget),
                    icon: const Icon(Icons.edit_outlined),
                    label: Text(context.tr('edit_budget')),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(context.tr('category_spending'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          if (entries.isEmpty)
            EmptyState(text: context.tr('no_data'))
          else
            for (final e in entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(Categories.byId(e.key).icon,
                              color: Categories.byId(e.key).color, size: 22),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(Categories.byId(e.key).name(lang),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                          ),
                          Text(Fmt.money(e.value),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: spent <= 0
                            ? 0.0
                            : (e.value / spent).clamp(0.0, 1.0).toDouble(),
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(6),
                        color: Categories.byId(e.key).color,
                        backgroundColor: Categories.byId(e.key)
                            .color
                            .withValues(alpha: 0.15),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _Figure(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 13)),
        const SizedBox(height: 2),
        Text(value,
            style: TextStyle(
                color: color, fontSize: 18, fontWeight: FontWeight.w800)),
      ],
    );
  }
}
