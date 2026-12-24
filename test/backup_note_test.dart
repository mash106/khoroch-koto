import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch_koto/app_state.dart';

void main() {
  final now = DateTime(2026, 12, 25, 14);
  int? days({DateTime? backup, DateTime? first}) =>
      daysWithoutBackup(now: now, lastBackup: backup, firstEntry: first);

  test('stays quiet for 7 days', () {
    final first = DateTime(2026, 11, 1);
    expect(days(backup: DateTime(2026, 12, 25), first: first), isNull);
    expect(days(backup: DateTime(2026, 12, 18), first: first), isNull);
    expect(days(backup: DateTime(2026, 12, 17), first: first), 8);
  });

  test('counts from the first entry if there is no backup', () {
    expect(days(first: DateTime(2026, 12, 20)), isNull);
    expect(days(first: DateTime(2026, 12, 10)), 15);
  });

  test('says nothing when the app is empty', () => expect(days(), isNull));
}
