import 'package:flutter/widgets.dart';

/// Public legal pages (hosted by provider-web at lifekithub.com).
/// The same URLs go in App Store Connect and the Play Console listing.
class LegalLinks {
  static const privacyPolicy = 'https://lifekithub.com/privacy';
  static const termsOfService = 'https://lifekithub.com/terms';

  /// Languages the website has legal text in; anything else gets English.
  static const _siteLangs = {'en', 'ka', 'ru'};

  /// [url] with `?lng=` set, so the page opens in [languageCode]
  /// (the website reads `lng` before its own saved choice).
  static String withLang(String url, String languageCode) {
    final lang = _siteLangs.contains(languageCode) ? languageCode : 'en';
    final uri = Uri.parse(url);
    return uri.replace(queryParameters: {...uri.queryParameters, 'lng': lang}).toString();
  }

  /// [url] in the language the app is currently showing.
  static String inAppLanguage(BuildContext context, String url) =>
      withLang(url, Localizations.localeOf(context).languageCode);
}
