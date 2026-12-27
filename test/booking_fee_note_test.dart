import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lifekit_frontend/core/theme/app_theme.dart';
import 'package:lifekit_frontend/features/bookings/widgets/booking_fee_note.dart';
import 'package:lifekit_frontend/features/bookings/widgets/booking_payment_card.dart';
import 'package:lifekit_frontend/l10n/app_localizations.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Map fee(String status, {num? captured}) => {
        'id': 'b1', 'status': 'booked', 'total_price': 45, 'payment_method': 'card',
        'service_fee': 2.25, 'payment_status': status, 'captured_amount': captured,
      };

  Future<void> pump(WidgetTester t, Locale locale, Widget child) async {
    t.view.physicalSize = const Size(360 * 2, 800 * 2);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      locale: locale,
      theme: AppTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ));
    await t.pump();
    expect(t.takeException(), isNull);
  }

  test('only card bookings with a fee get the note', () {
    expect(BookingFeeNote.shows(fee('held')), isTrue);
    expect(BookingFeeNote.shows({...fee('held'), 'payment_method': 'direct'}), isFalse);
    expect(BookingFeeNote.shows({...fee('held'), 'service_fee': 0}), isFalse);
    expect(BookingFeeNote.shows({...fee('held'), 'payment_status': null}), isFalse);
  });

  for (final locale in const [Locale('en'), Locale('ka'), Locale('ru')]) {
    final lc = locale.languageCode;
    testWidgets('fee note says what happened to the money ($lc)', (t) async {
      final l = await AppLocalizations.delegate.load(locale);
      for (final (booking, text) in [
        (fee('held'), l.feeNoteHeld('2.25 ₾')),
        (fee('captured', captured: 2.25), l.feeNoteCharged('2.25 ₾')),
        (fee('partially_captured', captured: 1), l.feeNotePartly('1.00 ₾')),
        (fee('released', captured: 0), l.feeNoteReleased('2.25 ₾')),
        (fee('refunded', captured: 0), l.feeNoteRefunded),
      ]) {
        await pump(t, locale, BookingFeeNote(booking: booking));
        expect(find.text(text), findsOneWidget);
      }
    });

    testWidgets('cash chosen at checkout shows without provider details ($lc)', (t) async {
      final l = await AppLocalizations.delegate.load(locale);
      await pump(
        t,
        locale,
        BookingPaymentCard(
          booking: {...fee('held'), 'provider_payment_method': 'cash'},
          isClient: true,
          otherName: 'Nino',
          debugData: const {'methods': {}, 'bank': null},
        ),
      );
      expect(find.text(l.payChosen(l.payMethodCash)), findsOneWidget);
      expect(find.text(l.payCashNote), findsOneWidget);
      expect(find.text(l.payHowToPayNoDetails('Nino')), findsNothing);
    });

    test('the stored placeholder address is translated ($lc)', () async {
      final l = await AppLocalizations.delegate.load(locale);
      expect(bookingPlace('Address via Chat', l), l.bookingAddressInChat);
      expect(bookingPlace(' Rustaveli 1 ', l), 'Rustaveli 1');
    });
  }
}
