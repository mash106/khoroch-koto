import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../data/models.dart';
import 'format.dart';
import 'theme.dart';
import 'widgets.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final budget = app.budget;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
            child: Text(
              'Settings',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          _Line(
            title: 'Monthly budget',
            value: budget == null ? 'Not set' : taka(budget),
            onTap: () => askBudget(context),
          ),
          _Line(
            title: 'Money you have now',
            value: taka(app.balance),
            onTap: () => askMoneyNow(context),
          ),
          _group(context, 'Spending categories', app.expenseCategories, false),
          _group(context, 'Income categories', app.incomeCategories, true),
        ],
      ),
    );
  }

  Widget _group(BuildContext context, String title, List<MoneyCategory> list,
      bool isIncome) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Heading(title),
        for (final category in list)
          _Line(
            leaf: category.id,
            title: category.name,
            // Other always stays, so entries have somewhere to go.
            onTap: category.starterName == 'Other'
                ? null
                : () => _change(context, category),
          ),
        Padding(
          padding: const EdgeInsets.only(left: 12),
          child: TextButton(
            onPressed: () => _add(context, isIncome),
            child: const Text('Add a category'),
          ),
        ),
      ],
    );
  }

  static void _say(BuildContext context, String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _add(BuildContext context, bool isIncome) async {
    final app = context.read<AppState>();
    final name =
        await askText(context, title: 'New category', action: 'Add');
    if (name == null) return;
    final added = await app.addCategory(name, isIncome: isIncome);
    if (!added && context.mounted) _say(context, 'You already have $name.');
  }

  Future<void> _change(BuildContext context, MoneyCategory category) async {
    final app = context.read<AppState>();
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 24, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: Text(
                  category.name,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, 'rename'),
                child: const Text('Rename'),
              ),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: context.c.lily),
                onPressed: () => Navigator.pop(context, 'delete'),
                child: const Text('Delete and move its entries to Other'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!context.mounted) return;

    if (action == 'delete') {
      await app.deleteCategory(category);
    } else if (action == 'rename') {
      final name = await askText(
        context,
        title: 'Rename ${category.name}',
        action: 'Rename',
        start: category.name,
      );
      if (name == null) return;
      final renamed = await app.renameCategory(category, name);
      if (!renamed && context.mounted) {
        _say(context, 'You already have $name.');
      }
    }
  }
}

class _Line extends StatelessWidget {
  final String title;
  final String? value;
  final int? leaf;
  final VoidCallback? onTap;

  const _Line({required this.title, this.value, this.leaf, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 24),
        constraints: const BoxConstraints(minHeight: 52),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.line)),
        ),
        child: Row(
          children: [
            if (leaf != null) ...[LeafMark(leaf), const SizedBox(width: 14)],
            Expanded(child: Text(title, style: text.bodyLarge)),
            if (value != null) Text(value!, style: text.titleMedium),
            if (value == null && onTap != null)
              Text('Change', style: text.bodySmall),
          ],
        ),
      ),
    );
  }
}
