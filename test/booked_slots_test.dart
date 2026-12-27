import 'package:flutter_test/flutter_test.dart';
import 'package:lifekit_frontend/core/utils/booked_slots.dart';

void main() {
  const day = '2026-12-29';
  final booked = [
    {'day': day, 'start_time': '14:30', 'end_time': '16:00', 'blocked': false},
    {'day': '2026-12-30', 'blocked': true},
    {'day': '2026-12-31', 'start_time': '23:00', 'end_time': '24:00', 'blocked': false},
  ];
  bool taken(String d, int h, int m, [int hours = 1]) =>
      overlapsBooked(booked, day: d, startMinutes: h * 60 + m, hours: hours);

  test('only the booked hours are taken', () {
    expect(taken(day, 13, 30), isFalse);
    expect(taken(day, 14, 0), isTrue);
    expect(taken(day, 15, 30), isTrue);
    expect(taken(day, 16, 0), isFalse);
  });

  test('a longer booking may not run into the next one', () {
    expect(taken(day, 12, 0, 2), isFalse);
    expect(taken(day, 12, 0, 3), isTrue);
  });

  test('whole-day blocks, midnight and other days', () {
    expect(taken('2026-12-30', 9, 0), isTrue);
    expect(taken('2026-12-31', 23, 30), isTrue);
    expect(taken('2027-01-01', 9, 0), isFalse);
  });

  test('a visit must finish by closing time', () {
    bool past(int h, int m, int hours, String end) =>
        runsPastClosing(startMinutes: h * 60 + m, hours: hours, endTime: end);
    expect(past(16, 0, 1, '17:00'), isFalse);
    expect(past(16, 30, 1, '17:00'), isTrue);
    expect(past(15, 30, 2, '17:00'), isTrue);
    expect(past(22, 0, 2, '23:59'), isFalse); // open until midnight
    expect(past(16, 30, 1, ''), isFalse); // unknown closing time
  });
}
