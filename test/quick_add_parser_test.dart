import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/parser/quick_add_parser.dart';
import 'package:khoroch/parser/word_list.dart';

void main() {
  final now = DateTime(2026, 12, 25, 14, 30);
  final today = DateTime(2026, 12, 25);
  final yesterday = DateTime(2026, 12, 24);

  /// Writes each entry as "name|taka|category" so the tests are easy to read.
  /// Income gets a + sign, and an unknown category shows as "?".
  List<String> read(String text, {Map<String, EntryCategory> learned = const {}}) {
    return QuickAddParser(learned: learned).parse(text, now: now).map((e) {
      final sign = e.isIncome ? '+' : '';
      return '${e.name}|$sign${e.amountPaisa / 100}|${e.category ?? '?'}';
    }).toList();
  }

  void check(String text, List<String> expected) {
    test('"$text"', () => expect(read(text), expected));
  }

  group('expenses', () {
    check('rickshaw 60, lunch 150', ['rickshaw|60.0|Transport', 'lunch|150.0|Food']);
    check('rickshaw 60 lunch 150', ['rickshaw|60.0|Transport', 'lunch|150.0|Food']);
    check('60 rickshaw 150 lunch', ['rickshaw|60.0|Transport', 'lunch|150.0|Food']);
    check('চা ২০, রিচার্জ ৫০', ['চা|20.0|Food', 'রিচার্জ|50.0|Mobile/Internet']);
    check('Cha 20', ['cha|20.0|Food']);
    check('water bill 500', ['water bill|500.0|Bills']);
    check('lunch 150 with rafi', ['lunch with rafi|150.0|Food']);
  });

  group('amounts', () {
    check('bazar 1,500', ['bazar|1500.0|Food']);
    check('rent 1,50,000', ['rent|150000.0|Bills']);
    check('tea 60.50', ['tea|60.5|Food']);
    check('lunch ৳150', ['lunch|150.0|Food']);
    check('lunch 150tk, bus tk.20', ['lunch|150.0|Food', 'bus|20.0|Transport']);
    check('lunch 150/-', ['lunch|150.0|Food']);
    check('চা ২০ টাকা', ['চা|20.0|Food']);
    check('rickshaw-60', ['rickshaw|60.0|Transport']);
    check('2 cha 40', ['2 cha|40.0|Food']);
    check('chal 5 kg 400', ['chal 5 kg|400.0|Food']);
  });

  group('income', () {
    check('salary 15000', ['salary|+15000.0|Salary']);
    check('+2000 freelance', ['freelance|+2000.0|Freelance']);
    check('ma 5000 income', ['ma|+5000.0|Family']);
    check('মা ৫০০০ আয়', ['মা|+5000.0|Family']);
    check('+500 gift', ['gift|+500.0|Gift']);
    check('gift 500', ['gift|500.0|Shopping']);
  });

  group('days', () {
    List<DateTime> dates(String text) =>
        QuickAddParser().parse(text, now: now).map((e) => e.date).toList();

    test('no day means today', () => expect(dates('tea 20'), [today]));
    test('a day at the start covers what follows', () {
      expect(dates('yesterday bazar 850, tea 20'), [yesterday, yesterday]);
    });
    test('a day at the end covers one entry', () {
      expect(dates('bazar 850 gotokal, tea 20'), [yesterday, today]);
    });
    test('today switches back', () {
      expect(dates('গতকাল বাজার ৮৫০, আজ চা ২০'), [yesterday, today]);
    });
    test('works across a new year', () {
      final e = QuickAddParser()
          .parse('yesterday tea 20', now: DateTime(2027, 1, 1))
          .single;
      expect(e.date, DateTime(2026, 12, 31));
    });
  });

  group('learning', () {
    check('netflix 400', ['netflix|400.0|?']);
    test('a learned word is remembered', () {
      expect(
        read('netflix 400', learned: {'Netflix': const EntryCategory('Bills')}),
        ['netflix|400.0|Bills'],
      );
    });
    test('a learned word beats the starter list', () {
      expect(
        read('gym 1000', learned: {'gym': const EntryCategory('Fitness')}),
        ['gym|1000.0|Fitness'],
      );
    });
  });

  group('problems', () {
    EntryProblem? problem(String text) =>
        QuickAddParser().parse(text, now: now).single.problem;

    test('no amount', () => expect(problem('lunch'), EntryProblem.noAmount));
    test('no name', () => expect(problem('150'), EntryProblem.noName));
    test('normal entry', () => expect(problem('lunch 150'), isNull));
    test('empty text gives nothing', () => expect(read('  , \n '), isEmpty));
  });
}
