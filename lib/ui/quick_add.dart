import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../parser/quick_add_parser.dart';
import 'format.dart';
import 'theme.dart';
import 'widgets.dart';

/// The text box at the bottom of Today, with a preview above it.
class QuickAdd extends StatefulWidget {
  const QuickAdd({super.key});

  @override
  State<QuickAdd> createState() => _QuickAddState();
}

class _QuickAddState extends State<QuickAdd> {
  final _text = TextEditingController();

  /// Categories the user picked for words in the preview.
  final Map<String, MoneyCategory> _chosen = {};
  bool _saving = false;
  final _focus = FocusNode();
  late final AppState _app = context.read<AppState>();

  @override
  void initState() {
    super.initState();
    _app.writeRequest.addListener(_startWriting);
  }

  void _startWriting() {
    // Wait until Today is showing, then open the keyboard.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _app.writeRequest.removeListener(_startWriting);
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _save(AppState app, List<ParsedEntry> entries) async {
    setState(() => _saving = true);
    await app.saveAll(entries, Map.of(_chosen));
    if (!mounted) return;
    setState(() {
      _text.clear();
      _chosen.clear();
      _saving = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final app = context.watch<AppState>();
    final entries = app.parser.parse(_text.text, now: DateTime.now());
    final ready = !_saving &&
        entries.isNotEmpty &&
        entries.every((e) => e.problem == null);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      decoration: BoxDecoration(
        color: c.page,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (entries.isNotEmpty)
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 190),
              child: ListView(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                children: [
                  for (final entry in entries) _preview(app, entry),
                ],
              ),
            ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _text,
                  focusNode: _focus,
                  minLines: 1,
                  maxLines: 3,
                  textInputAction: TextInputAction.done,
                  decoration: fieldLook(context, hint: 'rickshaw 60, lunch 150'),
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) {
                    if (ready) _save(app, entries);
                  },
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: ready ? () => _save(app, entries) : null,
                child: const Text('Add'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _preview(AppState app, ParsedEntry entry) {
    final c = context.c;
    final text = Theme.of(context).textTheme;

    if (entry.problem != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Text(
          entry.problem == EntryProblem.noAmount
              ? 'How much was ${entry.name}?'
              : 'What was ${taka(entry.amount)} for?',
          style: text.bodyMedium?.copyWith(color: c.lily),
        ),
      );
    }

    final category = _chosen[entry.name] ?? app.match(entry);
    final isIncome = category?.isIncome ?? entry.isIncome;
    final day = dayName(entry.date);

    return InkWell(
      onTap: () async {
        final picked = await pickCategory(
          context,
          title: 'Where does ${entry.name} go?',
          incomeOnly: entry.isIncome,
        );
        if (picked != null && mounted) {
          setState(() => _chosen[entry.name] = picked);
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        child: Row(
          children: [
            LeafMark(category?.id),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    day == 'Today'
                        ? capital(entry.name)
                        : '${capital(entry.name)}, ${day.toLowerCase()}',
                    style: text.bodyMedium,
                  ),
                  Text(
                    category?.name ?? 'New word. Tap to choose a category',
                    style: text.bodySmall
                        ?.copyWith(color: category == null ? c.lily : c.soft),
                  ),
                ],
              ),
            ),
            Text(
              isIncome ? '+${taka(entry.amount)}' : taka(entry.amount),
              style: text.titleMedium?.copyWith(color: isIncome ? c.deep : c.ink),
            ),
          ],
        ),
      ),
    );
  }
}
