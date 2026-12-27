import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lifekit_frontend/core/providers/cart_provider.dart';
import 'package:lifekit_frontend/core/theme/app_theme.dart';
import 'package:lifekit_frontend/features/bookings/screens/payment_screen.dart';
import 'package:lifekit_frontend/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  for (final locale in const [Locale('en'), Locale('ka'), Locale('ru')]) {
    testWidgets('checkout asks clients to pay the provider directly (${locale.languageCode})', (t) async {
      // iPhone 13/14 width, iPhone SE height — the tightest common screen.
      t.view.physicalSize = const Size(390 * 3, 667 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);

      final item = CartItem(
        id: '1',
        serviceId: 'svc',
        title: 'Professional Home & Office Cleaning Services',
        price: 25,
        imageUrl: '',
        providerId: 'p',
        date: DateTime.now().add(const Duration(days: 2)),
        time: const TimeOfDay(hour: 10, minute: 0),
        serviceType: 'Default',
      );

      await t.pumpWidget(ChangeNotifierProvider(
        create: (_) => CartProvider(),
        child: MaterialApp(
          locale: locale,
          theme: AppTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PaymentScreen(itemsToBook: [item]),
        ),
      ));
      await t.pump(const Duration(milliseconds: 300));

      final l10n = await AppLocalizations.delegate.load(locale);
      expect(find.text(l10n.directPayTitle), findsOneWidget);
      expect(find.text(l10n.directPayBody), findsOneWidget);
      expect(find.text(l10n.checkoutSendRequest), findsOneWidget);
      expect(find.text(l10n.checkoutTitle), findsOneWidget);
      // No wallet anywhere on the screen.
      expect(find.text(l10n.txLifekitWallet), findsNothing);
      expect(find.textContaining('Balance'), findsNothing);
      // No layout overflow.
      expect(t.takeException(), isNull);
    });
  }

  for (final locale in const [Locale('en'), Locale('ka'), Locale('ru')]) {
    testWidgets('card checkout charges only the booking fee (${locale.languageCode})', (t) async {
      t.view.physicalSize = const Size(390 * 3, 667 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);

      final item = CartItem(
        id: '1',
        serviceId: 'svc',
        title: 'Professional Home & Office Cleaning Services',
        price: 60,
        imageUrl: '',
        providerId: 'p',
        date: DateTime.now().add(const Duration(days: 2)),
        time: const TimeOfDay(hour: 10, minute: 0),
        serviceType: 'Default',
      );

      await t.pumpWidget(ChangeNotifierProvider(
        create: (_) => CartProvider(),
        child: MaterialApp(
          locale: locale,
          theme: AppTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PaymentScreen(itemsToBook: [item], cardPaymentsForTest: true),
        ),
      ));
      await t.pump(const Duration(milliseconds: 300));

      final l10n = await AppLocalizations.delegate.load(locale);
      // 60 GEL to the provider directly; the card is charged the 3 GEL fee.
      expect(find.text('3.00 ₾'), findsWidgets);
      expect(find.text(l10n.checkoutProviderLater('60.00')), findsOneWidget);
      expect(find.text(l10n.checkoutPayProviderTitle), findsOneWidget);
      expect(find.text(l10n.checkoutFeeTitle), findsOneWidget);
      expect(find.text(l10n.checkoutPayFeeButton('3.00')), findsOneWidget);
      expect(find.text(l10n.payMethodCash), findsOneWidget);
      // Cash is the only way to pay here: a plain line, nothing to tap.
      expect(find.text(l10n.checkoutPayMethod), findsOneWidget);
      expect(find.text(l10n.checkoutHowPayProvider), findsNothing);
      expect(find.byType(ChoiceChip), findsNothing);
      expect(find.text(l10n.checkoutAgreeText), findsOneWidget);
      // The full total is never shown as a card charge.
      expect(find.text('63.00 ₾'), findsNothing);
      expect(t.takeException(), isNull);

      // Ticking the box agrees to the Terms.
      final box = find.byType(Checkbox);
      await t.ensureVisible(box);
      await t.tap(box);
      await t.pump();
      expect(t.widget<Checkbox>(box).value, isTrue);
    });
  }

  test('checkout offers exactly what the provider accepts', () {
    expect(payMethodsOffered({'cash': true, 'card': false, 'transfer': true}), {'cash': true, 'transfer': true});
    expect(payMethodsOffered({'cash': false, 'transfer': true}), {'cash': false, 'transfer': true});
    expect(payMethodsOffered({'cash': false, 'transfer': false}), {'cash': true, 'transfer': false});
    expect(payMethodsOffered(null), {'cash': true, 'transfer': false});
  });
}
