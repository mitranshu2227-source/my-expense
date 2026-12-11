import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_strings.dart';
import '../core/app_theme.dart';
import '../core/categories.dart';
import '../core/formatters.dart';
import '../core/period.dart';
import '../models/transaction_model.dart';
import '../providers/transaction_provider.dart';
import '../widgets/common.dart';
import '../widgets/transaction_tile.dart';
import 'add_transaction_screen.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  PeriodType _type = PeriodType.monthly;
  DateTime _anchor = DateTime.now();
  String _pieType = 'expense';

  static const Map<PeriodType, String> _labels = {
    PeriodType.daily: 'daily',
    PeriodType.weekly: 'weekly',
    PeriodType.monthly: 'monthly',
    PeriodType.yearly: 'yearly',
  };

  @override
  Widget build(BuildContext context) {
    final tp = context.watch<TransactionProvider>();
    final lang = context.lang;
    final cs = Theme.of(context).colorScheme;

    final range = PeriodUtil.rangeFor(_type, _anchor);
    final list = tp.inRange(range.start, range.end);
    final income = TransactionProvider.sum(list, 'income');
    final expense = TransactionProvider.sum(list, 'expense');

    final nextStart =
        PeriodUtil.rangeFor(_type, PeriodUtil.shift(_type, _anchor, 1)).start;
    final canNext = !nextStart.isAfter(DateTime.now());

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
        children: [
          PageTitle(context.tr('reports')),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final entry in _labels.entries)
                ChoiceChip(
                  label: Text(context.tr(entry.value)),
                  selected: _type == entry.key,
                  onSelected: (_) => setState(() => _type = entry.key),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: () => setState(
                    () => _anchor = PeriodUtil.shift(_type, _anchor, -1)),
              ),
              Expanded(
                child: Text(
                  PeriodUtil.label(_type, _anchor, lang),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: canNext
                    ? () => setState(
                        () => _anchor = PeriodUtil.shift(_type, _anchor, 1))
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _MiniStat(
                    label: context.tr('income'),
                    amount: income,
                    color: AppColors.income),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniStat(
                    label: context.tr('expense'),
                    amount: expense,
                    color: AppColors.expense),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniStat(
                    label: context.tr('balance'),
                    amount: income - expense,
                    color: cs.primary),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_type != PeriodType.daily) ...[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tr('income_vs_expense'),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  if (list.isEmpty)
                    EmptyState(
                        text: context.tr('no_data'), icon: Icons.bar_chart)
                  else ...[
                    SizedBox(height: 210, child: _buildBarChart(list, range, lang)),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _LegendDot(
                            color: AppColors.income,
                            text: context.tr('income')),
                        const SizedBox(width: 16),
                        _LegendDot(
                            color: AppColors.expense,
                            text: context.tr('expense')),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          _buildBreakdown(context, list, lang),
          if (_type == PeriodType.daily || _type == PeriodType.weekly) ...[
            const SizedBox(height: 18),
            Text(context.tr('transactions'),
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            if (list.isEmpty)
              EmptyState(text: context.tr('no_data'))
            else
              for (final t in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TransactionTile(
                    tx: t,
                    showDate: _type == PeriodType.weekly,
                    onTap: () => AddTransactionScreen.open(context, existing: t),
                  ),
                ),
          ],
        ],
      ),
    );
  }

  Widget _buildBarChart(
      List<TransactionModel> list, DateRange range, String lang) {
    int n;
    switch (_type) {
      case PeriodType.weekly:
        n = 7;
        break;
      case PeriodType.monthly:
        n = DateTime(range.start.year, range.start.month + 1, 0).day;
        break;
      case PeriodType.yearly:
        n = 12;
        break;
      case PeriodType.daily:
        n = 1;
        break;
    }

    final inc = List<double>.filled(n, 0);
    final exp = List<double>.filled(n, 0);
    for (final t in list) {
      int i;
      switch (_type) {
        case PeriodType.weekly:
          i = DateTime(t.date.year, t.date.month, t.date.day)
              .difference(range.start)
              .inDays;
          break;
        case PeriodType.monthly:
          i = t.date.day - 1;
          break;
        case PeriodType.yearly:
          i = t.date.month - 1;
          break;
        case PeriodType.daily:
          i = 0;
          break;
      }
      if (i < 0 || i >= n) continue;
      if (t.isIncome) {
        inc[i] += t.amount;
      } else {
        exp[i] += t.amount;
      }
    }

    final double rodWidth = _type == PeriodType.monthly
        ? 3.5
        : _type == PeriodType.weekly
            ? 10
            : 8;

    String labelFor(int i) {
      switch (_type) {
        case PeriodType.weekly:
          return Fmt.weekday(
              lang, DateTime(range.start.year, range.start.month, range.start.day + i));
        case PeriodType.monthly:
          final d = i + 1;
          return (d == 1 || d % 5 == 0) ? '$d' : '';
        case PeriodType.yearly:
          return Fmt.monthShort(lang, DateTime(range.start.year, i + 1, 1));
        case PeriodType.daily:
          return '';
      }
    }

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          show: true,
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (value, meta) {
                final i = value.toInt();
                if (i < 0 || i >= n) return const SizedBox.shrink();
                return SideTitleWidget(
                  meta: meta,
                  space: 6,
                  child: Text(labelFor(i), style: const TextStyle(fontSize: 10)),
                );
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              return BarTooltipItem(
                Fmt.money(rod.toY),
                const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12),
              );
            },
          ),
        ),
        barGroups: [
          for (var i = 0; i < n; i++)
            BarChartGroupData(
              x: i,
              barsSpace: 2,
              barRods: [
                BarChartRodData(
                  toY: inc[i],
                  color: AppColors.income,
                  width: rodWidth,
                  borderRadius: BorderRadius.circular(3),
                ),
                BarChartRodData(
                  toY: exp[i],
                  color: AppColors.expense,
                  width: rodWidth,
                  borderRadius: BorderRadius.circular(3),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildBreakdown(
      BuildContext context, List<TransactionModel> list, String lang) {
    final totals = TransactionProvider.byCategory(list, _pieType);
    final entries = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    double total = 0;
    for (final e in entries) {
      total += e.value;
    }
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr(_pieType == 'expense'
                      ? 'spending_by_category'
                      : 'income_by_category'),
                  style:
                      const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final t in const ['expense', 'income'])
                ChoiceChip(
                  label: Text(context.tr(t)),
                  selected: _pieType == t,
                  onSelected: (_) => setState(() => _pieType = t),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (entries.isEmpty)
            EmptyState(text: context.tr('no_data'), icon: Icons.pie_chart_outline)
          else ...[
            SizedBox(
              height: 190,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PieChart(
                    PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 58,
                      sections: [
                        for (final e in entries)
                          PieChartSectionData(
                            value: e.value,
                            color: Categories.byId(e.key).color,
                            radius: 38,
                            showTitle: false,
                          ),
                      ],
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(context.tr(_pieType),
                          style: TextStyle(color: muted, fontSize: 12)),
                      Text(Fmt.money(total),
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            for (final e in entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: Categories.byId(e.key).color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(Categories.byId(e.key).name(lang),
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                    Text('${(e.value / total * 100).round()}%',
                        style: TextStyle(color: muted, fontSize: 13)),
                    const SizedBox(width: 12),
                    Text(Fmt.money(e.value),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;
  const _MiniStat(
      {required this.label, required this.amount, required this.color});

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: muted, fontSize: 12)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              Fmt.money(amount),
              style: TextStyle(
                  color: color, fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String text;
  const _LegendDot({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
