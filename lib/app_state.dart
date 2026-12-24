import 'package:flutter/foundation.dart';

import 'data/app_database.dart';
import 'data/backup_file.dart';
import 'data/models.dart';
import 'parser/quick_add_parser.dart';
import 'parser/word_list.dart';
import 'reminder.dart';

/// Days since the last backup, but only when it is time for a new one (more
/// than 7 days). With no backup yet, it counts from the first entry.
int? daysWithoutBackup({
  required DateTime now,
  required DateTime? lastBackup,
  required DateTime? firstEntry,
}) {
  final from = lastBackup ?? firstEntry;
  if (from == null || firstEntry == null) return null;
  final days = DateTime.utc(now.year, now.month, now.day)
      .difference(DateTime.utc(from.year, from.month, from.day))
      .inDays;
  return days > 7 ? days : null;
}

/// Holds what the pages show. After every change it reads the database again
/// and tells the pages to redraw.
class AppState extends ChangeNotifier {
  final AppDatabase db;
  final Reminder reminder;

  AppState(this.db, this.reminder);

  double balance = 0;
  double? budget;
  bool hasStartingMoney = false;
  Totals month = const Totals(income: 0, spent: 0, spentByCategory: {});
  List<MoneyEntry> today = [];
  List<MoneyCategory> expenseCategories = [];
  List<MoneyCategory> incomeCategories = [];
  QuickAddParser parser = QuickAddParser();

  bool reminderOn = true;
  bool reminderAllowed = false;

  /// Minutes after midnight. 1320 is 10 PM.
  int reminderMinutes = 1320;
  bool noSpendingToday = false;
  DateTime? lastBackup;

  /// Null means no backup note is needed.
  int? backupDays;

  /// Goes up when the reminder is tapped, so the text box opens.
  final writeRequest = ValueNotifier(0);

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
    reminderOn = await db.setting('reminder_on') != 'no';
    reminderAllowed = await reminder.isAllowed();
    final minutes = int.tryParse(await db.setting('reminder_minutes') ?? '');
    reminderMinutes = (minutes ?? 1320).clamp(0, 1439);
    noSpendingToday =
        await db.setting('no_spending_day') == AppDatabase.dateText(now);
    lastBackup = DateTime.tryParse(await db.setting('last_backup') ?? '');
    backupDays = daysWithoutBackup(
      now: now,
      lastBackup: lastBackup,
      firstEntry: await db.firstDay(),
    );
    notifyListeners();
    reminder.plan(
      on: reminderOn,
      minutes: reminderMinutes,
      doneToday: today.isNotEmpty || noSpendingToday,
    );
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

  // ---------- Reminder ----------

  /// Runs when the user taps the reminder. [day] is the day it was about.
  Future<void> openedFromReminder(String day, bool noSpending) async {
    if (noSpending) {
      await db.saveSetting('no_spending_day', day);
      await refresh();
    } else {
      writeRequest.value++;
    }
  }

  Future<void> markNoSpending() =>
      openedFromReminder(AppDatabase.dateText(DateTime.now()), true);

  /// Android shows its permission question only once by itself.
  Future<void> askReminderOnce() async {
    if (await db.setting('reminder_asked') != null) return;
    await db.saveSetting('reminder_asked', 'yes');
    await reminder.askPermission();
    await refresh();
  }

  /// Returns false if the phone is blocking notifications.
  Future<bool> setReminder(bool on) async {
    final allowed = !on || await reminder.askPermission();
    await db.saveSetting('reminder_on', on ? 'yes' : 'no');
    await refresh();
    return allowed;
  }

  Future<void> setReminderMinutes(int minutes) async {
    await db.saveSetting('reminder_minutes', '$minutes');
    await refresh();
  }

  // ---------- Backup ----------

  /// Returns false if the user went back without saving.
  Future<bool> saveBackup() async {
    final day = AppDatabase.dateText(DateTime.now());
    final saved = await saveTextFile(
      'khoroch-koto-$day.json',
      await db.exportBackup(),
    );
    if (saved) {
      await db.saveSetting('last_backup', day);
      await refresh();
    }
    return saved;
  }

  Future<void> restoreBackup(String text) async {
    await db.importBackup(text);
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
