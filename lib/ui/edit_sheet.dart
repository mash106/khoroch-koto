import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../parser/quick_add_parser.dart';
import 'format.dart';
import 'theme.dart';
import 'widgets.dart';

Future<void> showEditSheet(BuildContext context, MoneyEntry entry) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _EditSheet(entry),
    );

class _EditSheet extends StatefulWidget {
  final MoneyEntry entry;

  const _EditSheet(this.entry);

  @override
  State<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends State<_EditSheet> {
  late final _name = TextEditingController(text: widget.entry.name);
  late final _amount = TextEditingController(
    text: taka(widget.entry.amount).replaceAll(RegExp('[৳,]'), ''),
  );
  late MoneyCategory _category = widget.entry.category;
  late DateTime _date = widget.entry.date;
  String? _nameError, _amountError;

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = QuickAddParser.normalize(_name.text);
    final amount = readTaka(_amount.text);
    final badAmount = amount == null || amount == 0;
    setState(() {
      _nameError = name.isEmpty ? 'Give it a name' : null;
      _amountError = badAmount ? 'Enter an amount, like 60' : null;
    });
    if (name.isEmpty || badAmount) return;

    final app = context.read<AppState>();
    Navigator.pop(context);
    await app.updateEntry(
      MoneyEntry(
        id: widget.entry.id,
        name: name,
        amount: amount,
        date: _date,
        category: _category,
      ),
      // Correcting a category teaches the app that word.
      learn: _category.id != widget.entry.category.id,
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: _date.isAfter(now) ? _date : now,
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.read<AppState>();
    final text = Theme.of(context).textTheme;
    final categories =
        _category.isIncome ? app.incomeCategories : app.expenseCategories;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Edit entry', style: text.titleLarge),
            const SizedBox(height: 18),
            TextField(
              controller: _name,
              decoration: fieldLook(context, label: 'Name')
                  .copyWith(errorText: _nameError),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amount,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: fieldLook(context, label: 'Amount')
                  .copyWith(prefixText: '৳ ', errorText: _amountError),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(child: Text(dayName(_date), style: text.bodyLarge)),
                TextButton(
                  onPressed: _pickDate,
                  child: const Text('Change day'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final category in categories)
                  CategoryChip(
                    category: category,
                    selected: category.id == _category.id,
                    onTap: () => setState(() => _category = category),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(onPressed: _save, child: const Text('Save')),
            ),
          ],
        ),
      ),
    );
  }
}
