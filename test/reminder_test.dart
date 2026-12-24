import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch_koto/reminder.dart';

void main() {
  const tenPm = 22 * 60;

  test('includes today if nothing was written', () {
    final times = reminderTimes(
      now: DateTime(2026, 12, 25, 14),
      minutes: tenPm,
      doneToday: false,
    );
    expect(times, hasLength(14));
    expect(times.first, DateTime(2026, 12, 25, 22));
  });

  test('skips today once something was written', () {
    final times = reminderTimes(
      now: DateTime(2026, 12, 25, 14),
      minutes: tenPm,
      doneToday: true,
    );
    expect(times.first, DateTime(2026, 12, 26, 22));
  });

  test('skips today if the time has passed', () {
    final times = reminderTimes(
      now: DateTime(2026, 12, 31, 23),
      minutes: tenPm,
      doneToday: false,
    );
    expect(times.first, DateTime(2027, 1, 1, 22));
  });
}
