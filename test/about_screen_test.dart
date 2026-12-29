import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifekit_frontend/core/utils/store_rules.dart';
import 'package:lifekit_frontend/features/profile/screens/about_screen.dart';
import 'package:lifekit_frontend/l10n/app_localizations.dart';

void main() {
  for (final lang in ['en', 'ka', 'ru']) {
    testWidgets('About shows Rosclan company details ($lang)', (tester) async {
      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const AboutScreen(),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Rosclan LLC'), findsOneWidget);
      expect(find.text('400486755'), findsOneWidget);
      expect(find.text('+995 574 007 342'), findsOneWidget);
      expect(find.text('hello@lifekithub.com'), findsOneWidget);
      expect(tester.takeException(), isNull); // no overflow
    });
  }

  // Google Play: no way from the app to a page that sells plans.
  testWidgets('Website is plain text where the store sells no plans', (tester) async {
    addTearDown(() => StoreRules.storeBillingLive = false);
    Future<bool> tappable() async {
      await tester.pumpWidget(MaterialApp(
        key: UniqueKey(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const AboutScreen(),
      ));
      await tester.pumpAndSettle();
      final site = find.text('lifekithub.com');
      await tester.scrollUntilVisible(site, 100);
      return find.ancestor(of: site, matching: find.byType(InkWell)).evaluate().isNotEmpty;
    }

    StoreRules.storeBillingLive = false;
    expect(await tappable(), isFalse);
    StoreRules.storeBillingLive = true;
    expect(await tappable(), isTrue);
  });
}
