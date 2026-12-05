import 'package:flutter_test/flutter_test.dart';
import 'package:greenfix/features/reports/domain/report.dart';

void main() {
  test('every repair percentage maps to its specified status', () {
    for (var i = 0; i <= 100; i++) {
      expect(
        statusFor(i),
        i == 0
            ? 'Submitted'
            : i < 25
            ? 'Under review'
            : i < 100
            ? 'In progress'
            : 'Completed',
      );
    }
    expect(() => statusFor(-1), throwsRangeError);
    expect(() => statusFor(101), throwsRangeError);
  });
  test(
    'duplicate distance handles address-only reports and the 50 m boundary',
    () {
      const origin = Place('', 0, 0);
      expect(origin.distanceTo(const Place('Street')), double.infinity);
      expect(origin.distanceTo(const Place('', 0, .00044)), lessThan(50));
      expect(origin.distanceTo(const Place('', 0, .00046)), greaterThan(50));
    },
  );
}
