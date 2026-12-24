/// A category saved in the database.
class MoneyCategory {
  final int id;
  final String name;
  final bool isIncome;

  /// The name it had on day one, or null if the user made it.
  final String? starterName;

  const MoneyCategory({
    required this.id,
    required this.name,
    required this.isIncome,
    this.starterName,
  });
}

/// One saved income or expense.
class MoneyEntry {
  final int id;
  final String name;

  /// Money in taka.
  final double amount;
  final DateTime date;
  final MoneyCategory category;

  const MoneyEntry({
    required this.id,
    required this.name,
    required this.amount,
    required this.date,
    required this.category,
  });

  bool get isIncome => category.isIncome;
}

/// Totals for a period, used by the home screen and the monthly report.
class Totals {
  final double income;
  final double spent;

  /// Spending per category name, biggest first.
  final Map<String, double> spentByCategory;

  const Totals({
    required this.income,
    required this.spent,
    required this.spentByCategory,
  });

  double get saved => income - spent;
}
