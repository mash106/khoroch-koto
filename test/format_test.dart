import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch_koto/ui/format.dart';

void main() {
  test('writes taka the Bangladeshi way', () {
    expect(taka(60), '৳60');
    expect(taka(20.5), '৳20.50');
    expect(taka(1500), '৳1,500');
    expect(taka(150000), '৳1,50,000');
    expect(taka(12345678), '৳1,23,45,678');
    expect(taka(-250), '-৳250');
  });

  test('reads typed amounts', () {
    expect(readTaka('1,500'), 1500);
    expect(readTaka('১৫০০'), 1500);
    expect(readTaka('৳60.50'), 60.5);
    expect(readTaka('lunch'), isNull);
    expect(readTaka('-5'), isNull);
    expect(readTaka(''), isNull);
  });
}
