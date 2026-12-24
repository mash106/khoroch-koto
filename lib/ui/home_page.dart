import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import 'format.dart';
import 'pond.dart';
import 'quick_add.dart';
import 'theme.dart';
import 'widgets.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final spentToday = app.today
        .where((e) => !e.isIncome)
        .fold(0.0, (sum, e) => sum + e.amount);

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 16),
              children: [
                _Header(app),
                _MonthLine(app),
                if (!app.hasStartingMoney)
                  _Prompt(
                    'Balance starts from zero. Tell Khoroch Koto what you have now.',
                    'Set my money',
                    () => askMoneyNow(context),
                  ),
                if (app.backupDays != null)
                  _Prompt(
                    app.lastBackup == null
                        ? 'You have no backup yet. If you lose your phone, '
                            'your entries are gone.'
                        : 'Your last backup was ${app.backupDays} days ago.',
                    'Save a backup',
                    () => backupNow(context),
                  ),
                Heading('Today', trailing: '${taka(spentToday)} spent'),
                if (app.today.isEmpty && app.noSpendingToday)
                  const EmptyNote('You marked today as a no spending day. '
                      'There will be no reminder tonight.')
                else if (app.today.isEmpty)
                  _Prompt(
                    'Nothing yet. Type something like "cha 10, bus 30" below.',
                    'No spending today',
                    app.markNoSpending,
                  ),
                for (final entry in app.today) EntryRow(entry),
              ],
            ),
          ),
          const QuickAdd(),
        ],
      ),
    );
  }
}

/// The big number and the pond.
class _Header extends StatelessWidget {
  final AppState app;

  const _Header(this.app);

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final text = Theme.of(context).textTheme;
    final budget = app.budget;
    final left = app.budgetLeft;

    final String label, note;
    final double number;
    var level = 0.6;
    var warn = false;

    if (budget == null) {
      label = 'You have';
      number = app.balance;
      note = 'Set a monthly budget to see how much is safe to spend each day.';
    } else if (left < 0) {
      label = 'Over budget by';
      number = -left;
      note = 'Your budget this month was ${taka(budget)}.';
      level = 0;
      warn = true;
    } else {
      final used = app.month.spent / budget;
      final perDay = taka(app.perDay.floorToDouble());
      label = 'Left to spend';
      number = left;
      warn = used >= 0.8;
      note = warn
          ? '${(used * 100).floor()}% of your budget is used. '
              'Try to stay under $perDay a day.'
          : 'About $perDay a day until the month ends.';
      level = left / budget;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                DateFormat('EEEE, d MMMM').format(DateTime.now()),
                style: text.bodySmall,
              ),
              const SizedBox(height: 18),
              Text(label, style: text.bodyLarge),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  taka(number),
                  style: text.displayMedium
                      ?.copyWith(color: left < 0 && budget != null ? c.lily : c.ink),
                ),
              ),
              Text(
                note,
                style: text.bodyMedium?.copyWith(color: warn ? c.warn : c.soft),
              ),
              if (budget == null)
                TextButton(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: () => askBudget(context),
                  child: const Text('Set a budget'),
                ),
            ],
          ),
        ),
        Pond(level: level),
      ],
    );
  }
}

/// Balance, income and spending for this month.
class _MonthLine extends StatelessWidget {
  final AppState app;

  const _MonthLine(this.app);

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final text = Theme.of(context).textTheme;
    Widget part(String name, double amount) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: text.bodySmall),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(taka(amount), style: text.titleMedium),
              ),
            ],
          ),
        );
    return Container(
      color: c.sheet,
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 14),
      child: Row(
        children: [
          part('Balance', app.balance),
          const SizedBox(width: 16),
          part('Income', app.month.income),
          const SizedBox(width: 16),
          part('Spent', app.month.spent),
        ],
      ),
    );
  }
}

class _Prompt extends StatelessWidget {
  final String message, action;
  final VoidCallback onTap;

  const _Prompt(this.message, this.action, this.onTap);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message),
            TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: onTap,
              child: Text(action),
            ),
          ],
        ),
      );
}
