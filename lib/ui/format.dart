import 'package:intl/intl.dart';

import '../parser/quick_add_parser.dart';

/// 150000 becomes "৳1,50,000". Paisa shows only when there is some.
String taka(double amount) {
  final parts = amount.abs().toStringAsFixed(2).split('.');
  var whole = parts[0];
  if (whole.length > 3) {
    final last = whole.substring(whole.length - 3);
    final rest = whole
        .substring(0, whole.length - 3)
        .replaceAllMapped(RegExp(r'\B(?=(\d\d)+$)'), (_) => ',');
    whole = '$rest,$last';
  }
  final sign = amount < 0 ? '-' : '';
  return '$sign৳$whole${parts[1] == '00' ? '' : '.${parts[1]}'}';
}

/// Reads "1,500" or "১৫০০". Returns null if it is not a number.
double? readTaka(String text) {
  final clean = QuickAddParser.normalize(text).replaceAll(RegExp(r'[,৳ ]'), '');
  final value = double.tryParse(clean);
  return value != null && value.isFinite && value >= 0 ? value : null;
}

String capital(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

String dayName(DateTime day) {
  final now = DateTime.now();
  if (day == DateTime(now.year, now.month, now.day)) return 'Today';
  if (day == DateTime(now.year, now.month, now.day - 1)) return 'Yesterday';
  return DateFormat('EEEE, d MMMM').format(day);
}

String monthName(DateTime month) => month.year == DateTime.now().year
    ? DateFormat('MMMM').format(month)
    : DateFormat('MMMM y').format(month);
