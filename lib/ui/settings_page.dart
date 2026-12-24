import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../data/backup_file.dart';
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
          const Heading('Daily reminder'),
          _Line(
            title: 'Remind me if I forget',
            control: Switch(
              value: app.reminderOn && app.reminderAllowed,
              onChanged: (on) => _setReminder(context, on),
            ),
          ),
          if (app.reminderOn && app.reminderAllowed)
            _Line(
              title: 'Time',
              value: _time(app).format(context),
              onTap: () => _pickTime(context),
            ),
          const Heading('Backup'),
          _Line(
            title: 'Save a backup',
            value: app.lastBackup == null
                ? 'Never saved'
                : 'Last: ${DateFormat('d MMM').format(app.lastBackup!)}',
            onTap: () => backupNow(context),
          ),
          _Line(
            title: 'Restore a backup',
            value: 'Choose file',
            onTap: () => _restore(context),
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

  static TimeOfDay _time(AppState app) => TimeOfDay(
        hour: app.reminderMinutes ~/ 60,
        minute: app.reminderMinutes % 60,
      );

  Future<void> _setReminder(BuildContext context, bool on) async {
    final allowed = await context.read<AppState>().setReminder(on);
    if (!allowed && context.mounted) {
      _say(context, 'Your phone is blocking it. Allow notifications for '
          'Khoroch Koto in the phone settings.');
    }
  }

  Future<void> _pickTime(BuildContext context) async {
    final app = context.read<AppState>();
    final picked =
        await showTimePicker(context: context, initialTime: _time(app));
    if (picked != null) {
      await app.setReminderMinutes(picked.hour * 60 + picked.minute);
    }
  }

  Future<void> _restore(BuildContext context) async {
    final app = context.read<AppState>();
    try {
      final text = await openTextFile();
      if (text == null || !context.mounted) return;
      final sure = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            'Restore this backup?',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          content: const Text('Everything in the app now will be replaced by '
              'what is in the file. This cannot be undone.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Restore'),
            ),
          ],
        ),
      );
      if (sure != true) return;
      await app.restoreBackup(text);
      if (context.mounted) _say(context, 'Backup restored.');
    } on FormatException {
      if (context.mounted) {
        _say(context, 'That is not a working Khoroch Koto backup. '
            'Nothing was changed.');
      }
    } on PlatformException {
      if (context.mounted) _say(context, 'That file could not be opened.');
    }
  }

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
  final Widget? control;

  const _Line({
    required this.title,
    this.value,
    this.leaf,
    this.onTap,
    this.control,
  });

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
            ?control,
            if (value == null && onTap != null)
              Text('Change', style: text.bodySmall),
          ],
        ),
      ),
    );
  }
}
