import 'word_list.dart';

/// Why an entry can't be saved yet.
enum EntryProblem { noAmount, noName }

/// One income or expense found in the typed text.
class ParsedEntry {
  final String name;

  /// Money in paisa (60 taka = 6000). Whole numbers avoid rounding mistakes.
  final int amountPaisa;
  final bool isIncome;

  /// Null means "I don't know this word", so the app should ask.
  final EntryCategory? category;
  final DateTime date;
  final EntryProblem? problem;

  const ParsedEntry({
    required this.name,
    required this.amountPaisa,
    required this.isIncome,
    required this.category,
    required this.date,
    this.problem,
  });
}

/// Turns "rickshaw 60, lunch 150" into two entries.
class QuickAddParser {
  /// Words the user has taught the app. These win over the starter list.
  final Map<String, EntryCategory> learned;

  QuickAddParser({Map<String, EntryCategory> learned = const {}})
      : learned = {
          for (final e in learned.entries) normalize(e.key): e.value,
        };

  static const _today = {'today', 'aj', 'ajke', 'আজ', 'আজকে'};
  static const _yesterday = {
    'yesterday', 'kal', 'kalke', 'gotokal', 'গতকাল', 'কাল', 'কালকে',
  };
  static const _incomeMarks = {'income', 'আ\u09DF'}; // আয়
  static const _currency = {'tk', 'taka', 'টাকা', 'bdt'};
  static const _units = {
    'kg', 'g', 'gm', 'gram', 'ta', 'pcs', 'cup', 'liter', 'litre', 'l',
    'কেজি', 'গ্রাম', 'টা', 'কাপ', 'লিটার',
  };

  static final _number = RegExp(r'^(\+)?(\d+(?:\.\d+)?)$');

  /// Lower case, English digits, single spaces, one spelling of য় ড় ঢ়.
  static String normalize(String text) {
    var s = text.toLowerCase();
    const bangla = '০১২৩৪৫৬৭৮৯';
    for (var i = 0; i < 10; i++) {
      s = s.replaceAll(bangla[i], '$i');
    }
    return s
        .replaceAll('\u09AF\u09BC', '\u09DF')
        .replaceAll('\u09A1\u09BC', '\u09DC')
        .replaceAll('\u09A2\u09BC', '\u09DD')
        .replaceAll(RegExp('[\u200B-\u200D\uFEFF]'), '')
        .replaceAll(RegExp(r'[ \t\r]+'), ' ')
        .trim();
  }

  /// [now] is passed in so tests can choose the date.
  List<ParsedEntry> parse(String input, {required DateTime now}) {
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(now.year, now.month, now.day - 1);

    final text = _cleanMoney(normalize(input));
    final entries = <ParsedEntry>[];
    var currentDate = today;

    for (final part in text.split(RegExp(r'[,;\n।]'))) {
      var date = currentDate;
      final words = <String>[];

      for (final word in part.split(' ').where((w) => w.isNotEmpty)) {
        final DateTime? day = _today.contains(word)
            ? today
            : _yesterday.contains(word)
                ? yesterday
                : null;
        if (day != null) {
          date = day;
          // A day at the start also covers the entries after it.
          if (words.isEmpty) currentDate = day;
        } else if (!_currency.contains(word)) {
          words.add(word);
        }
      }

      if (words.isEmpty) continue;
      for (final group in _split(words)) {
        entries.add(_build(group, date));
      }
    }
    return entries;
  }

  /// Removes money signs: "৳1,500", "60tk" and "150/-" become plain numbers.
  static String _cleanMoney(String s) {
    return s
        .replaceAllMapped(
          RegExp(r'(^|[^\d.,])(\d{1,3}(?:,\d{2,3})*,\d{3})(?![\d])'),
          (m) => '${m[1]}${m[2]!.replaceAll(',', '')}',
        )
        .replaceAll('৳', ' ')
        .replaceAll(RegExp(r'/[-=]'), ' ')
        .replaceAllMapped(
          RegExp(r'(^|\s|\+)(?:tk|taka)\.?(?=\d)'),
          (m) => m[1]!,
        )
        .replaceAllMapped(
          RegExp(r'(\d)(?:tk|taka|টাকা)\.?(?=\s|,|;|$)', multiLine: true),
          (m) => m[1]!,
        )
        .replaceAll(RegExp(r'[:=]'), ' ')
        .replaceAll(RegExp(r'-(?=\s|\d)'), ' ')
        .replaceAll(RegExp(r'\+ +(?=\d)'), '+');
  }

