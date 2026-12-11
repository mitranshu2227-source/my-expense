import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_strings.dart';
import '../core/categories.dart';
import '../core/formatters.dart';
import '../models/transaction_model.dart';
import '../providers/transaction_provider.dart';
import '../widgets/common.dart';
import '../widgets/transaction_tile.dart';
import 'add_transaction_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _query = '';
  String _filter = 'all'; // all, income, expense

  bool _matches(TransactionModel t) {
    if (_filter != 'all' && t.type != _filter) return false;
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    final cat = Categories.byId(t.categoryId);
    return t.note.toLowerCase().contains(q) ||
        cat.en.toLowerCase().contains(q) ||
        cat.gu.contains(q) ||
        Fmt.plainNumber(t.amount).contains(q);
  }

  String _dayLabel(BuildContext context, DateTime day) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return context.tr('today');
    if (diff == 1) return context.tr('yesterday');
    return Fmt.longDate(context.lang, day);
  }

  Future<bool> _confirmDelete(BuildContext context) {
    return confirmDialog(
      context,
      title: context.tr('delete_confirm_title'),
      body: context.tr('delete_confirm_body'),
      confirmLabel: context.tr('delete'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tp = context.watch<TransactionProvider>();
    final list = tp.all.where(_matches).toList();

    // Build a flat list: day headers followed by that day's transactions.
    final items = <Object>[];
    DateTime? lastDay;
    for (final t in list) {
      final day = DateTime(t.date.year, t.date.month, t.date.day);
      if (lastDay == null || day != lastDay) {
        items.add(day);
        lastDay = day;
      }
      items.add(t);
    }

    final cs = Theme.of(context).colorScheme;

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            child: PageTitle(context.tr('history')),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: context.tr('search'),
                prefixIcon: const Icon(Icons.search),
                filled: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Wrap(
              spacing: 8,
              children: [
                for (final f in const ['all', 'income', 'expense'])
                  ChoiceChip(
                    label: Text(context.tr(f)),
                    selected: _filter == f,
                    onSelected: (_) => setState(() => _filter = f),
                  ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? EmptyState(text: context.tr('no_transactions'))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                    itemCount: items.length,
                    itemBuilder: (ctx, i) {
                      final item = items[i];
                      if (item is DateTime) {
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
                          child: Text(
                            _dayLabel(ctx, item),
                            style: TextStyle(
                                color: cs.onSurfaceVariant,
                                fontWeight: FontWeight.w700),
                          ),
                        );
                      }
                      final t = item as TransactionModel;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Dismissible(
                          key: ValueKey('tx_${t.id}'),
                          direction: DismissDirection.endToStart,
                          confirmDismiss: (_) => _confirmDelete(ctx),
                          onDismissed: (_) {
                            final messenger = ScaffoldMessenger.of(ctx);
                            final text = ctx.tr('deleted');
                            tp.remove(t.id!);
                            messenger.showSnackBar(SnackBar(
                              content: Text(text),
                              behavior: SnackBarBehavior.floating,
                            ));
                          },
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            decoration: BoxDecoration(
                              color: cs.error,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Icon(Icons.delete, color: cs.onError),
                          ),
                          child: TransactionTile(
                            tx: t,
                            onTap: () =>
                                AddTransactionScreen.open(ctx, existing: t),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
