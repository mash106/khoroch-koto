import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch_koto/data/app_database.dart';
import 'package:khoroch_koto/data/models.dart';
import 'package:khoroch_koto/parser/quick_add_parser.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late AppDatabase db;
  final today = DateTime(2026, 12, 25);
  final yesterday = DateTime(2026, 12, 24);

  setUpAll(sqfliteFfiInit);

  // Every test gets its own empty database in memory, not on the phone.
  setUp(() async {
    db = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
  });
  tearDown(() => db.close());

  /// Types text into the app, the way a user would.
  Future<void> add(String text) async {
    final parser = QuickAddParser(learned: await db.learnedWords());
    for (final entry in parser.parse(text, now: today)) {
      await db.saveParsed(entry);
    }
  }

  Future<MoneyCategory> category(String name, {bool isIncome = false}) async =>
      (await db.categories(isIncome: isIncome))
          .firstWhere((c) => c.name == name);

  test('starts with the default categories', () async {
    final names = (await db.categories(isIncome: false)).map((c) => c.name);
    expect(names, [
      'Food', 'Transport', 'Mobile/Internet', 'Bills', 'Shopping', 'Health',
      'Education', 'Other',
    ]);
    final income = (await db.categories(isIncome: true)).map((c) => c.name);
    expect(income, ['Salary', 'Freelance', 'Family', 'Gift', 'Other']);
  });

  test('saves typed entries in taka', () async {
    await add('rickshaw 60, tea 20.50');
    final entries = await db.entriesBetween(today, today);
    expect(entries.map((e) => e.name), ['tea', 'rickshaw']);
    expect(entries.map((e) => e.amount), [20.5, 60]);
    expect(entries.last.category.name, 'Transport');
    expect(entries.last.date, today);
  });

  test('keeps days separate', () async {
    await add('yesterday bazar 850');
    await add('tea 20');
    expect((await db.entriesBetween(today, today)).single.name, 'tea');
    expect((await db.entriesBetween(yesterday, yesterday)).single.name, 'bazar');
  });

  test('unknown words go to Other', () async {
    await add('netflix 400');
    final entry = (await db.entriesBetween(today, today)).single;
    expect(entry.category.name, 'Other');
  });

  test('remembers the category you choose', () async {
    final parsed = QuickAddParser().parse('netflix 400', now: today).single;
    await db.saveParsed(parsed, chosen: await category('Bills'));
    await add('netflix 450');
    final entries = await db.entriesBetween(today, today);
    expect(entries.map((e) => e.category.name), ['Bills', 'Bills']);
  });

  test('refuses an entry with no amount', () async {
    final parsed = QuickAddParser().parse('lunch', now: today).single;
    expect(() => db.saveParsed(parsed), throwsArgumentError);
  });

  test('edits and deletes an entry', () async {
    await add('lunch 150');
    final old = (await db.entriesBetween(today, today)).single;
    await db.updateEntry(MoneyEntry(
      id: old.id,
      name: 'lunch',
      amount: 180,
      date: yesterday,
      category: old.category,
    ));
    expect((await db.entriesBetween(yesterday, yesterday)).single.amount, 180);

    await db.deleteEntry(old.id);
    expect(await db.entriesBetween(yesterday, today), isEmpty);
  });

  test('adds up totals', () async {
    await add('salary 15000, lunch 150, tea 20, bus 30');
    final totals = await db.totalsBetween(today, today);
    expect(totals.income, 15000);
    expect(totals.spent, 200);
    expect(totals.saved, 14800);
    expect(totals.spentByCategory, {'Food': 170.0, 'Transport': 30.0});
    expect(totals.spentByCategory.keys.first, 'Food');
  });

  test('balance includes starting money', () async {
    expect(await db.balance(), 0);
    await db.saveSetting('starting_money', '1000');
    await add('ma 5000 income, lunch 150');
    expect(await db.balance(), 5850);
  });

  test('searches by name and category', () async {
    await add('rickshaw 60, bus 30, lunch 150');
    expect((await db.search('Rickshaw')).single.amount, 60);
    expect(await db.search('transport'), hasLength(2));
    expect(await db.search('pizza'), isEmpty);
  });

  test('a renamed category keeps working', () async {
    await db.renameCategory(await category('Transport'), 'Travel');
    await add('rickshaw 60');
    final entry = (await db.entriesBetween(today, today)).single;
    expect(entry.category.name, 'Travel');
  });

  test('deleting a category moves its entries to Other', () async {
    await add('rickshaw 60');
    await db.deleteCategory(await category('Transport'));
    final entry = (await db.entriesBetween(today, today)).single;
    expect(entry.category.name, 'Other');
    expect(entry.amount, 60);
  });

  test('Other cannot be deleted', () async {
    final other = await category('Other');
    await expectLater(db.deleteCategory(other), throwsArgumentError);
  });

  test('saves and replaces a setting', () async {
    expect(await db.setting('budget'), isNull);
    await db.saveSetting('budget', '10000');
    await db.saveSetting('budget', '12000');
    expect(await db.setting('budget'), '12000');
  });

  test('a backup brings everything back', () async {
    await db.saveSetting('starting_money', '1000');
    await db.renameCategory(await category('Transport'), 'Travel');
    await db.learnWord('netflix', await category('Bills'));
    await add('রিচার্জ ৫০, bus 30.50, salary 15000');
    final file = await db.exportBackup();

    // Change things after the backup, then restore.
    await add('lunch 999');
    await db.deleteCategory(await category('Bills'));
    await db.importBackup(file);

    final entries = await db.entriesBetween(today, today);
    expect(entries.map((e) => e.name), ['salary', 'bus', 'রিচার্জ']);
    expect(entries[1].category.name, 'Travel');
    expect(await db.balance(), 15919.5);
    expect((await db.learnedWords())['netflix']?.name, 'Bills');
  });

  test('a damaged backup changes nothing', () async {
    await add('lunch 150');
    final good = await db.exportBackup();
    for (final bad in [
      'hello',
      '[]',
      '{"app":"something else","version":1}',
      good.replaceAll('2026-12-25', 'someday'),
      good.replaceAll('"category_id":1', '"category_id":999'),
    ]) {
      await expectLater(db.importBackup(bad), throwsFormatException);
    }
    expect((await db.entriesBetween(today, today)).single.amount, 150);
  });
}
