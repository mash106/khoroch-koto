import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../data/models.dart';
import 'format.dart';
import 'theme.dart';
import 'widgets.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final _search = TextEditingController();
  DateTime _month = AppState.firstDay(DateTime.now());

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<List<MoneyEntry>> _load(AppState app) async {
    final last = AppState.lastDay(_month);
    if (_search.text.trim().isEmpty) {
      return app.db.entriesBetween(_month, last);
    }
    final found = await app.db.search(_search.text);
    return [
      for (final e in found)
        if (!e.date.isBefore(_month) && !e.date.isAfter(last)) e,
    ];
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              decoration: fieldLook(context, hint: 'Search rickshaw or Food')
                  .copyWith(
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(_search.clear),
                      ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: FutureBuilder(
              future: _load(app),
              builder: (context, snapshot) {
                final entries = snapshot.data;
                if (entries == null) return const SizedBox();
                return _list(entries);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _list(List<MoneyEntry> entries) {
    final searching = _search.text.trim().isNotEmpty;
    if (entries.isEmpty) {
      return Align(
        alignment: Alignment.topLeft,
        child: EmptyNote(searching
            ? 'No match in ${monthName(_month)}. Try another month.'
            : 'Nothing written in ${monthName(_month)}.'),
      );
    }

    double spent(Iterable<MoneyEntry> list) =>
        list.where((e) => !e.isIncome).fold(0.0, (sum, e) => sum + e.amount);

    // Entries come newest first, so each day's group is already in order.
    final days = <DateTime, List<MoneyEntry>>{};
    for (final entry in entries) {
      days.putIfAbsent(entry.date, () => []).add(entry);
    }

    final rows = <Widget>[
      if (searching)
        EmptyNote('${entries.length} found, ${taka(spent(entries))} spent in '
            '${monthName(_month)}'),
      for (final day in days.entries) ...[
        Heading(dayName(day.key), trailing: taka(spent(day.value))),
        for (final entry in day.value) EntryRow(entry),
      ],
    ];
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: rows.length,
      itemBuilder: (_, i) => rows[i],
    );
  }
}
