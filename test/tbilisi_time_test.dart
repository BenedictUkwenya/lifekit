import 'package:flutter_test/flutter_test.dart';
import 'package:lifekit_frontend/core/utils/tbilisi_time.dart';

void main() {
  test('12:00 picked in the app is 12:00 in Tbilisi, whatever the phone zone', () {
    expect(fromTbilisi(DateTime(2026, 12, 30, 12)), DateTime.utc(2026, 12, 30, 8));
    expect(fromTbilisi(DateTime(2027, 1, 1, 2)), DateTime.utc(2026, 12, 31, 22));
  });

  test('shows a stored time on the Tbilisi clock and round-trips', () {
    final t = toTbilisi(DateTime.parse('2026-12-31T22:30:00+00:00'));
    expect([t.day, t.month, t.hour, t.minute], [1, 1, 2, 30]);
    expect(fromTbilisi(t), DateTime.utc(2026, 12, 31, 22, 30));
    // Same answer when the instant arrives in the phone's own zone.
    expect(toTbilisi(DateTime.parse('2026-12-31T22:30:00Z').toLocal()), t);
  });
}
