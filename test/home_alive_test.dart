import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lifekit_frontend/core/theme/app_theme.dart';
import 'package:lifekit_frontend/features/home/widgets/home_alive.dart';
import 'package:lifekit_frontend/l10n/app_localizations.dart';

Widget _app(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
      locale: locale,
      theme: AppTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('greeting follows the time of day', () async {
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    expect(timeGreeting(l10n, 'Nino', DateTime(2026, 1, 1, 8)), 'Good morning, Nino');
    expect(timeGreeting(l10n, 'Nino', DateTime(2026, 1, 1, 14)), 'Good afternoon, Nino');
    expect(timeGreeting(l10n, 'Nino', DateTime(2026, 1, 1, 21)), 'Good evening, Nino');
    expect(timeGreeting(l10n, 'Nino', DateTime(2026, 1, 1, 2)), 'Good evening, Nino');
  });

  testWidgets('activity strip writes anonymous, localised lines', (t) async {
    final at = DateTime.now().subtract(const Duration(minutes: 5)).toIso8601String();
    await t.pumpWidget(_app(ActivityTicker(items: [
      {'kind': 'booking', 'category': 'Cleaning', 'area': 'Vake', 'at': at},
    ])));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('Someone booked Cleaning in Vake'), findsOneWidget);
    expect(find.text('5m ago'), findsOneWidget);
  });

  testWidgets('nothing shows when there is no data', (t) async {
    await t.pumpWidget(_app(Column(children: [
      HomeHero(slides: const [], onTap: (_) {}),
      HomeStories(stories: const [], onAction: (_) {}),
      const ActivityTicker(items: []),
    ])));
    expect(find.byType(Text), findsNothing);
  });

  testWidgets('next booking counts down when it is close', (t) async {
    final when = DateTime.now().add(const Duration(hours: 2, minutes: 10));
    await t.pumpWidget(_app(SizedBox(width: 380, child: NextBookingCard(when: when, title: 'Deep cleaning', onTap: () {}))));
    expect(find.text('Deep cleaning'), findsOneWidget);
    expect(find.textContaining('in 2 h'), findsOneWidget);
    expect(NextBookingCard.shows(DateTime.now().add(const Duration(days: 10))), isFalse);
  });
}
