import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifekit_frontend/core/constants/countries.dart';
import 'package:lifekit_frontend/core/services/api_service.dart';
import 'package:lifekit_frontend/core/widgets/nationality.dart';

void main() {
  test('country list has localized names and unique codes', () {
    final ge = countryByCode('ge');
    expect(ge, isNotNull);
    expect(ge!.name('ka'), 'საქართველო');
    expect(ge.name('ru'), 'Грузия');
    expect(ge.name('en'), 'Georgia');
    expect(kCountries.map((c) => c.code).toSet().length, kCountries.length);
    expect(countryByCode(null), isNull);
    expect(countryByCode('ZZ'), isNull);
  });

  testWidgets('NationalityFlag shows a flag only when set', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Row(children: [NationalityFlag('GE'), NationalityFlag(null)]),
    ));
    expect(find.text('🇬🇪'), findsOneWidget);
    expect(find.byType(Text), findsOneWidget);
  });

  test('userIdFromToken reads the JWT subject without a network call', () {
    // header.payload.signature with payload {"sub":"abc-123"}
    const token = 'eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiJhYmMtMTIzIn0.sig';
    expect(ApiService.userIdFromToken(token), 'abc-123');
    expect(ApiService.userIdFromToken('garbage'), isNull);
    expect(ApiService.userIdFromToken(null), isNull);
  });
}
