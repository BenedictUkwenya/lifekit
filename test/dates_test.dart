import 'package:flutter_test/flutter_test.dart';
import 'package:lifekit_frontend/core/utils/dates.dart';

void main() {
  test('API UTC timestamps come back as local time', () {
    final d = parseApiDate('2026-12-04 17:00:00+00');
    expect(d.isUtc, isFalse);
    expect(d, DateTime.utc(2026, 12, 4, 17).toLocal());
  });

  test('bad or missing values fall back to now instead of throwing', () {
    final before = DateTime.now().subtract(const Duration(seconds: 1));
    expect(parseApiDate(null).isAfter(before), isTrue);
    expect(parseApiDate('not a date').isAfter(before), isTrue);
  });
}
