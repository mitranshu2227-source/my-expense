import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/app_strings.dart';
import '../core/app_theme.dart';
import '../core/categories.dart';
import '../core/formatters.dart';
import '../models/transaction_model.dart';
import '../providers/transaction_provider.dart';
import '../widgets/common.dart';

class AddTransactionScreen extends StatefulWidget {
  final TransactionModel? existing;
  final String initialType;

  const AddTransactionScreen({
    super.key,
    this.existing,
    this.initialType = 'expense',
  });

  static Future<void> open(
    BuildContext context, {
    TransactionModel? existing,
    String type = 'expense',
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddTransactionScreen(existing: existing, initialType: type),
      ),
    );
  }

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  late String _type;
  String? _categoryId;
  late DateTime _date;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _type = e.type;
      _categoryId = e.categoryId;
      _date = e.date;
      _amountCtrl.text = Fmt.plainNumber(e.amount);
      _noteCtrl.text = e.note;
    } else {
      _type = widget.initialType;
      _date = DateTime.now();
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 1, 12, 31),
    );
    if (picked != null) {
      setState(() {
        _date = DateTime(
            picked.year, picked.month, picked.day, _date.hour, _date.minute);
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_categoryId == null) return;
    final amount = double.parse(_amountCtrl.text.replaceAll(',', '').trim());
    final tx = TransactionModel(
      id: widget.existing?.id,
      type: _type,
      amount: amount,
      categoryId: _categoryId!,
      note: _noteCtrl.text.trim(),
      date: _date,
    );
    final provider = context.read<TransactionProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final savedText = context.tr('saved');

    if (_isEdit) {
      await provider.update(tx);
    } else {
      await provider.add(tx);
    }
    navigator.pop();
    messenger.showSnackBar(
      SnackBar(content: Text(savedText), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _delete() async {
    final ok = await confirmDialog(
      context,
      title: context.tr('delete_confirm_title'),
      body: context.tr('delete_confirm_body'),
      confirmLabel: context.tr('delete'),
    );
    if (!ok || !mounted) return;
    final provider = context.read<TransactionProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final deletedText = context.tr('deleted');
    await provider.remove(widget.existing!.id!);
    navigator.pop();
    messenger.showSnackBar(
      SnackBar(content: Text(deletedText), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final cs = Theme.of(context).colorScheme;
    final accent = _type == 'income' ? AppColors.income : AppColors.expense;
    final cats = Categories.forType(_type);

    final title = _isEdit
        ? context.tr('edit_transaction')
        : context.tr(_type == 'income' ? 'add_income' : 'add_expense');

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (_isEdit)
            IconButton(
              tooltip: context.tr('delete'),
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: 'expense',
                    label: Text(context.tr('expense')),
                    icon: const Icon(Icons.arrow_upward),
                  ),
                  ButtonSegment(
                    value: 'income',
                    label: Text(context.tr('income')),
                    icon: const Icon(Icons.arrow_downward),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (s) {
                  setState(() {
                    _type = s.first;
                    final valid = Categories.forType(_type)
                        .any((c) => c.id == _categoryId);
                    if (!valid) _categoryId = null;
                  });
                },
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _amountCtrl,
                autofocus: !_isEdit,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                style: TextStyle(
                    fontSize: 32, fontWeight: FontWeight.w800, color: accent),
                decoration: InputDecoration(
                  labelText: context.tr('amount'),
                  prefixText: '₹ ',
                  filled: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
                validator: (v) {
                  final n = double.tryParse((v ?? '').replaceAll(',', '').trim());
                  if (n == null || n <= 0) return context.tr('enter_valid_amount');
                  return null;
                },
              ),
              const SizedBox(height: 20),
              Text(context.tr('category'),
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in cats)
                    ChoiceChip(
                      avatar: Icon(c.icon,
                          size: 18,
                          color: _categoryId == c.id ? cs.onPrimary : c.color),
                      label: Text(c.name(lang)),
                      selected: _categoryId == c.id,
                      selectedColor: cs.primary,
                      labelStyle: TextStyle(
                          color: _categoryId == c.id ? cs.onPrimary : null),
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _categoryId = c.id),
                    ),
                ],
              ),
              if (_categoryId == null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    context.tr('category'),
                    style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
                  ),
                ),
              const SizedBox(height: 20),
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: context.tr('date'),
                    filled: true,
                    prefixIcon: const Icon(Icons.calendar_today_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  child: Text(Fmt.longDate(lang, _date)),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _noteCtrl,
                maxLength: 100,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: context.tr('note'),
                  filled: true,
                  prefixIcon: const Icon(Icons.notes),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 54,
                child: FilledButton(
                  onPressed: _categoryId == null ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  child: Text(context.tr('save'),
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
