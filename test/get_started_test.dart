import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lifekit_frontend/core/theme/app_theme.dart';
import 'package:lifekit_frontend/features/home/widgets/get_started_card.dart';
import 'package:lifekit_frontend/features/onboarding/get_started.dart';
import 'package:lifekit_frontend/features/onboarding/screens/welcome_intent_screen.dart';
import 'package:lifekit_frontend/features/provider/models/plan_catalog.dart';
import 'package:lifekit_frontend/features/provider/widgets/plan_limit_sheet.dart';
import 'package:lifekit_frontend/features/provider/widgets/plus_card.dart';
import 'package:lifekit_frontend/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(Widget child, {String lang = 'en', double text = 1}) => MaterialApp(
      theme: AppTheme.light(),
      locale: Locale(lang),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (c, w) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(text)), child: w!),
      home: child,
    );

Future<void> _phone(WidgetTester t, {double width = 360, double height = 740}) async {
  t.view.physicalSize = Size(width, height);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Future<void> _run(WidgetTester t) async {
  for (var i = 0; i < 20; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// Repeating animations keep timers alive; drop the tree before the test ends.
Future<void> _close(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 1));
}

final _now = DateTime(2027, 1, 10);
Map<String, dynamic> _profile({bool helper = false, String? photo, String created = '2027-01-08', String? review}) => {
      'id': 'u1',
      'is_service_provider': helper,
      'profile_picture_url': photo,
      'created_at': created,
      'provider_review_status': review ?? 'none',
    };
Map<StartStep, StartState> _states(GetStarted g) => {for (final i in g.items) i.step: i.state};

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('steps', () {
    test('a client gets photo, look around, book, and no ID check', () {
      final g = GetStarted.build(profile: _profile(), intent: StartIntent.find, now: _now)!;
      expect(g.items.map((i) => i.step), [StartStep.photo, StartStep.explore, StartStep.book]);
      expect(g.next, StartStep.photo);
      expect(g.forHelper, isFalse);
    });

    test('a booking also covers looking around, and finishes the list', () {
      final g = GetStarted.build(profile: _profile(photo: 'x'), intent: StartIntent.find, hasBooking: true, now: _now)!;
      expect(g.complete, isTrue);
      expect(g.next, isNull);
    });

    test('a helper is led through account, ID, service, approval', () {
      final g = GetStarted.build(profile: _profile(photo: 'x'), intent: StartIntent.offer, now: _now)!;
      expect(g.items.map((i) => i.step),
          [StartStep.photo, StartStep.helper, StartStep.verify, StartStep.service, StartStep.review]);
      expect(g.next, StartStep.helper);
    });

    test('an ID in review waits, and the next step moves on', () {
      final g = GetStarted.build(
        profile: _profile(helper: true, photo: 'x'),
        checks: {'identity_status': 'review', 'steps': {'identity': false}, 'review_status': 'none'},
        services: [{'status': 'draft', 'price': 0}],
        now: _now,
      )!;
      expect(_states(g)[StartStep.verify], StartState.waiting);
      expect(_states(g)[StartStep.service], StartState.todo, reason: 'an empty draft is not a service yet');
      expect(g.next, StartStep.service);
    });

    test('a refused ID or review says so', () {
      final g = GetStarted.build(
        profile: _profile(helper: true, photo: 'x'),
        checks: {'identity_status': 'rejected', 'steps': {}, 'review_status': 'rejected'},
        now: _now,
      )!;
      expect(g.items.where((i) => i.needsFix).map((i) => i.step), [StartStep.verify, StartStep.review]);
    });

    test('an approved helper with a service is finished', () {
      final g = GetStarted.build(
        profile: _profile(helper: true, photo: 'x'),
        checks: {'identity_status': 'none', 'steps': {'identity': false}, 'review_status': 'approved'},
        services: [{'status': 'active', 'price': 20}],
        now: _now,
      )!;
      expect(g.complete, isTrue);
    });

    test('older clients see it until they have booked, and can finish a list they started', () {
      final old = _profile(created: '2026-11-01');
      expect(GetStarted.build(profile: old, now: _now)!.forHelper, isFalse);
      expect(GetStarted.build(profile: old, hasBooking: true, now: _now), isNull);
      expect(GetStarted.build(profile: old, hasBooking: true, seen: true, now: _now), isNotNull);
      expect(GetStarted.build(profile: _profile(), now: _now), isNotNull);
    });
  });

  test('intent is remembered per account', () async {
    await const StartPrefs('a').setIntent(StartIntent.both);
    expect(await const StartPrefs('a').intent(), StartIntent.both);
    expect(await const StartPrefs('b').intent(), isNull);
  });

  test('LifeKit Plus counts only while it runs', () {
    expect(PlanCatalog.hasPlus({'newcomer_tier': 'plus', 'newcomer_expiry': '2027-02-01'}, now: _now), isTrue);
    expect(PlanCatalog.hasPlus({'newcomer_tier': 'plus', 'newcomer_expiry': '2027-01-01'}, now: _now), isFalse);
    expect(PlanCatalog.hasPlus({}, now: _now), isFalse);
  });

  for (final lang in ['en', 'ka', 'ru']) {
    testWidgets('screens fit a small phone with large text ($lang)', (t) async {
      await _phone(t, width: 320, height: 640);
      final list = GetStarted.build(profile: _profile(), intent: StartIntent.offer, now: _now)!;
      await t.pumpWidget(_app(const WelcomeIntentScreen(), lang: lang, text: 1.3));
      await _run(t);
      expect(t.takeException(), isNull);
      await _close(t);
      await t.pumpWidget(_app(
          Scaffold(
            body: ListView(children: [
              GetStartedView(list: list, onOpen: (_) {}, onHide: () {}),
              StartDoneView(forHelper: true, onClose: () {}),
              PlusCard(active: false, onSeePlans: () {}),
              PlusCard(active: true, until: _now),
            ]),
          ),
          lang: lang,
          text: 1.3));
      await _run(t);
      expect(t.takeException(), isNull);
      await _close(t);
      for (final limit in PlanLimit.values) {
        for (final canBuy in [true, false]) {
          await t.pumpWidget(_app(
              Scaffold(body: Align(alignment: Alignment.bottomCenter, child: PlanLimitSheet(limit: limit, canBuy: canBuy))),
              lang: lang,
              text: 1.3));
          await _run(t);
          expect(t.takeException(), isNull, reason: '$limit $canBuy');
          await _close(t);
        }
      }
    });
  }

  testWidgets('Continue waits for an answer', (t) async {
    await _phone(t);
    await t.pumpWidget(_app(const WelcomeIntentScreen()));
    await _run(t);
    ElevatedButton button() => t.widget(find.byKey(const Key('intent_continue')));
    expect(button().onPressed, isNull);
    await t.ensureVisible(find.byKey(const Key('intent_offer')));
    await _run(t);
    await t.tap(find.byKey(const Key('intent_offer')));
    await _run(t);
    expect(button().onPressed, isNotNull);
    await _close(t);
  });

  testWidgets('tapping a step opens it; finished steps do nothing', (t) async {
    await _phone(t);
    final opened = <StartStep>[];
    final list = GetStarted.build(profile: _profile(photo: 'x'), intent: StartIntent.find, now: _now)!;
    await t.pumpWidget(_app(Scaffold(body: GetStartedView(list: list, onOpen: opened.add, onHide: () {}))));
    await _run(t);
    await t.tap(find.byKey(const Key('start_photo')));
    await t.tap(find.byKey(const Key('start_explore')));
    await t.tap(find.byKey(const Key('start_book')));
    expect(opened, [StartStep.explore, StartStep.book]);
    expect(find.textContaining("don't need an ID check"), findsOneWidget);
    await _close(t);
  });

  // Google Play: no plan names, prices or a way to the plans outside the store.
  testWidgets('without store billing the sheet never mentions a plan', (t) async {
    await _phone(t);
    for (final lang in ['en', 'ka', 'ru']) {
      for (final limit in PlanLimit.values) {
        await t.pumpWidget(_app(Scaffold(body: PlanLimitSheet(limit: limit, canBuy: false)), lang: lang));
        await _run(t);
        expect(find.byKey(const Key('limit_see_plans')), findsNothing);
        for (final w in t.widgetList<Text>(find.byType(Text))) {
          expect(w.data ?? '', isNot(matches(RegExp(r'Plus|Pro\b|₾|lifekithub|website', caseSensitive: false))),
              reason: '$lang $limit');
        }
        await _close(t);
      }
    }
    expect(PlusCard.visible(active: false, showPlans: false), isFalse);
    expect(PlusCard.visible(active: true, showPlans: false), isTrue);
  });
}
