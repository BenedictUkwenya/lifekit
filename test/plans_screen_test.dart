import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lifekit_frontend/core/theme/app_theme.dart';
import 'package:lifekit_frontend/features/provider/models/plan_catalog.dart';
import 'package:lifekit_frontend/features/provider/screens/provider_onboarding_intro_screen.dart';
import 'package:lifekit_frontend/features/provider/screens/subscription_plans_screen.dart';
import 'package:lifekit_frontend/l10n/app_localizations.dart';

Widget _app(Locale locale, Widget home) => MaterialApp(
      locale: locale,
      theme: AppTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    );

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('PlanCatalog', () {
    test('fallback matches the brief: GEL, 12/15/39, yearly = 10 months', () {
      final c = PlanCatalog.fallback();
      expect(c.paidPlansEnabled, isFalse);
      expect(c.currency, 'GEL');
      expect(c.freeMonthsOnYearly, 2);
      expect(c.newcomer.map((p) => p.id), ['free', 'plus']);
      expect(c.helper.map((p) => p.id), ['free', 'plus', 'pro']);
      expect(c.newcomer[1].monthly, 12);
      expect(c.newcomer[1].price(yearlyBilling: true), 120);
      expect(c.helper[1].listings, 3);
      expect(c.helper[1].popular, isTrue);
      expect(c.helper[2].listings, isNull); // unlimited
      expect(c.helper[2].includesLifekitPlus, isTrue);
      expect(c.newcomer[0].groupsCreated, 2);
    });

    test('parses the backend payload and tolerates odd values', () {
      final c = PlanCatalog.fromJson({
        'paid_plans_enabled': true,
        'yearly_months': '11',
        'service_fee_percent': '5',
        'helper': [
          {'id': 'plus', 'monthly': '15', 'yearly': 165, 'listings': 3, 'features': ['x']},
        ],
      });
      expect(c.paidPlansEnabled, isTrue);
      expect(c.freeMonthsOnYearly, 1);
      expect(c.serviceFeePercent, 5);
      expect(c.helper.single.monthly, 15);
      expect(c.newcomer, isEmpty);
    });

    test('tiers: business is legacy Pro, and Helper Pro includes LifeKit Plus', () {
      expect(PlanCatalog.helperTierOf('BUSINESS'), 'pro');
      expect(PlanCatalog.helperTierOf(null), 'free');
      expect(PlanCatalog.helperTierOf('weird'), 'free');
      expect(PlanCatalog.newcomerTierOf('pro'), 'plus');
      expect(PlanCatalog.newcomerTierOf('plus'), 'free');
    });
  });

  for (final locale in const [Locale('en'), Locale('ka'), Locale('ru')]) {
    testWidgets('plans screen: both sides, yearly, coming soon (${locale.languageCode})', (t) async {
      t.view.physicalSize = const Size(360 * 3, 690 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);

      await t.pumpWidget(_app(locale, const SubscriptionPlansScreen(initialSide: PlanSide.newcomer)));
      await t.pump(const Duration(seconds: 2));
      final l10n = await AppLocalizations.delegate.load(locale);

      expect(find.text(l10n.plansTitle), findsOneWidget);
      expect(find.text(l10n.plansNameLifekitPlus), findsOneWidget);
      expect(find.text(l10n.plansComingSoonBanner), findsOneWidget);
      expect(t.takeException(), isNull);

      await t.tap(find.byKey(const Key('plans_side_helper')));
      await t.tap(find.byKey(const Key('plans_yearly')));
      await t.pump(const Duration(seconds: 2));

      expect(find.text(l10n.plansNameHelperPlus), findsOneWidget);
      expect(find.text(l10n.plansPopular), findsOneWidget);
      expect(find.text(l10n.plansListings(3)), findsOneWidget);
      expect(find.text('150 ₾'), findsOneWidget);
      await t.scrollUntilVisible(find.text(l10n.plansNameHelperPro), 300);
      await t.pump(const Duration(seconds: 2));
      expect(find.text('390 ₾'), findsOneWidget);
      expect(find.text(l10n.plansListingsUnlimited), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('switch to professional screen lays out (${locale.languageCode})', (t) async {
      t.view.physicalSize = const Size(360 * 3, 640 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);

      await t.pumpWidget(_app(locale, const ProviderOnboardingIntroScreen()));
      await t.pump(const Duration(seconds: 2));
      final l10n = await AppLocalizations.delegate.load(locale);

      expect(find.text(l10n.proSwitchTitle), findsOneWidget);
      expect(find.text(l10n.proSwitchCta), findsOneWidget);
      await t.scrollUntilVisible(find.text(l10n.proSwitchStep2), 200);
      await t.pump(const Duration(seconds: 1));
      expect(find.text(l10n.proSwitchStep2), findsOneWidget);
      // The bank step (4 steps now) makes the page longer: let its staggered
      // entrance animations finish before the test ends.
      await t.pump(const Duration(seconds: 3));
      expect(find.text(l10n.proSwitchStepBank), findsOneWidget);
      // Items built lazily in the last frame start short entrance timers.
      await t.pump(const Duration(seconds: 2));
      expect(t.takeException(), isNull);
    });
  }
}
