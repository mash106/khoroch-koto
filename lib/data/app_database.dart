import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../parser/quick_add_parser.dart';
import '../parser/word_list.dart';
import 'models.dart';

/// Every read and write to the phone's database goes through this class.
class AppDatabase {
  final Database _db;

  AppDatabase._(this._db);

  /// The app calls this with nothing. Tests pass their own [factory] and [path].
  static Future<AppDatabase> open({
    DatabaseFactory? factory,
    String? path,
  }) async {
    final dbPath = path ?? p.join(await getDatabasesPath(), 'khoroch_koto.db');
    final db = await (factory ?? databaseFactory).openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: _create,
      ),
    );
    return AppDatabase._(db);
  }

  Future<void> close() => _db.close();

  /// Runs only once, the first time the app opens.
  static Future<void> _create(Database db, int version) async {
    // starter_name keeps the original name, so "rickshaw" still finds
    // Transport after the user renames it.
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        is_income INTEGER NOT NULL,
        starter_name TEXT,
        UNIQUE (name, is_income)
      )
    ''');
    await db.execute('''
      CREATE TABLE entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        amount REAL NOT NULL CHECK (amount > 0),
        date TEXT NOT NULL,
        category_id INTEGER NOT NULL REFERENCES categories (id)
      )
    ''');
    await db.execute('CREATE INDEX entries_date ON entries (date)');
    await db.execute('''
      CREATE TABLE learned_words (
        word TEXT PRIMARY KEY,
        category_id INTEGER NOT NULL REFERENCES categories (id)
      )
    ''');
    await db.execute('''
      CREATE TABLE settings (
        name TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    final batch = db.batch();
    void add(String name, int isIncome) => batch.insert('categories', {
          'name': name,
          'is_income': isIncome,
          'starter_name': name,
        });
    for (final name in [...expenseWords.keys, _other]) {
      add(name, 0);
    }
    for (final name in [...incomeWords.keys, ...incomeHintWords.keys, _other]) {
      add(name, 1);
    }
    await batch.commit(noResult: true);
  }

  static const _other = 'Other';

  // ---------- Entries ----------

  /// Saves what the parser found. If the user picked a category themselves,
  /// pass [chosen] and the app remembers the word for next time.
  Future<int> saveParsed(ParsedEntry parsed, {MoneyCategory? chosen}) async {
    if (parsed.problem != null) {
      throw ArgumentError('This entry needs a name and an amount.');
    }
    final int categoryId;
    if (chosen != null) {
      categoryId = chosen.id;
      await learnWord(parsed.name, chosen);
    } else {
      categoryId = await _categoryIdFor(parsed.category, parsed.isIncome);
    }
    return _db.insert('entries', {
      'name': parsed.name,
      'amount': parsed.amount,
      'date': dateText(parsed.date),
      'category_id': categoryId,
    });
  }

  Future<void> updateEntry(MoneyEntry entry) => _db.update(
        'entries',
        {
          'name': entry.name,
          'amount': entry.amount,
          'date': dateText(entry.date),
          'category_id': entry.category.id,
        },
        where: 'id = ?',
        whereArgs: [entry.id],
      );

  Future<void> deleteEntry(int id) =>
      _db.delete('entries', where: 'id = ?', whereArgs: [id]);

  /// Entries from one day to another, both included, newest first.
  Future<List<MoneyEntry>> entriesBetween(DateTime from, DateTime to) =>
      _entries('e.date BETWEEN ? AND ?', [dateText(from), dateText(to)]);

  /// Finds entries by name or category, such as "rickshaw" or "food".
  Future<List<MoneyEntry>> search(String text) {
    final word = QuickAddParser.normalize(text);
    return _entries(
      'instr(e.name, ?) > 0 OR instr(lower(c.name), ?) > 0',
      [word, word],
    );
  }

  Future<List<MoneyEntry>> _entries(String where, List<Object?> args) async {
    final rows = await _db.rawQuery('''
      SELECT e.id, e.name, e.amount, e.date, e.category_id,
             c.name AS category_name, c.is_income
      FROM entries e JOIN categories c ON c.id = e.category_id
      WHERE $where
      ORDER BY e.date DESC, e.id DESC
    ''', args);
    return [
      for (final row in rows)
        MoneyEntry(
          id: row['id'] as int,
          name: row['name'] as String,
          amount: (row['amount'] as num).toDouble(),
          date: DateTime.parse(row['date'] as String),
          category: MoneyCategory(
            id: row['category_id'] as int,
            name: row['category_name'] as String,
            isIncome: row['is_income'] == 1,
          ),
        ),
    ];
  }

  /// The oldest day with an entry, or null if there are none.
  Future<DateTime?> firstDay() async {
    final rows = await _db.rawQuery('SELECT MIN(date) AS day FROM entries');
    final day = rows.first['day'] as String?;
    return day == null ? null : DateTime.parse(day);
  }

  // ---------- Totals ----------

  Future<Totals> totalsBetween(DateTime from, DateTime to) async {
    final rows = await _db.rawQuery('''
      SELECT c.name, c.is_income, ROUND(SUM(e.amount), 2) AS total
      FROM entries e JOIN categories c ON c.id = e.category_id
      WHERE e.date BETWEEN ? AND ?
      GROUP BY c.id
      ORDER BY total DESC
    ''', [dateText(from), dateText(to)]);

    var income = 0.0;
    var spent = 0.0;
    final byCategory = <String, double>{};
    for (final row in rows) {
      final total = (row['total'] as num).toDouble();
      if (row['is_income'] == 1) {
        income += total;
      } else {
        spent += total;
        byCategory[row['name'] as String] = total;
      }
    }
    return Totals(income: income, spent: spent, spentByCategory: byCategory);
  }

  /// Money you have now: starting money + all income - all spending.
  Future<double> balance() async {
    final rows = await _db.rawQuery('''
      SELECT COALESCE(ROUND(SUM(
        CASE WHEN c.is_income = 1 THEN e.amount ELSE -e.amount END
      ), 2), 0) AS total
      FROM entries e JOIN categories c ON c.id = e.category_id
    ''');
    final start = double.parse(await setting('starting_money') ?? '0');
    return start + (rows.first['total'] as num).toDouble();
  }

  // ---------- Categories ----------

  Future<List<MoneyCategory>> categories({required bool isIncome}) async {
    final rows = await _db.query(
      'categories',
      where: 'is_income = ?',
      whereArgs: [isIncome ? 1 : 0],
      orderBy: 'id',
    );
    return [
      for (final row in rows)
        MoneyCategory(
          id: row['id'] as int,
          name: row['name'] as String,
          isIncome: isIncome,
          starterName: row['starter_name'] as String?,
        ),
    ];
  }

  Future<int> addCategory(String name, {required bool isIncome}) =>
      _db.insert('categories', {
        'name': name.trim(),
        'is_income': isIncome ? 1 : 0,
      });

  Future<void> renameCategory(MoneyCategory category, String newName) => _db.update(
        'categories',
        {'name': newName.trim()},
        where: 'id = ?',
        whereArgs: [category.id],
      );

  /// Removes a category. Its entries move to Other, so no money is lost.
  Future<void> deleteCategory(MoneyCategory category) async {
    final otherId = await _otherId(category.isIncome);
    if (category.id == otherId) {
      throw ArgumentError('The Other category cannot be deleted.');
    }
    // A transaction means all three steps happen, or none of them do.
    await _db.transaction((txn) async {
      await txn.update('entries', {'category_id': otherId},
          where: 'category_id = ?', whereArgs: [category.id]);
      await txn.delete('learned_words',
          where: 'category_id = ?', whereArgs: [category.id]);
      await txn.delete('categories', where: 'id = ?', whereArgs: [category.id]);
    });
  }

  Future<int> _categoryIdFor(EntryCategory? category, bool isIncome) async {
    if (category != null) {
      final rows = await _db.rawQuery('''
        SELECT id FROM categories
        WHERE is_income = ? AND (name = ? OR starter_name = ?)
        ORDER BY name = ? DESC
        LIMIT 1
      ''', [isIncome ? 1 : 0, category.name, category.name, category.name]);
      if (rows.isNotEmpty) return rows.first['id'] as int;
    }
    return _otherId(isIncome);
  }

  Future<int> _otherId(bool isIncome) async {
    final rows = await _db.query(
      'categories',
      columns: ['id'],
      where: 'starter_name = ? AND is_income = ?',
      whereArgs: [_other, isIncome ? 1 : 0],
    );
    return rows.first['id'] as int;
  }

  // ---------- Learned words ----------

  Future<void> learnWord(String word, MoneyCategory category) => _db.insert(
        'learned_words',
        {
          'word': QuickAddParser.normalize(word),
          'category_id': category.id,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  /// Give this to QuickAddParser(learned: ...).
  Future<Map<String, EntryCategory>> learnedWords() async {
    final rows = await _db.rawQuery('''
      SELECT w.word, c.name, c.is_income
      FROM learned_words w JOIN categories c ON c.id = w.category_id
    ''');
    return {
      for (final row in rows)
        row['word'] as String: EntryCategory(
          row['name'] as String,
          isIncome: row['is_income'] == 1,
        ),
    };
  }

  // ---------- Settings (budget, starting money, reminder time) ----------

  Future<String?> setting(String name) async {
    final rows =
        await _db.query('settings', where: 'name = ?', whereArgs: [name]);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> saveSetting(String name, String value) => _db.insert(
        'settings',
        {'name': name, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  // ---------- Backup ----------

  /// Every table and its columns. Categories come first when restoring,
  /// because entries and learned words point to them.
  static const _tables = {
    'categories': ['id', 'name', 'is_income', 'starter_name'],
    'entries': ['id', 'name', 'amount', 'date', 'category_id'],
    'learned_words': ['word', 'category_id'],
    'settings': ['name', 'value'],
  };

  /// Everything in the app as text, ready to save in a file.
  Future<String> exportBackup() async => jsonEncode({
        'app': 'khoroch_koto',
        'version': 1,
        for (final table in _tables.entries)
          table.key: await _db.query(table.key, columns: table.value),
      });

  /// Replaces everything in the app with a backup.
  /// If anything in the file is wrong, nothing changes.
  Future<void> importBackup(String text) async {
    try {
      final data = jsonDecode(text) as Map<String, dynamic>;
      if (data['app'] != 'khoroch_koto' || data['version'] != 1) {
        throw const FormatException('Not a Khoroch Koto backup');
      }
      await _db.transaction((txn) async {
        for (final table in _tables.keys.toList().reversed) {
          await txn.delete(table);
        }
        final batch = txn.batch();
        for (final table in _tables.entries) {
          for (final row in data[table.key] as List) {
            _checkRow(table.key, row as Map<String, dynamic>);
            batch.insert(table.key, {
              for (final column in table.value) column: row[column],
            });
          }
        }
        await batch.commit(noResult: true);

        final others = await txn.query(
          'categories',
          where: 'starter_name = ?',
          whereArgs: [_other],
        );
        if (others.length != 2) throw const FormatException('Missing Other');
      });
    } catch (e) {
      throw FormatException('This backup could not be read: $e');
    }
  }

  /// Stops a damaged file from putting unreadable values in the app.
  static void _checkRow(String table, Map<String, dynamic> row) {
    if (table == 'entries') {
      final date = row['date'] as String;
      if (row['amount'] is! num || dateText(DateTime.parse(date)) != date) {
        throw const FormatException('Bad entry');
      }
    }
    if (table == 'settings' && row['name'] == 'starting_money') {
      double.parse(row['value'] as String);
    }
  }

  /// 2026-12-25 style text, which also sorts in the right order.
  static String dateText(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
