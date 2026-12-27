import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lifekit_frontend/core/providers/cart_provider.dart';
import 'package:lifekit_frontend/core/theme/app_theme.dart';
import 'package:lifekit_frontend/features/bookings/screens/book_service_screen.dart';
import 'package:lifekit_frontend/features/services/screens/service_booking_detail_screen.dart';
import 'package:lifekit_frontend/features/services/screens/store_screen.dart';
import 'package:lifekit_frontend/features/profile/screens/provider_profile_screen.dart';
import 'package:lifekit_frontend/core/services/api_service.dart';
import 'package:lifekit_frontend/core/services/app_cache.dart';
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

  // The Store reads from AppCache first, so tests can hand it listings.
  Map<String, dynamic> storeData() => {
        'categories': [
          {'id': 'c1', 'name': 'Cleaning Services', 'count': 2},
          {'id': 'c2', 'name': 'Language Lessons', 'count': 1},
        ],
        'services': [
          {..._service, 'id': 'a', 'root_category_id': 'c1', 'total_reviews': 4, 'average_rating': 4.5,
            'created_at': '2026-12-01T10:00:00Z', 'profiles': {'id': 'p', 'full_name': 'Nino Beridze'}},
          {..._service, 'id': 'b', 'title': 'Window cleaning', 'root_category_id': 'c1', 'price': 20,
            'service_options': [], 'is_skill_swap_available': false, 'created_at': '2026-12-10T10:00:00Z',
            'profiles': {'id': 'q', 'full_name': 'Giorgi K'}},
          {..._service, 'id': 'c', 'title': 'Georgian for beginners', 'root_category_id': 'c2',
            'pricing_type': 'hourly', 'service_options': [], 'service_categories': {'name': 'Language Lessons'},
            'profiles': {'id': 'r', 'full_name': 'Ana'}},
        ],
      };

  for (final locale in const [Locale('en'), Locale('ka'), Locale('ru')]) {
    testWidgets('store front, filters and sort draw cleanly (${locale.languageCode})', (t) async {
      t.view.physicalSize = const Size(390 * 3, 667 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      AppCache.instance.clear();
      AppCache.instance.set('store_${ApiService.currentLang}', storeData());

      await t.pumpWidget(_app(locale, const StoreScreen()));
      for (var k = 0; k < 10; k++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      final l10n = await AppLocalizations.delegate.load(locale);
      // No photos in the sample, so no Featured carousel (it needs photos).
      expect(find.text(l10n.stFeatured), findsNothing);
      expect(find.text(l10n.stCategories), findsOneWidget);
      await t.drag(find.byType(CustomScrollView), const Offset(0, -2500));
      for (var k = 0; k < 6; k++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      expect(t.takeException(), isNull);

      // Swap mode turns the front into a grid of swappable listings only.
      await t.drag(find.byType(CustomScrollView), const Offset(0, 4000));
      await t.pump(const Duration(milliseconds: 400));
      await t.tap(find.text(l10n.stModeSwap));
      for (var k = 0; k < 6; k++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      expect(find.text(l10n.stResults(2)), findsOneWidget);
      expect(find.text('Window cleaning'), findsNothing);
      expect(t.takeException(), isNull);
      AppCache.instance.clear();
    });

    testWidgets('provider page draws both tabs (${locale.languageCode})', (t) async {
      t.view.physicalSize = const Size(390 * 3, 667 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);

      await t.pumpWidget(_app(
        locale,
        const ProviderProfileScreen(providerId: 'p', providerName: 'Nino Beridze'),
      ));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 600)));
      for (var k = 0; k < 10; k++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      final l10n = await AppLocalizations.delegate.load(locale);
      // Offline: no reviews, so the rating reads "New", never a number.
      expect(find.text(l10n.sdNew), findsWidgets);
      await t.tap(find.text('${l10n.providerTabReviews} · 0'));
      for (var k = 0; k < 6; k++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      expect(find.text(l10n.ppNoReviewsTitle), findsOneWidget);
      expect(t.takeException(), isNull);
    });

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

    testWidgets('options ticked on the service page arrive in the booking (${locale.languageCode})', (t) async {
      t.view.physicalSize = const Size(390 * 3, 844 * 3);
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
      expect(find.text(l10n.sdStartingAt), findsOneWidget);

      for (final name in ['Studio flat', 'Windows']) {
        // Middle of the screen, clear of the top bar and the Book Now bar.
        await Scrollable.ensureVisible(t.element(find.text(name)), alignment: 0.5);
        await t.pump(const Duration(milliseconds: 400));
        await t.tap(find.text(name));
        await t.pump(const Duration(milliseconds: 400));
      }
      // 40 + 15, the same sum the booking page shows.
      expect(find.text(l10n.bkSelectedCount(2)), findsOneWidget);
      expect(find.textContaining('55'), findsOneWidget);
      expect(t.takeException(), isNull);

      await t.tap(find.text(l10n.providerBookNow));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 800)));
      for (var k = 0; k < 10; k++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      final page = t.widget<BookServiceScreen>(find.byType(BookServiceScreen));
      expect(page.initialOptions, {'Studio flat', 'Windows'});
      expect(find.text(l10n.bkSelectedCount(2)), findsWidgets);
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
