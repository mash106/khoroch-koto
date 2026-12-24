import 'package:flutter/foundation.dart';

import 'data/app_database.dart';
import 'data/models.dart';
import 'parser/quick_add_parser.dart';
import 'parser/word_list.dart';

/// Holds what the pages show. After every change it reads the database again
/// and tells the pages to redraw.
class AppState extends ChangeNotifier {
  final AppDatabase db;

  AppState(this.db);

  double balance = 0;
  double? budget;
  bool hasStartingMoney = false;
  Totals month = const Totals(income: 0, spent: 0, spentByCategory: {});
  List<MoneyEntry> today = [];
  List<MoneyCategory> expenseCategories = [];
  List<MoneyCategory> incomeCategories = [];
  QuickAddParser parser = QuickAddParser();

  Future<void> refresh() async {
    final now = DateTime.now();
    balance = await db.balance();
    budget = double.tryParse(await db.setting('budget') ?? '');
    hasStartingMoney = await db.setting('starting_money') != null;
    month = await db.totalsBetween(firstDay(now), lastDay(now));
    today = await db.entriesBetween(now, now);
    expenseCategories = await db.categories(isIncome: false);
    incomeCategories = await db.categories(isIncome: true);
    parser = QuickAddParser(learned: await db.learnedWords());
    notifyListeners();
  }

  static DateTime firstDay(DateTime d) => DateTime(d.year, d.month);
  static DateTime lastDay(DateTime d) => DateTime(d.year, d.month + 1, 0);

  // ---------- Budget ----------

  double get budgetLeft => (budget ?? 0) - month.spent;

  /// What you can spend each day until the month ends, counting today.
  double get perDay {
    final now = DateTime.now();
    return budgetLeft / (lastDay(now).day - now.day + 1);
  }

  Future<void> setBudget(double? value) async {
    // An empty text means "no budget".
    await db.saveSetting('budget', value == null ? '' : '$value');
    await refresh();
  }

  /// The user tells us what they have now. We work out what they started with,
  /// so entries they already added are not counted twice.
  Future<void> setMoneyNow(double value) async {
    final oldStart = double.parse(await db.setting('starting_money') ?? '0');
    final change = await db.balance() - oldStart;
    await db.saveSetting('starting_money', '${value - change}');
    await refresh();
  }

  // ---------- Entries ----------

  /// The saved category for a typed entry, or null if the app must ask.
  MoneyCategory? match(ParsedEntry entry) {
    final EntryCategory? wanted = entry.category;
    if (wanted == null) return null;
    final list = entry.isIncome ? incomeCategories : expenseCategories;
    for (final c in list) {
      if (c.name == wanted.name) return c;
    }
    for (final c in list) {
      if (c.starterName == wanted.name) return c;
    }
    return list.where((c) => c.starterName == 'Other').firstOrNull;
  }

  Future<void> saveAll(
    List<ParsedEntry> entries,
    Map<String, MoneyCategory> chosen,
  ) async {
    for (final entry in entries) {
      await db.saveParsed(entry, chosen: chosen[entry.name]);
    }
    await refresh();
  }

  Future<void> updateEntry(MoneyEntry entry, {required bool learn}) async {
    await db.updateEntry(entry);
    if (learn) await db.learnWord(entry.name, entry.category);
    await refresh();
  }

  Future<void> deleteEntry(MoneyEntry entry) async {
    await db.deleteEntry(entry.id);
    await refresh();
  }

  /// Puts a deleted entry back.
  Future<void> restoreEntry(MoneyEntry entry) async {
    await db.saveParsed(ParsedEntry(
      name: entry.name,
      amount: entry.amount,
      isIncome: entry.isIncome,
      category: EntryCategory(entry.category.name, isIncome: entry.isIncome),
      date: entry.date,
    ));
    await refresh();
  }

  // ---------- Categories ----------

  /// Returns false if that name is already used.
  Future<bool> addCategory(String name, {required bool isIncome}) async {
    if (_taken(name, isIncome)) return false;
    await db.addCategory(name, isIncome: isIncome);
    await refresh();
    return true;
  }

  Future<bool> renameCategory(MoneyCategory category, String name) async {
    if (_taken(name, category.isIncome, except: category.id)) return false;
    await db.renameCategory(category, name);
    await refresh();
    return true;
  }

  Future<void> deleteCategory(MoneyCategory category) async {
    await db.deleteCategory(category);
    await refresh();
  }

  bool _taken(String name, bool isIncome, {int? except}) {
    final list = isIncome ? incomeCategories : expenseCategories;
    return list.any((c) =>
        c.id != except && c.name.toLowerCase() == name.trim().toLowerCase());
  }
}
