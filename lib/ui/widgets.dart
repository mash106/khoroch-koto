import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../data/models.dart';
import 'edit_sheet.dart';
import 'format.dart';
import 'theme.dart';

/// The small leaf that shows a category's colour.
class LeafMark extends StatelessWidget {
  final int? categoryId;

  const LeafMark(this.categoryId, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final id = categoryId;
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        color: id == null ? null : c.leaf(id),
        border: id == null ? Border.all(color: c.lily, width: 1.5) : null,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(10),
          bottomRight: Radius.circular(10),
        ),
      ),
    );
  }
}

/// One line in the ledger. Tap to edit, swipe to delete.
class EntryRow extends StatelessWidget {
  final MoneyEntry entry;

  const EntryRow(this.entry, {super.key});

  Future<void> _delete(BuildContext context) async {
    final app = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);
    await app.deleteEntry(entry);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('Deleted ${entry.name}, ${taka(entry.amount)}'),
        persist: false,
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => app.restoreEntry(entry),
        ),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final text = Theme.of(context).textTheme;
    return Dismissible(
      key: ValueKey(entry.id),
      direction: DismissDirection.endToStart,
      // The row goes away when the list reloads, so this always says false.
      confirmDismiss: (_) async {
        await _delete(context);
        return false;
      },
      background: Container(
        color: c.lily.withValues(alpha: 0.18),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: Text('Delete', style: text.labelLarge?.copyWith(color: c.lily)),
      ),
      child: InkWell(
        onTap: () => showEditSheet(context, entry),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.line)),
          ),
          child: Row(
            children: [
              LeafMark(entry.category.id),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(capital(entry.name), style: text.bodyLarge),
                    Text(entry.category.name, style: text.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                entry.isIncome ? '+${taka(entry.amount)}' : taka(entry.amount),
                style: text.titleMedium?.copyWith(
                  color: entry.isIncome ? c.deep : c.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A heading with an optional amount on the right.
class Heading extends StatelessWidget {
  final String title;
  final String? trailing;

  const Heading(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(child: Text(title, style: text.titleMedium)),
          if (trailing != null)
            Text(
              trailing!,
              style: text.bodyMedium?.copyWith(color: context.c.soft),
            ),
        ],
      ),
    );
  }
}

/// Quiet text for a page that has nothing to show yet.
class EmptyNote extends StatelessWidget {
  final String message;

  const EmptyNote(this.message, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 14),
        child: Text(
          message,
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: context.c.soft),
        ),
      );
}

/// "December" with arrows to move between months.
class MonthPicker extends StatelessWidget {
  final DateTime month;
  final ValueChanged<DateTime> onChanged;

  const MonthPicker({super.key, required this.month, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isLatest = !month.isBefore(DateTime(now.year, now.month));
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              monthName(month),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          IconButton(
            tooltip: 'Previous month',
            onPressed: () => onChanged(DateTime(month.year, month.month - 1)),
            icon: const Icon(Icons.chevron_left),
          ),
          IconButton(
            tooltip: 'Next month',
            onPressed: isLatest
                ? null
                : () => onChanged(DateTime(month.year, month.month + 1)),
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }
}

/// A tappable category name.
class CategoryChip extends StatelessWidget {
  final MoneyCategory category;
  final bool selected;
  final VoidCallback onTap;

  const CategoryChip({
    super.key,
    required this.category,
    required this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: leafShape,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? c.water.withValues(alpha: 0.35) : c.page,
            border: Border.all(color: selected ? c.deep : c.line),
            borderRadius: leafShape,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              LeafMark(category.id),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  category.name,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens the category list and gives back the one that was tapped.
Future<MoneyCategory?> pickCategory(
  BuildContext context, {
  required String title,
  required bool incomeOnly,
}) {
  final app = context.read<AppState>();
  return showModalBottomSheet<MoneyCategory>(
    context: context,
    isScrollControlled: true,
    builder: (context) {
      final text = Theme.of(context).textTheme;
      Widget group(String name, List<MoneyCategory> list) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 18),
              Text(name, style: text.bodySmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final category in list)
                    CategoryChip(
                      category: category,
                      onTap: () => Navigator.pop(context, category),
                    ),
                ],
              ),
            ],
          );
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: text.titleLarge),
              if (!incomeOnly) group('Spending', app.expenseCategories),
              group('Income', app.incomeCategories),
            ],
          ),
        ),
      );
    },
  );
}

/// Asks for one line of text. Gives back null if the user cancels.
Future<String?> askText(
  BuildContext context, {
  required String title,
  required String action,
  String start = '',
  String? help,
  bool isMoney = false,
  bool allowEmpty = false,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _AskDialog(title, action, start, help, isMoney, allowEmpty),
  );
}

class _AskDialog extends StatefulWidget {
  final String title, action, start;
  final String? help;
  final bool isMoney, allowEmpty;

  const _AskDialog(this.title, this.action, this.start, this.help,
      this.isMoney, this.allowEmpty);

  @override
  State<_AskDialog> createState() => _AskDialogState();
}

class _AskDialogState extends State<_AskDialog> {
  late final _text = TextEditingController(text: widget.start);
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _done() {
    final value = _text.text.trim();
    if (value.isEmpty && !widget.allowEmpty) {
      setState(() => _error = 'Write something first');
    } else if (value.isNotEmpty && widget.isMoney && readTaka(value) == null) {
      setState(() => _error = 'Use numbers only, like 10000');
    } else {
      Navigator.pop(context, value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.help != null) ...[
              Text(widget.help!),
              const SizedBox(height: 16),
            ],
            TextField(
              controller: _text,
              autofocus: true,
              keyboardType: widget.isMoney
                  ? const TextInputType.numberWithOptions(decimal: true)
                  : TextInputType.text,
              decoration: fieldLook(context).copyWith(
                errorText: _error,
                prefixText: widget.isMoney ? '৳ ' : null,
              ),
              onSubmitted: (_) => _done(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _done, child: Text(widget.action)),
      ],
    );
  }
}

/// The two money questions, used on the Today and Settings pages.
Future<void> askMoneyNow(BuildContext context) async {
  final app = context.read<AppState>();
  final value = await askText(
    context,
    title: 'Money you have now',
    help: 'Count cash, bKash and bank together. '
        'Khoroch Koto adds and subtracts from here.',
    action: 'Save',
    isMoney: true,
  );
  final amount = value == null ? null : readTaka(value);
  if (amount != null) await app.setMoneyNow(amount);
}

Future<void> askBudget(BuildContext context) async {
  final app = context.read<AppState>();
  final old = app.budget;
  final value = await askText(
    context,
    title: 'Monthly budget',
    help: 'The most you want to spend in a month. Leave it empty for no budget.',
    action: 'Save',
    start: old == null ? '' : taka(old).replaceAll(RegExp('[৳,]'), ''),
    isMoney: true,
    allowEmpty: true,
  );
  if (value == null) return;
  final amount = readTaka(value);
  await app.setBudget(amount == 0 ? null : amount);
}

/// Saves a backup, used on the Today and Settings pages.
Future<void> backupNow(BuildContext context) async {
  final app = context.read<AppState>();
  final messenger = ScaffoldMessenger.of(context);
  void say(String text) =>
      messenger.showSnackBar(SnackBar(content: Text(text)));
  try {
    if (await app.saveBackup()) say('Backup saved.');
  } on PlatformException {
    say('The backup was not saved. Try another folder.');
  }
}