  /// Splits "rickshaw 60 lunch 150" (no comma) into two groups.
  static List<_Group> _split(List<String> words) {
    // A number is an amount unless it is a quantity: "2 kg", "cha 2 40".
    final isAmount = [
      for (var i = 0; i < words.length; i++)
        _number.hasMatch(words[i]) &&
            !(i + 1 < words.length &&
                (_number.hasMatch(words[i + 1]) ||
                    _units.contains(words[i + 1]))),
    ];

    // "2 cha 40": starts and ends with a number, so the first is a quantity.
    if (isAmount.first && isAmount.last && words.length > 1) {
      isAmount[0] = false;
    }

    final amountFirst = isAmount.first;
    final groups = <_Group>[_Group()];

    for (var i = 0; i < words.length; i++) {
      final group = groups.last;
      if (!isAmount[i]) {
        // "rickshaw 60 lunch 150": new entry if another amount is coming.
        final moreAmounts = isAmount.skip(i).contains(true);
        if (!amountFirst && group.amount != null && moreAmounts) {
          groups.add(_Group()..words.add(words[i]));
        } else {
          group.words.add(words[i]);
        }
      } else if (group.amount != null) {
        groups.add(_Group()..amount = words[i]);
      } else {
        group.amount = words[i];
      }
    }
    return groups;
  }

  ParsedEntry _build(_Group group, DateTime date) {
    var isIncome = group.amount?.startsWith('+') ?? false;
    final nameWords = <String>[];
    for (final word in group.words) {
      if (_incomeMarks.contains(word)) {
        isIncome = true;
      } else {
        nameWords.add(word);
      }
    }
    // "income 5000" has no other name, so call it "income".
    if (nameWords.isEmpty && isIncome) nameWords.add('income');

    final name = nameWords.join(' ');
    final category = _findCategory(nameWords, isIncome);
    final paisa = _toPaisa(group.amount);

    return ParsedEntry(
      name: name,
      amountPaisa: paisa,
      isIncome: isIncome || (category?.isIncome ?? false),
      category: category,
      date: date,
      problem: paisa == 0
          ? EntryProblem.noAmount
          : name.isEmpty
              ? EntryProblem.noName
              : null,
    );
  }

  static int _toPaisa(String? amount) {
    if (amount == null) return 0;
    return (double.parse(_number.firstMatch(amount)![2]!) * 100).round();
  }

  EntryCategory? _findCategory(List<String> words, bool isIncome) {
    // Try the full name, then two-word phrases, then single words.
    final tries = <String>[
      words.join(' '),
      for (var i = 0; i + 1 < words.length; i++) '${words[i]} ${words[i + 1]}',
      ...words,
    ];

    for (final t in tries) {
      final found = learned[t];
      if (found != null && (!isIncome || found.isIncome)) return found;
    }
    for (final t in tries) {
      final income = _incomeLookup[t];
      if (income != null) return income;
      final other = isIncome ? _hintLookup[t] : _expenseLookup[t];
      if (other != null) return other;
    }
    return null;
  }

  static final _expenseLookup = _lookup(expenseWords, false);
  static final _incomeLookup = _lookup(incomeWords, true);
  static final _hintLookup = _lookup(incomeHintWords, true);

  static Map<String, EntryCategory> _lookup(
    Map<String, List<String>> source,
    bool isIncome,
  ) {
    return {
      for (final e in source.entries)
        for (final word in e.value)
          normalize(word): EntryCategory(e.key, isIncome: isIncome),
    };
  }
}

/// The words and amount that belong to one entry.
class _Group {
  final List<String> words = [];
  String? amount;
}
