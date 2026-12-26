import 'package:flutter_test/flutter_test.dart';
import 'package:lifekit_frontend/features/bookings/screens/book_service_screen.dart';

void main() {
  test('a provider without working hours can be asked for any day', () {
    final week = weekOrDefault([]);
    expect(week.length, 7);
    expect(week.every((d) => d['is_active'] == true), isTrue);
    expect({for (final d in week) d['day_of_week']}.length, 7);
  });

  test('hours the provider set are kept, days off included', () {
    final own = [
      {'day_of_week': 'Monday', 'start_time': '10:00', 'end_time': '14:00', 'is_active': true},
      {'day_of_week': 'Sunday', 'is_active': false},
    ];
    expect(weekOrDefault(own), same(own));
  });
}
