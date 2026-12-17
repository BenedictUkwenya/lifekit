import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lifekit_frontend/core/providers/cart_provider.dart';
import 'package:lifekit_frontend/core/theme/app_theme.dart';
import 'package:lifekit_frontend/features/bookings/screens/book_service_screen.dart';
import 'package:lifekit_frontend/features/services/screens/service_booking_detail_screen.dart';
import 'package:lifekit_frontend/l10n/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A listing as the API returns it: priced options, no photos (so no image
/// loading in tests), open to swaps.
final Map<String, dynamic> _service = {
  'id': 'svc',
  'provider_id': 'p',
  'title': 'Professional Home & Office Cleaning Services',
  'description': 'Deep cleaning for flats and offices. ' * 12,
  'price': 40,
  'pricing_type': 'fixed',
  'service_type': 'Home Service (HS)',
  'location_text': 'Vake, Tbilisi',
  'is_skill_swap_available': true,
  'image_urls': <String>[],
  'service_categories': {'name': 'Cleaning'},
  'service_options': [
    {'name': 'Studio flat', 'price': 40, 'unit': 'session', 'note': 'Up to 40 m²'},
    {'name': 'Two-bedroom flat with balcony and kitchen', 'price': 75, 'unit': 'session'},
    {'name': 'Windows', 'price': 15, 'unit': 'hour'},
  ],
};

Widget _app(Locale locale, Widget home) => ChangeNotifierProvider(
      create: (_) => CartProvider(),
      child: MaterialApp(
        locale: locale,
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    );

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final locale in const [Locale('en'), Locale('ka'), Locale('ru')]) {
    testWidgets('service page draws without overflow (${locale.languageCode})', (t) async {
      t.view.physicalSize = const Size(390 * 3, 667 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);

      await t.pumpWidget(_app(
        locale,
        ServiceBookingDetailScreen(
          providerId: 'p',
          serviceId: 'svc',
          serviceTitle: 'Cleaning',
          providerName: 'Nino Beridze',
          initialService: _service,
        ),
      ));
      for (var k = 0; k < 10; k++) {
        await t.pump(const Duration(milliseconds: 200));
      }

      final l10n = await AppLocalizations.delegate.load(locale);
      expect(find.text(_service['title'] as String), findsWidgets);
      expect(find.text(l10n.sdPricesTitle), findsOneWidget);
      expect(find.text(l10n.providerBookNow), findsOneWidget);
      // Scroll through every section so each one lays out.
      await t.drag(find.byType(CustomScrollView), const Offset(0, -3000));
      for (var k = 0; k < 6; k++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      expect(t.takeException(), isNull);
    });

    testWidgets('book page draws without overflow (${locale.languageCode})', (t) async {
      t.view.physicalSize = const Size(390 * 3, 667 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);

      await t.pumpWidget(_app(
        locale,
        BookServiceScreen(service: _service, providerName: 'Nino Beridze'),
      ));
      // Let the (failing, offline) availability requests settle.
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 800)));
      for (var k = 0; k < 10; k++) {
        await t.pump(const Duration(milliseconds: 200));
      }

      final l10n = await AppLocalizations.delegate.load(locale);
      expect(find.text(l10n.bkPickTime), findsOneWidget);
      expect(find.text(l10n.bkSummaryTitle), findsOneWidget);
      await t.drag(find.byType(SingleChildScrollView).first, const Offset(0, -3000));
      for (var k = 0; k < 6; k++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      expect(t.takeException(), isNull);
    });
  }
}
