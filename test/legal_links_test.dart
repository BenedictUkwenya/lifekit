import 'package:flutter_test/flutter_test.dart';
import 'package:lifekit_frontend/core/constants/legal_links.dart';

void main() {
  test('legal links carry the app language for the website', () {
    expect(LegalLinks.withLang(LegalLinks.termsOfService, 'ka'), 'https://lifekithub.com/terms?lng=ka');
    expect(LegalLinks.withLang(LegalLinks.privacyPolicy, 'ru'), 'https://lifekithub.com/privacy?lng=ru');
    // Languages the website has no legal text in fall back to English.
    expect(LegalLinks.withLang(LegalLinks.termsOfService, 'de'), 'https://lifekithub.com/terms?lng=en');
  });
}
