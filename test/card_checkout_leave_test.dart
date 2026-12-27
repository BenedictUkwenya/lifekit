import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifekit_frontend/features/bookings/screens/card_checkout_screen.dart';
import 'package:lifekit_frontend/l10n/app_localizations.dart';

/// Leaving the card page checks the payment one last time.
void main() {
  Future<String?> leave(
    WidgetTester t,
    Future<Map<String, dynamic>> Function(String) status, {
    bool systemBack = false,
  }) async {
    String? outcome;
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => outcome = await Navigator.of(context).push<String>(
            MaterialPageRoute(
              builder: (_) => CardCheckoutScreen(
                checkoutId: 'c1',
                checkoutUrl: '::no page in tests::',
                amount: 1.7,
                statusForTest: status,
              ),
            ),
          ),
          child: const Text('go'),
        ),
      ),
    ));
    await t.tap(find.text('go'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    if (systemBack) {
      await t.binding.handlePopRoute();
    } else {
      await t.tap(find.text('Cancel'));
    }
    await t.pump();
    await t.pump(const Duration(seconds: 9));
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(CardCheckoutScreen), findsNothing);
    expect(t.takeException(), isNull);
    return outcome;
  }

  testWidgets('already paid: closing still counts as paid', (t) async {
    expect(await leave(t, (_) async => {'status': 'paid'}), 'paid');
  });
  testWidgets('not paid: cancelled', (t) async {
    expect(await leave(t, (_) async => {'status': 'pending'}), 'cancelled');
  });
  testWidgets('the phone back button checks too', (t) async {
    expect(await leave(t, (_) async => {'status': 'paid'}, systemBack: true), 'paid');
  });
  testWidgets('declined is reported as declined', (t) async {
    expect(await leave(t, (_) async => {'status': 'declined'}), 'declined');
  });
  testWidgets('offline: never claims the card was not charged', (t) async {
    expect(await leave(t, (_) async => throw Exception('offline')), 'unknown');
  });
  testWidgets('no answer in time: unknown, and the page still closes', (t) async {
    expect(
      await leave(t, (_) => Future.delayed(const Duration(seconds: 30), () => {'status': 'paid'})),
      'unknown',
    );
    await t.pump(const Duration(seconds: 30));
  });
}
