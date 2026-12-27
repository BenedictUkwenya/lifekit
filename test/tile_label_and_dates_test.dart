import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lifekit_frontend/core/utils/dates.dart';
import 'package:lifekit_frontend/core/utils/tile_label.dart';

void main() {
  test('only a long single word shrinks the tile label', () {
    expect(tileLabelSize('My services'), 11);
    expect(tileLabelSize('Выписка за месяц'), 11);
    expect(tileLabelSize('Бронирования'), lessThan(11));
    expect(tileLabelSize('x' * 60), 8);
  });

  test('plain dates in captions are shown in the user\'s language', () async {
    await initializeDateFormatting();
    expect(localisedDates('2026-12-27 · Tbilisi', 'en'), '27 Dec · Tbilisi');
    expect(localisedDates('2027-01-02 · Тбилиси', 'ru'), startsWith('2 янв'));
    expect(localisedDates('Tbilisi', 'ka'), 'Tbilisi');
  });
}
