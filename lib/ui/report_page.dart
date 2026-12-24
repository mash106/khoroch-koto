import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../data/models.dart';
import 'format.dart';
import 'pond.dart';
import 'theme.dart';
import 'widgets.dart';

class ReportPage extends StatefulWidget {
  const ReportPage({super.key});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  DateTime _month = AppState.firstDay(DateTime.now());

  /// This month's totals, last month's totals, and this month's entries.
  Future<(Totals, Totals, List<MoneyEntry>)> _load(AppState app) async {
    final last = AppState.lastDay(_month);
    final before = DateTime(_month.year, _month.month - 1);
    return (
      await app.db.totalsBetween(_month, last),
      await app.db.totalsBetween(before, AppState.lastDay(before)),
      await app.db.entriesBetween(_month, last),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          MonthPicker(
            month: _month,
            onChanged: (m) => setState(() => _month = m),
          ),
          Expanded(
            child: FutureBuilder(
              future: _load(app),
              builder: (context, snapshot) {
                final data = snapshot.data;
                if (data == null) return const SizedBox();
                return _report(app, data.$1, data.$2, data.$3);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _report(
    AppState app,
    Totals now,
    Totals before,
    List<MoneyEntry> entries,
  ) {
    final c = context.c;
    final text = Theme.of(context).textTheme;
    if (entries.isEmpty) {
      return Align(
        alignment: Alignment.topLeft,
        child: EmptyNote('Nothing written in ${monthName(_month)}.'),
      );
    }

    final spending = entries.where((e) => !e.isIncome).toList();
    final biggest = [...spending]..sort((a, b) => b.amount.compareTo(a.amount));
    final days = List.filled(AppState.lastDay(_month).day, 0.0);
    for (final e in spending) {
      days[e.date.day - 1] += e.amount;
    }

    final lastMonth =
        monthName(DateTime(_month.year, _month.month - 1));
    final difference = now.spent - before.spent;
    final String compare;
    if (before.spent == 0) {
      compare = 'No spending in $lastMonth to compare with.';
    } else if (difference == 0) {
      compare = 'Same as $lastMonth.';
    } else {
      compare = '${taka(difference.abs())} '
          '${difference < 0 ? 'less' : 'more'} than all of $lastMonth.';
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 28),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Spent', style: text.bodyLarge),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(taka(now.spent), style: text.displayMedium),
              ),
              Text(compare, style: text.bodyMedium?.copyWith(color: c.soft)),
              const SizedBox(height: 6),
              Text(
                now.saved >= 0
                    ? '${taka(now.income)} came in, so you kept '
                        '${taka(now.saved)}.'
                    : '${taka(now.income)} came in, so you spent '
                        '${taka(now.saved.abs())} more than you earned.',
              ),
            ],
          ),
        ),
        if (spending.isNotEmpty) ...[
          Heading(
            'Day by day',
            trailing: 'Most in one day ${taka(days.reduce((a, b) => a > b ? a : b))}',
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 4),
            child: Semantics(
              label: 'Chart of spending for each day of the month',
              child: Reeds(days: days),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('1', style: text.bodySmall),
                Text('${days.length}', style: text.bodySmall),
              ],
            ),
          ),
          const Heading('Where it went'),
          for (final item in now.spentByCategory.entries)
            _CategoryBar(
              name: item.key,
              amount: item.value,
              part: item.value / now.spent,
              // Longest bar fills the row, the others are compared with it.
              width: item.value / now.spentByCategory.values.first,
              color: c.leaf(_idOf(spending, item.key)),
            ),
          const Heading('Biggest'),
          for (final entry in biggest.take(5)) EntryRow(entry),
        ],
      ],
    );
  }

  int _idOf(List<MoneyEntry> entries, String category) =>
      entries.firstWhere((e) => e.category.name == category).category.id;
}

class _CategoryBar extends StatelessWidget {
  final String name;
  final double amount, part, width;
  final Color color;

  const _CategoryBar({
    required this.name,
    required this.amount,
    required this.part,
    required this.width,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final percent = (part * 100).round();
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(name, style: text.bodyLarge)),
              Text(
                percent == 0 ? 'under 1%' : '$percent%',
                style: text.bodySmall,
              ),
              const SizedBox(width: 14),
              Text(taka(amount), style: text.titleMedium),
            ],
          ),
          const SizedBox(height: 5),
          FractionallySizedBox(
            widthFactor: width.clamp(0.02, 1.0),
            child: Container(
              height: 12,
              decoration: BoxDecoration(
                color: color,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
