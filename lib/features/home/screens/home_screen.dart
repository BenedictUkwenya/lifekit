import 'dart:convert';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lifekit_frontend/core/widgets/chunky.dart';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/services/push_service.dart';
import '../../../core/utils/error_handler.dart';
import '../../../core/widgets/app_toast.dart';
import 'event_detail_screen.dart';
import '../daily_plan.dart';
import '../widgets/daily_plan_card.dart';
import 'package:flutter/services.dart';
import '../../../core/services/country_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/notification_center.dart';
import '../../../core/services/app_cache.dart';
import '../../../core/services/deep_links.dart';
import '../../../core/widgets/lifekit_loader.dart';
import '../../../core/providers/cart_provider.dart';

import '../../services/screens/services_list_screen.dart';
import '../../services/screens/store_screen.dart';
import '../../services/screens/categories_screen.dart';
import '../../provider/screens/provider_onboarding_intro_screen.dart';
import '../../provider/screens/my_services_list_screen.dart';
import '../../provider/screens/provider_dashboard_screen.dart';
import 'feeds_screen.dart';
import 'chats_list_screen.dart';
import 'notifications_screen.dart';
import '../../profile/screens/profile_screen.dart';
import 'search_results_screen.dart';
import '../../places/screens/places_list_screen.dart';
import '../../places/screens/place_detail_screen.dart';
import '../../places/widgets/place_widgets.dart';
import '../../../core/services/app_location.dart';
import '../../services/screens/service_booking_detail_screen.dart';
import '../../bookings/screens/bookings_screen.dart';
import '../../bookings/screens/cart_screen.dart';
import '../../groups/screens/group_detail_screen.dart';
import '../../groups/screens/communities_screen.dart';
import 'ai_assistant_screen.dart';
import '../../../core/widgets/service_action_sheet.dart';
import '../../services/screens/skill_swap_screens.dart'
    show SkillSwapBottomSheet;
import '../../../l10n/app_localizations.dart';
import '../../../core/utils/dates.dart';
import 'package:lifekit_frontend/core/widgets/nationality.dart';
import '../../profile/screens/provider_profile_screen.dart';
import '../widgets/home_alive.dart';
import '../../../core/utils/category_icons.dart';
import '../../../core/widgets/service_cover.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();

  Map<String, dynamic>? userProfile;
  List<dynamic> offers = [];
  List<dynamic> categories = [];
  List<String> recentSearches = [];
  List<dynamic> popularServices = [];

  // Home "pulse": photo slides, stories, recent activity (GET /home/pulse).
  List<Map<String, dynamic>> _heroSlides = [];
  List<Map<String, dynamic>> _stories = [];
  List<Map<String, dynamic>> _activity = [];
  List<dynamic> nearbyPlaces = [];
  List<dynamic> homeGroups = [];
  bool isLoading = true;

  int _currentNavIndex = 0;
  int _currentBannerIndex = 0;

  // Places category on Home (server category key)
  String _placeCat = 'all';
  final Map<String, List<dynamic>> _placesByCat = {};
  String? _placesCity; // shown as "Discover <city>"
  bool _placesLoading = false;

  // Country flag (resolved from IP, defaults to Georgia)
  String _countryCode = 'GE';

  // Badge counts & Indicators
  // Badge counts live in NotificationCenter (updated in real time).
  int get unreadNotifications => NotificationCenter.instance.unreadNotifications;
  int get unreadChats => NotificationCenter.instance.unreadChats;
  int get activeBookingsCount => NotificationCenter.instance.activeBookings;
  // True only when someone else posted since the user last opened Feeds.
  bool hasNewFeeds = false;

  // Nearest upcoming confirmed booking (for home banner)
  Map<String, dynamic>? _nearestBooking;

  // AI Discovery recommendations
  List<dynamic> aiRecommendations = [];

  // AI Success Task

  // Draggable AI button position (right/bottom offsets from screen edge)
  double _aiButtonRight = 16;
  double? _aiButtonBottom; // null = default spot just above the nav bar
  bool _aiDragging = false;
  static const double _aiSize = 64;

  // AI speech bubble
  String? _aiBubbleMessage;
  bool _showAiBubble = false;

  // Hardcoded fallback messages for when Gemini API fails
  static const List<String> _fallbackMessages = [
    '💡 Did you know? You can swap skills with other LifeKit users — no money needed!',
    '🌟 Tip: Complete your profile to get 3x more bookings from clients.',
    '🔄 Skill swaps are a great way to get services for free. Try the Swap Board!',
    '📅 Pro tip: Set your availability in your service listing to get booked faster.',
    '🤝 LifeKit connects 1000s of skilled people. Someone near you needs what you offer!',
    '⭐ Fun fact: Providers with 5+ reviews earn 60% more on average.',
    '🚀 Your next client could be searching for you right now. Keep your profile fresh!',
    '💬 Respond to booking requests quickly — fast responses get more 5-star reviews.',
    '🌍 LifeKit works globally. Your skills can earn you income anywhere in the world.',
    '🎯 Set competitive prices — check what similar services charge on the Explore tab.',
    '🏆 Fun fact: The world\'s first marketplace was in Ancient Greece, circa 500 BC!',
    '🧠 Did you know? Learning a new skill for just 20 mins a day makes you an expert in a year.',
    '🌱 Growth tip: Ask satisfied clients to leave a review — it helps more than you think!',
    '⚡ LifeKit AI can help you write the perfect service description. Just ask me!',
    '🎉 Welcome back! The best time to book or offer a service is right now.',
  ];

  @override
  void initState() {
    super.initState();
    // Signed in: ask for push permission (first time) and register this device.
    PushService.instance.registerForUser();
    // Live notifications + shared badge counts for the whole app.
    NotificationCenter.instance.addListener(_onCounts);
    NotificationCenter.instance.start();
    // Invite links (also ones that launched the app before sign-in).
    DeepLinks.instance.pendingGroupId.addListener(_openInvitedGroup);
    WidgetsBinding.instance.addPostFrameCallback((_) => _openInvitedGroup());
    _loadLocalRecents();
    _loadAiPosition();
    _fetchCountryFromIp();
    // SWR: paint from cache immediately, then revalidate in background
    _loadHomeCache().then((_) => _fetchAllData());
    _fetchCounts();
    _checkInactivityNudge();
    // Trigger AI greeting shortly after home loads
    Future.delayed(const Duration(milliseconds: 1200), _triggerAiGreeting);
  }

  // Language the home content was fetched in. Switching language kept
  // English category names on screen until a manual refresh.
  String? _contentLang;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final lang = Localizations.localeOf(context).languageCode;
    if (_contentLang != null && _contentLang != lang) _fetchAllData();
    _contentLang = lang;
  }

  void _openInvitedGroup() {
    if (!mounted || DeepLinks.instance.pendingGroupId.value == null) return;
    final id = DeepLinks.instance.take();
    if (id == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => GroupDetailScreen(groupId: id)),
    );
  }

  @override
  void dispose() {
    DeepLinks.instance.pendingGroupId.removeListener(_openInvitedGroup);
    NotificationCenter.instance.removeListener(_onCounts);
    _searchController.dispose();
    super.dispose();
  }

  /// Discovery only returns an event's id; load the full record to open it.
  Future<void> _openEventById(String id) async {
    try {
      final events = await _apiService.getEvents();
      final event = events.cast<dynamic>().firstWhere(
        (e) => '${e['id']}' == id,
        orElse: () => null,
      );
      if (event == null || !mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => EventDetailScreen(event: event)),
      );
    } catch (e) {
      if (mounted) AppToast.error(context, appErrorMessage(context, e));
    }
  }

  // ── AI Greeting bubble ────────────────────────────────────────────────────
  Future<void> _triggerAiGreeting() async {
    if (!mounted) return;
    // Gracy greets once a day, not on every visit to Home.
    try {
      final prefs = await SharedPreferences.getInstance();
      final today = DateTime.now().toIso8601String().substring(0, 10);
      if (prefs.getString('ai_greeting_day') == today) return;
      await prefs.setString('ai_greeting_day', today);
    } catch (_) {}
    if (!mounted) return;
    String message;
    try {
      // Lightweight endpoint, cached on the device for the day.
      message = (await _apiService.getAiGreeting()).trim();
      if (message.isEmpty) throw Exception('empty');
    } catch (_) {
      // Fallback to a random hardcoded message
      final idx =
          DateTime.now().millisecondsSinceEpoch % _fallbackMessages.length;
      message = _fallbackMessages[idx];
    }
    if (!mounted) return;
    setState(() {
      _aiBubbleMessage = message;
      _showAiBubble = true;
    });
    // Auto-dismiss after 6 seconds
    Future.delayed(const Duration(seconds: 6), () {
      if (mounted) setState(() => _showAiBubble = false);
    });
  }

  void _onCounts() {
    if (mounted) setState(() {});
  }

  Future<void> _fetchCounts() async {
    await NotificationCenter.instance.refreshCounts();
    _checkNewFeeds();
  }

  static const _feedSeenKey = 'feed_last_seen';

  /// Lights the Feeds dot only if another person posted after the user's
  /// last visit to Feeds. First run just records "now" (no fake dot).
  Future<void> _checkNewFeeds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final seenStr = prefs.getString(_feedSeenKey);
      if (seenStr == null) {
        await prefs.setString(_feedSeenKey, DateTime.now().toUtc().toIso8601String());
        return;
      }
      final seen = DateTime.tryParse(seenStr) ?? DateTime.now();
      final results = await Future.wait([_apiService.getFeeds(), _apiService.getCurrentUserId()]);
      final posts = results[0] as List<dynamic>;
      final myId = results[1] as String?;
      final fresh = posts.any((p) {
        if (p is! Map || p['user_id'] == myId) return false;
        final t = DateTime.tryParse('${p['created_at'] ?? ''}');
        return t != null && t.isAfter(seen);
      });
      if (mounted && _currentNavIndex != 2 && fresh != hasNewFeeds) {
        setState(() => hasNewFeeds = fresh);
      }
    } catch (_) {}
  }

  Future<void> _markFeedsSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_feedSeenKey, DateTime.now().toUtc().toIso8601String());
    } catch (_) {}
  }

  Future<void> _loadLocalRecents() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      recentSearches = prefs.getStringList('recent_searches') ?? [];
    });
  }


  /// Shows a bottom-sheet AI nudge when the user hasn't opened the app in 3+
  /// days and is registered as a service provider.
  Future<void> _checkInactivityNudge() async {
    final prefs = await SharedPreferences.getInstance();
    final lastSeenStr = prefs.getString('last_app_open');
    final today = DateTime.now();
    final todayKey = today.toIso8601String().substring(0, 10);

    // Always update the last-seen timestamp
    await prefs.setString('last_app_open', today.toIso8601String());

    if (lastSeenStr == null) return; // First ever open — no nudge

    final lastSeen = DateTime.tryParse(lastSeenStr);
    if (lastSeen == null) return;

    final daysSinceLastOpen = today.difference(lastSeen).inDays;
    if (daysSinceLastOpen < 3) return; // Not inactive enough

    // Only nudge service providers
    final isProvider = userProfile?['is_service_provider'] == true;
    if (!isProvider) {
      // Wait for profile to load if it hasn't yet
      await Future.delayed(const Duration(seconds: 2));
      if (!(userProfile?['is_service_provider'] == true)) return;
    }

    // Don't nudge more than once per day
    final lastNudgeDate = prefs.getString('last_inactivity_nudge_date');
    if (lastNudgeDate == todayKey) return;
    await prefs.setString('last_inactivity_nudge_date', todayKey);

    if (!mounted) return;
    // Slight delay so the home screen finishes building first
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    _showAiNudgeSheet(daysSinceLastOpen);
  }

  void _showAiNudgeSheet(int daysSince) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(context).padding.bottom + 20,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2B0B14), Color(0xFF6B1F33)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppLocalizations.of(context)!.homeWelcomeBackOpportunities(daysSince),
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              AppLocalizations.of(context).txOurAiHasBeenTrackingDemand,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: Colors.white70,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          'assets/ai/aihalfpic.jpg',
                          width: 80,
                          height: 100,
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ProviderDashboardScreen(),
                      ),
                    );
                  },
                  style: chunky(ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  )),
                  child: Text(
                    AppLocalizations.of(context).txViewAiOpportunityRadar,
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  AppLocalizations.of(context).maybeLater,
                  style: GoogleFonts.poppins(
                    color: Colors.grey.shade600,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }


  Future<void> _saveRecent(String query) async {
    final prefs = await SharedPreferences.getInstance();
    if (!recentSearches.contains(query)) {
      recentSearches.insert(0, query);
      if (recentSearches.length > 6) recentSearches.removeLast();
      await prefs.setStringList('recent_searches', recentSearches);
      if (mounted) setState(() {});
    }
  }

  Future<void> _clearRecent(String term) async {
    final prefs = await SharedPreferences.getInstance();
    recentSearches.remove(term);
    await prefs.setStringList('recent_searches', recentSearches);
    if (mounted) setState(() {});
  }

  Future<void> _clearAllRecents() async {
    final prefs = await SharedPreferences.getInstance();
    recentSearches.clear();
    await prefs.setStringList('recent_searches', recentSearches);
    if (mounted) setState(() {});
  }

  // ── Stale-While-Revalidate cache helpers ─────────────────────────────────

  /// Paints the UI instantly from SharedPreferences cache (if available).
  /// Sets isLoading = false so the user sees content immediately.
  Future<void> _loadHomeCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedProfile = prefs.getString('home_cache_profile');
      final cachedOffers = prefs.getString('home_cache_offers');
      final cachedCats = prefs.getString('home_cache_categories_v2');
      final cachedPop = prefs.getString('home_cache_popular');
      if (cachedProfile == null) return; // no cache yet
      if (!mounted) return;
      setState(() {
        userProfile = Map<String, dynamic>.from(
          jsonDecode(cachedProfile) as Map,
        );
        offers = jsonDecode(cachedOffers ?? '[]') as List;
        categories = jsonDecode(cachedCats ?? '[]') as List;
        popularServices = jsonDecode(cachedPop ?? '[]') as List;
        isLoading = false; // show stale content immediately
      });
    } catch (_) {}
  }

  /// Persists fresh home data to SharedPreferences for the next cold start.
  Future<void> _saveHomeCache({
    required Map<String, dynamic> profile,
    required List offers,
    required List categories,
    required List popular,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('home_cache_profile', jsonEncode(profile));
      await prefs.setString('home_cache_offers', jsonEncode(offers));
      await prefs.setString('home_cache_categories_v2', jsonEncode(categories));
      await prefs.setString('home_cache_popular', jsonEncode(popular));
    } catch (_) {}
  }

  void _onSearch(String query) async {
    if (query.trim().isEmpty) return;
    await _saveRecent(query.trim());
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SearchResultsScreen(query: query.trim()),
      ),
    );
  }

  /// Re-reads the profile (served from cache unless an edit invalidated it).
  Future<void> _refreshProfile() async {
    try {
      final data = await _apiService.getUserProfile();
      final p = data['profile'];
      if (mounted && p is Map<String, dynamic>) setState(() => userProfile = p);
    } catch (_) {
      // Keep the header as it is; the next full refresh will retry.
    }
  }

  /// Pull-to-refresh: content, badges and the header profile together.
  Future<void> _pullRefresh() async {
    HapticFeedback.lightImpact();
    // An explicit pull means "fresh data": skip every cached response.
    AppCache.instance.clear();
    // The spinner only waits for the main feed (capped), so it never hangs
    // on slow extras; places, AI picks, groups and bookings fill in after.
    _fetchCounts();
    _refreshProfile();
    await _fetchAllData().timeout(const Duration(seconds: 8), onTimeout: () {});
  }

  /// Non-blocking: Home works without it, it only adds life.
  Future<void> _fetchPulse() async {
    try {
      final p = await _apiService.getHomePulse();
      List<Map<String, dynamic>> list(String k) =>
          ((p[k] as List?) ?? const []).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
      if (!mounted) return;
      setState(() {
        _heroSlides = list('hero');
        _stories = list('stories');
        _activity = list('activity');
      });
    } catch (_) {}
  }

  void _openHeroSlide(Map<String, dynamic> s) {
    HapticFeedback.selectionClick();
    if (s['type'] == 'event' && s['event'] != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => EventDetailScreen(event: s['event'])));
      return;
    }
    final sId = '${s['id'] ?? ''}';
    final pId = '${s['provider_id'] ?? ''}';
    if (sId.isEmpty || pId.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ServiceBookingDetailScreen(
          serviceId: sId,
          providerId: pId,
          providerName: '${s['provider_name'] ?? ''}',
          providerPic: s['provider_pic']?.toString(),
          serviceTitle: '${s['title'] ?? ''}',
          heroImageUrl: s['image']?.toString(),
        ),
      ),
    );
  }

  void _openStory(Map<String, dynamic> s) {
    if (s['type'] == 'event' && s['event'] != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => EventDetailScreen(event: s['event'])));
      return;
    }
    final id = '${s['id'] ?? ''}';
    if (id.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProviderProfileScreen(
          providerId: id,
          providerName: '${s['name'] ?? ''}',
          providerPic: s['avatar']?.toString(),
        ),
      ),
    );
  }

  Future<void> _fetchAllData() async {
    _fetchPulse();
    try {
      final results = await Future.wait([
        _apiService.getUserProfile(),
        _apiService.getOffers(),
        _apiService.getCategories(withServicesOnly: true),
        _apiService.getPopularServices(),
      ]);

      final profileData = results[0] as Map<String, dynamic>;
      // Only real offers from the admin dashboard are shown. There is no
      // built-in discount, so the old "20% off" placeholder card is gone.
      final offersData = results[1] as List<dynamic>;
      final catsData = results[2] as List<dynamic>;
      final popData = results[3] as List<dynamic>;

      if (mounted) {
        setState(() {
          userProfile = profileData['profile'];
          offers = offersData;
          categories = catsData;
          popularServices = popData;
          isLoading = false;
        });
      }

      // Persist to cache so the next launch is instant (SWR revalidation)
      _saveHomeCache(
        profile: profileData['profile'] as Map<String, dynamic>,
        offers: offersData,
        categories: catsData,
        popular: popData,
      );

      // Extras load side by side in the background, not one after another.
      _fetchExtras();
    } catch (_) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  /// Non-critical sections. Each fails quietly and fills in when ready.
  void _fetchExtras() {
    () async {
      try {
        final loc = await AppLocation.current();
        final placesData = await _apiService.getNearbyPlaces(loc.lat, loc.lng, category: _placeCat);
        _placesByCat[_placeCat] = placesData;
        if (mounted) {
          setState(() {
            nearbyPlaces = placesData;
            _placesCity = _cityOf(placesData) ?? loc.city ?? _placesCity;
          });
        }
      } catch (_) {}
    }();

    () async {
      try {
        final discoveryData = await _apiService.getAiDiscovery();
        final recs = discoveryData['recommendations'] as List<dynamic>? ?? [];
        if (mounted) setState(() => aiRecommendations = recs);
      } catch (_) {}
    }();

    () async {
      try {
        final groupsData = await _apiService.getGroups();
        if (mounted) setState(() => homeGroups = groupsData);
      } catch (_) {}
    }();

    // Nearest confirmed booking for the proactive banner.
    () async {
      try {
        final bookings = await _apiService.getClientBookings();
        final now = DateTime.now();
        final upcoming = bookings.where((b) {
          if (b['status'] != 'confirmed') return false;
          final t = DateTime.tryParse(b['scheduled_time'] ?? '');
          return t != null &&
              t.isAfter(now.subtract(const Duration(minutes: 30)));
        }).toList();
        upcoming.sort(
          (a, b) => parseApiDate(
            a['scheduled_time'],
          ).compareTo(parseApiDate(b['scheduled_time'])),
        );
        if (mounted) {
          setState(
            () => _nearestBooking = upcoming.isNotEmpty ? upcoming.first : null,
          );
        }
      } catch (_) {}
    }();
  }

  // ── Local Flag Helpers ────────────────────

  // Flag of the country the user is in right now (IP lookup with fallbacks).
  Future<void> _fetchCountryFromIp() async {
    final cached = await CountryService.cached();
    if (mounted) setState(() => _countryCode = cached);
    final code = await CountryService.current();
    if (mounted && code != _countryCode) setState(() => _countryCode = code);
  }

  // Returns the resolved country code
  String _getLocalCountryCode() => _countryCode;

  // ── Safe Image Helper ──────────────────────
  // Handles cases where Supabase saves the image as a nested list [["url"]]
  String _getSafeImage(
    dynamic item, {
    String fallback = 'https://via.placeholder.com/400',
  }) {
    var rawImages = item['image_urls'];
    if (rawImages != null && rawImages is List && rawImages.isNotEmpty) {
      var first = rawImages[0];
      if (first is String && first.startsWith('http')) return first;
      if (first is List && first.isNotEmpty) {
        var nested = first[0];
        if (nested is String && nested.startsWith('http')) return nested;
      }
    }
    return fallback;
  }

  // ── Category helpers ──────────────────────
  // ════════════════════════════════════════════
  // BUILD
  // ════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      _buildHomeContent(),
      const ServicesListScreen(),
      const FeedsScreen(section: FeedsSection.feed),
      const FeedsScreen(section: FeedsSection.community),
      const ChatsListScreen(),
      ProfileScreen(key: const ValueKey('profile')),
    ];

    return Scaffold(
      extendBodyBehindAppBar: _currentNavIndex == 0,
      extendBody:
          true, // IMPORTANT: Lets content scroll behind the floating nav bar
      body: Stack(
        children: [
          IndexedStack(index: _currentNavIndex, children: screens),
          // ── AI speech bubble ──────────────────────────────────────────
          if (_currentNavIndex == 0 &&
              _showAiBubble &&
              _aiBubbleMessage != null)
            Positioned(
              right: _aiButtonRight + _aiSize + 8,
              bottom: _aiBottom(context) + 8,
              child: _buildAiBubble(_aiBubbleMessage!),
            ),
          // ── Draggable Alice button — only visible on home tab ──────────
          if (_currentNavIndex == 0)
            AnimatedPositioned(
              duration: _aiDragging ? Duration.zero : const Duration(milliseconds: 380),
              curve: Curves.easeOutBack,
              right: _aiButtonRight,
              bottom: _aiBottom(context),
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  if (_showAiBubble) setState(() => _showAiBubble = false);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AIAssistantScreen()),
                  );
                },
                onPanStart: (_) => setState(() {
                  _aiDragging = true;
                  _showAiBubble = false;
                }),
                onPanUpdate: (details) {
                  final size = MediaQuery.of(context).size;
                  setState(() {
                    _aiButtonRight = (_aiButtonRight - details.delta.dx)
                        .clamp(8.0, size.width - _aiSize - 8);
                    _aiButtonBottom = (_aiBottom(context) - details.delta.dy)
                        .clamp(_aiMinBottom(context), _aiMaxBottom(context));
                  });
                },
                onPanEnd: (_) {
                  // Snap to the nearest side edge.
                  final size = MediaQuery.of(context).size;
                  final centerX = size.width - _aiButtonRight - _aiSize / 2;
                  HapticFeedback.selectionClick();
                  setState(() {
                    _aiDragging = false;
                    _aiButtonRight = centerX < size.width / 2 ? size.width - _aiSize - 16 : 16.0;
                  });
                  _saveAiPosition();
                },
                child: _AliceOrb(size: _aiSize, lifted: _aiDragging),
              ),
            ),
        ],
      ),
      bottomNavigationBar: _buildModernBottomNav(),
    );
  }

  /// Lowest Alice may sit: clear of the floating nav bar and home indicator.
  double _aiMinBottom(BuildContext context) =>
      MediaQuery.of(context).padding.bottom + 16 + 66 + 14;

  /// Highest: below the header/search area.
  double _aiMaxBottom(BuildContext context) {
    final mq = MediaQuery.of(context);
    return mq.size.height - mq.padding.top - 140 - _aiSize;
  }

  double _aiBottom(BuildContext context) {
    final min = _aiMinBottom(context);
    final max = _aiMaxBottom(context);
    return (_aiButtonBottom ?? min).clamp(min, max < min ? min : max);
  }

  Future<void> _loadAiPosition() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final r = prefs.getDouble('alice_right');
      final b = prefs.getDouble('alice_bottom');
      if (mounted && (r != null || b != null)) {
        setState(() {
          if (r != null) _aiButtonRight = r;
          _aiButtonBottom = b;
        });
      }
    } catch (_) {}
  }

  Future<void> _saveAiPosition() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('alice_right', _aiButtonRight);
      if (_aiButtonBottom != null) await prefs.setDouble('alice_bottom', _aiButtonBottom!);
    } catch (_) {}
  }

  // ── AI speech bubble widget ───────────────────────────────────────────────
  Widget _buildAiBubble(String message) {
    return Pressable(
      onTap: () => setState(() => _showAiBubble = false),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 220),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF2B0B14),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
              bottomLeft: Radius.circular(16),
              bottomRight: Radius.circular(4),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.25),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Text(
            message,
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ),
      ),
    );
  }

  // ── Notification popup widget ─────────────────────────────────────────────

  // ── FLOATING MODERN BOTTOM NAV ────────────────────────────
  Widget _buildModernBottomNav() {
    final l10n = AppLocalizations.of(context)!;
    final items = [
      _NavItem(
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: l10n.homeTabDiscover,
      ),
      _NavItem(
        icon: Icons.explore_outlined,
        activeIcon: Icons.explore,
        label: l10n.explore,
      ),
      _NavItem(
        icon: Icons.grid_view_outlined,
        activeIcon: Icons.grid_view_rounded,
        label: l10n.homeTabFeed,
        showDot: hasNewFeeds,
      ), // <-- Feeds Dot
      _NavItem(
        icon: Icons.groups_outlined,
        activeIcon: Icons.groups_rounded,
        label: l10n.communities,
      ),
      _NavItem(
        icon: Icons.chat_bubble_outline,
        activeIcon: Icons.chat_bubble_rounded,
        label: l10n.navChats,
        badge: unreadChats,
      ),
      _NavItem(
        icon: Icons.person_outline,
        activeIcon: Icons.person_rounded,
        label: l10n.homeTabProfile,
      ),
    ];

    return SafeArea(
      child: Container(
        margin: const EdgeInsets.only(left: 14, right: 14, bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.9), // Slightly transparent
          borderRadius: BorderRadius.circular(35),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(35),
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: 10,
              sigmaY: 10,
            ), // Glassmorphism effect
            child: SizedBox(
              height: 70,
              child: Row(
                children: items.asMap().entries.map((entry) {
                  final i = entry.key;
                  final item = entry.value;
                  final active = _currentNavIndex == i;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () {
                        if (_currentNavIndex != i) HapticFeedback.selectionClick();
                        setState(() {
                          _currentNavIndex = i;
                          if (i == 2) {
                            hasNewFeeds = false; // Clear feeds dot when clicked
                            _markFeedsSeen();
                          }
                        });
                        _fetchCounts();
                        // Home stays alive in the IndexedStack, so a photo or
                        // name changed on Profile never reached the header.
                        if (i == 0) _refreshProfile();
                        // Re-trigger AI greeting every time user returns to home
                        if (i == 0) {
                          Future.delayed(
                            const Duration(milliseconds: 600),
                            _triggerAiGreeting,
                          );
                        }
                      },
                      behavior: HitTestBehavior.opaque,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOutBack,
                        margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 7),
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.primary.withValues(alpha: 0.09)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                active
                                    ? Icon(item.activeIcon, color: AppColors.primary, size: 26)
                                        .animate(key: ValueKey('nav-on-$i'))
                                        .moveY(begin: 7, end: 0, duration: 650.ms, curve: Curves.elasticOut)
                                        .scale(begin: const Offset(0.7, 0.7), end: const Offset(1, 1), duration: 650.ms, curve: Curves.elasticOut)
                                    : Icon(item.icon, color: Colors.grey[400], size: 24),
                                if (item.badge != null && item.badge! > 0)
                                  Positioned(
                                    right: -6,
                                    top: -4,
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: const BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Text(
                                        '${item.badge}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 8,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    )
                                        .animate(key: ValueKey('badge-$i-${item.badge}'))
                                        .scale(begin: const Offset(0.2, 0.2), end: const Offset(1, 1), duration: 600.ms, curve: Curves.elasticOut),
                                  ),
                                if (item.showDot && !active)
                                  Positioned(
                                    right: 0,
                                    top: -2,
                                    child: Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            if (active)
                              Text(
                                item.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: GoogleFonts.poppins(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Home Content ──────────────────────────
  Widget _buildHomeContent() {
    return Stack(
      children: [
        // Background
        Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage('assets/images/home_bg.png'),
              fit: BoxFit.cover,
            ),
          ),
        ),
        isLoading
            ? const Center(child: LifeKitLoader())
            : SafeArea(
                child: RefreshIndicator(
                  onRefresh: _pullRefresh,
                  color: AppColors.primary,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    // Increased bottom padding to prevent content from hiding behind the floating nav bar
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 100),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeader().fadeSlideIn(index: 0),
                        const SizedBox(height: 22),
                        _buildSearchBar().fadeSlideIn(index: 1),
                        // Stories: faces of Helpers and events.
                        if (_stories.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          HomeStories(stories: _stories, onAction: _openStory).fadeSlideIn(index: 2),
                        ],
                        const SizedBox(height: 16),
                        _buildQuickActionBar().fadeSlideIn(index: 2),
                        // What's happening on LifeKit right now.
                        if (_activity.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          ActivityTicker(items: _activity).fadeSlideIn(index: 3),
                        ],
                        if (_nearestBooking != null) ...[
                          const SizedBox(height: 14),
                          _buildUpcomingBanner().fadeSlideIn(index: 3),
                        ],
                        // Photo hero: slow zoom + crossfade.
                        if (_heroSlides.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          HomeHero(slides: _heroSlides, onTap: _openHeroSlide).fadeSlideIn(index: 4),
                        ],
                        const SizedBox(height: 22),

                        // AI Success Task
                        if (DailyPlan.fromProfile(userProfile) != null) ...[
                          DailyPlanCard(
                            profile: userProfile,
                            onPlanUpdated: (plan) => setState(() {
                              userProfile = {
                                ...?userProfile,
                                'onboarding_plan': plan,
                              };
                            }),
                          ).fadeSlideIn(index: 4),
                          const SizedBox(height: 20),
                        ],

                        // AI Recommendations
                        if (aiRecommendations.isNotEmpty) ...[
                          _buildAiRecommendations().fadeSlideIn(index: 5),
                          const SizedBox(height: 28),
                        ],

                        // Offers
                        if (offers.isNotEmpty) ...[
                          _buildOffersCard().fadeSlideIn(index: 6),
                          const SizedBox(height: 28),
                        ],

                        // The Store: everything bookable or swappable.
                        const StoreBanner().fadeSlideIn(index: 6),
                        const SizedBox(height: 28),

                        // Services
                        _buildSectionHeader(
                          AppLocalizations.of(context)!.servicesTitle,
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const CategoriesScreen(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        _buildServicesRow().fadeSlideIn(index: 7),
                        const SizedBox(height: 28),


                        // Communities
                        if (homeGroups.isNotEmpty) ...[
                          _buildCommunitiesSection().fadeSlideIn(index: 9),
                          const SizedBox(height: 28),
                        ],

                        // Popular services
                        _buildPopularServices().fadeSlideIn(index: 10),
                        const SizedBox(height: 28),

                        // Popular Providers: people, not listings
                        if (_popularProviders.isNotEmpty) ...[
                          _buildPopularProviders().fadeSlideIn(index: 10),
                          const SizedBox(height: 28),
                        ],

                        // Recent Searches
                        if (recentSearches.isNotEmpty) ...[
                          _buildRecentSearchesHeader().fadeSlideIn(index: 11),
                          const SizedBox(height: 14),
                          _buildRecentSearchCards().fadeSlideIn(index: 12),
                          const SizedBox(height: 28),
                        ],

                        // Places
                        _buildPlacesHeader().fadeSlideIn(index: 13),
                        const SizedBox(height: 14),
                        _buildPlaceFilterChips().fadeSlideIn(index: 13),
                        const SizedBox(height: 14),
                        _buildPlacesList().fadeSlideIn(index: 14),
                      ],
                    ),
                  ),
                ),
              ),
      ],
    );
  }

  // ── Upcoming Banner Helpers ───────────────────────────────────────────────


  /// Next booking with a live countdown (localised; the old labels were English only).
  Widget _buildUpcomingBanner() {
    if (_nearestBooking == null) return const SizedBox.shrink();
    final scheduledTime = DateTime.tryParse('${_nearestBooking!['scheduled_time'] ?? ''}')?.toLocal();
    if (scheduledTime == null || !NextBookingCard.shows(scheduledTime)) return const SizedBox.shrink();
    final title = '${_nearestBooking!['services']?['title'] ?? ''}'.trim();
    return NextBookingCard(
      when: scheduledTime,
      title: title.isEmpty ? AppLocalizations.of(context)!.myBookings : title,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const BookingsScreen()),
      ),
    );
  }

  // ── Header ────────────────────────────────
  Widget _buildHeader() {
    final name = userProfile?['full_name'] ?? 'User';
    final firstName = name.split(' ')[0];
    final profilePic = userProfile?['profile_picture_url'];

    return Row(
      children: [
        Pressable(
          onTap: () => setState(() => _currentNavIndex = 5),
          child: CircleAvatar(
            radius: 22,
            backgroundColor: Colors.grey[300],
            backgroundImage: profilePic != null
                ? CachedNetworkImageProvider(profilePic)
                : const AssetImage('assets/images/onboarding1.png')
                      as ImageProvider,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // "Good morning / afternoon / evening, Name" + a hand that waves.
              Row(
                children: [
                  Flexible(
                    child: Text(
                      timeGreeting(AppLocalizations.of(context)!, firstName),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const WavingHand(size: 17),
                ],
              ),
              Text(
                AppLocalizations.of(context)!.homeWelcomeTagline,
                style: GoogleFonts.poppins(fontSize: 11, color: Colors.black54),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Pressable(
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            );
            _fetchCounts();
          },
          child: _CircleIconBtn(
            icon: Icons.notifications_outlined,
            hasBadge: unreadNotifications > 0,
          ),
        ),
        const SizedBox(width: 10),
        // ── Cart shortcut with live badge ──────
        Consumer<CartProvider>(
          builder: (context, cart, _) => Pressable(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CartScreen()),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                _CircleIconBtn(
                  icon: Icons.shopping_cart_outlined,
                  hasBadge: false,
                ),
                if (cart.items.isNotEmpty)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${cart.items.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Search Bar ────────────────────────────
  Widget _buildSearchBar() {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.07),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onSubmitted: _onSearch,
        textInputAction: TextInputAction.search,
        style: GoogleFonts.poppins(fontSize: 14, color: Colors.black87),
        decoration: InputDecoration(
          hintText: l10n.search,
          hintStyle: GoogleFonts.poppins(color: Colors.grey[400], fontSize: 14),
          // Tappable too: not every keyboard shows a search key.
          prefixIcon: IconButton(
            icon: const Icon(Icons.search, color: Colors.black45, size: 20),
            tooltip: l10n.search,
            onPressed: () => _onSearch(_searchController.text),
          ),
          suffixIcon: Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              widthFactor: 1.0,
              child: Text(
                CountryService.flagEmoji(_getLocalCountryCode()),
                style: const TextStyle(fontSize: 22),
              ),
            ),
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 15),
        ),
      ),
    );
  }

  // ── Quick Action Bar ──────────────────────
  Widget _buildQuickActionBar() {
    final l10n = AppLocalizations.of(context)!;
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        children: [
          _buildQuickChip(
            icon: Icons.calendar_today_outlined,
            label: l10n.myBookings,
            badge: activeBookingsCount > 0 ? activeBookingsCount : null,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BookingsScreen()),
            ),
          ),
          const SizedBox(width: 10),
          _buildQuickChip(
            icon: Icons.place_outlined,
            label: l10n.placesTitle,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PlacesListScreen()),
            ),
          ),
          const SizedBox(width: 10),
          // Always reachable, even before joining a group (the Communities
          // section below only shows once someone is in one).
          _buildQuickChip(
            icon: Icons.groups_outlined,
            label: l10n.communities,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CommunitiesScreen()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickChip({
    required IconData icon,
    required String label,
    int? badge,
    required VoidCallback onTap,
  }) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.grey.shade200, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: AppColors.primary),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            // Count pill after the label (it used to sit on the tiny icon).
            if (badge != null && badge > 0) ...[
              const SizedBox(width: 6),
              Container(
                constraints: const BoxConstraints(minWidth: 18),
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badge > 99 ? '99+' : '$badge',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ).popIn(),
            ],
          ],
        ),
      ),
    );
  }

  // ── Offers Card ───────────────────────────
  Widget _buildOffersCard() {
    final offer = offers[_currentBannerIndex % offers.length];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context)!.homeSpecialOfferAwaits(
                        userProfile?['full_name']?.toString().split(' ')[0] ?? 'Hey',
                      ),
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    Text(
                      offer['description'] ?? '',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Pressable(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ServicesListScreen()),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    AppLocalizations.of(context)!.explore,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            offer['title'] ?? '',
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              height: 1.2,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              ...List.generate(
                offers.length,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.only(right: 5),
                  width: _currentBannerIndex == i ? 16 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: _currentBannerIndex == i
                        ? AppColors.primary
                        : Colors.grey[300],
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              children: [
                CarouselSlider(
                  options: CarouselOptions(
                    height: 150,
                    viewportFraction: 1.0,
                    autoPlay: true,
                    autoPlayInterval: const Duration(seconds: 4),
                    onPageChanged: (index, _) =>
                        setState(() => _currentBannerIndex = index),
                  ),
                  items: offers
                      .map(
                        (o) => Pressable(
                          // Make the image tappable!
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ServicesListScreen(),
                            ),
                          ),
                          child: ServiceCover(
                            imageUrl: o['image_url']?.toString(),
                            categoryName: o['title']?.toString(),
                          ),
                        ),
                      )
                      .toList(),
                ),
                Positioned(
                  left: 12,
                  bottom: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.auto_awesome,
                          size: 12,
                          color: Colors.amber,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          AppLocalizations.of(context)!.popular,
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Section Header ────────────────────────
  Widget _buildSectionHeader(String title, VoidCallback? onTap) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
        ),
        if (onTap != null) ...[
          const SizedBox(width: 8),
          Pressable(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: Text(
                AppLocalizations.of(context)!.seeAll,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  // ── Services Row ──────────────────────────
  Widget _buildServicesRow() {
    final l10n = AppLocalizations.of(context)!;
    List<Widget> items = [
      _ServiceItem(
        color: const Color(0xFF7CC48A),
        glyph: CategoryIcons.addGlyph,
        label: l10n.createService,
        onTap: () {
          final isProvider = userProfile?['is_service_provider'] == true;
          if (isProvider) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MyServicesListScreen()),
            );
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ProviderOnboardingIntroScreen(),
              ),
            );
          }
        },
      ),
      ...categories
          .take(4)
          .map(
            (cat) => _ServiceItem(
              color: CategoryIcons.circle(cat['name']),
              glyph: CategoryIcons.path(cat['name']),
              label: cat['name'],
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => StoreScreen(
                    initialCategoryId: '${cat['id']}',
                  ),
                ),
              ),
            ),
          ),
      _ServiceItem(
        color: const Color(0xFFD98A9B),
        glyph: CategoryIcons.gridGlyph,
        label: l10n.homeMoreServices,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CategoriesScreen()),
        ),
      ),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: items
              .map(
                (item) => Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: item,
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  // ── SWAPPABLE BADGE ──────────────────────
  Widget _buildSwappableBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF22C55E), Color(0xFF16A34A)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF22C55E).withOpacity(0.45),
            blurRadius: 8,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🔄', style: TextStyle(fontSize: 9)),
          const SizedBox(width: 3),
          Text(
            AppLocalizations.of(context).badgeSwappable,
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildYourServiceBadge() {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 120),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF6366F1), Color(0xFF4F46E5)],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF6366F1).withOpacity(0.45),
              blurRadius: 8,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.person_rounded, color: Colors.white, size: 10),
            const SizedBox(width: 3),
            Flexible(
              child: Text(
                AppLocalizations.of(context)!.homeYourServiceBadge,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── COMMUNITIES SECTION ───────────────────────────────────────
  Widget _buildCommunitiesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          AppLocalizations.of(context)!.communities,
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CommunitiesScreen()),
          ),
        ),
        const SizedBox(height: 14),
        // Beautiful gradient banner card
        Pressable(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CommunitiesScreen()),
          ),
          child: Container(
            height: 130,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  AppColors.primary,
                  Color(0xFFB74B5C),
                  Color(0xFF6B1225),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Stack(
              children: [
                // Decorative circles
                Positioned(
                  right: -20,
                  top: -20,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.08),
                    ),
                  ),
                ),
                Positioned(
                  right: 30,
                  bottom: -30,
                  child: Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.06),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              AppLocalizations.of(context)!.homeCommunitiesCount(homeGroups.length),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              AppLocalizations.of(context)!.findYourTribe,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                color: Colors.white.withOpacity(0.85),
                                fontSize: 12,
                                height: 1.25,
                              ),
                            ),
                            const SizedBox(height: 10),
                            IntrinsicWidth(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.22),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.35),
                                  ),
                                ),
                                child: Text(
                                  AppLocalizations.of(context)!.homeBrowseAll,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Overlapping avatars
                      SizedBox(
                        width: 78,
                        height: 80,
                        child: Stack(
                          children: [
                            for (int i = 0; i < homeGroups.take(3).length; i++)
                              Positioned(
                                top: i * 22.0,
                                right: i * 8.0,
                                child: Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2,
                                    ),
                                    color: Colors.white.withOpacity(0.2),
                                  ),
                                  child: ClipOval(
                                    child: homeGroups[i]['image_url'] != null
                                        ? CachedNetworkImage(
                                            imageUrl: homeGroups[i]['image_url'],
                                            fit: BoxFit.cover,
                                            fadeInDuration: const Duration(milliseconds: 250),
                                            errorWidget: (_, _, _) =>
                                                const Icon(
                                                  Icons.groups_rounded,
                                                  color: Colors.white,
                                                  size: 22,
                                                ),
                                          )
                                        : const Icon(
                                            Icons.groups_rounded,
                                            color: Colors.white,
                                            size: 22,
                                          ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // Horizontal scrollable community chips
        SizedBox(
          height: 42,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: homeGroups.take(6).length,
            padding: EdgeInsets.zero,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final g = homeGroups[i];
              return Pressable(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CommunitiesScreen()),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primary.withOpacity(0.12),
                        ),
                        child: ClipOval(
                          child: g['image_url'] != null
                              ? CachedNetworkImage(
                                  imageUrl: g['image_url'],
                                  fit: BoxFit.cover,
                                  fadeInDuration: const Duration(milliseconds: 250),
                                  errorWidget: (_, _, _) => const Icon(
                                    Icons.groups_rounded,
                                    color: AppColors.primary,
                                    size: 12,
                                  ),
                                )
                              : const Icon(
                                  Icons.groups_rounded,
                                  color: AppColors.primary,
                                  size: 12,
                                ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        (g['name'] ?? 'Group').toString().length > 14
                            ? '${(g['name'] ?? 'Group').toString().substring(0, 14)}…'
                            : (g['name'] ?? 'Group').toString(),
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ── NEW: POPULAR SERVICES ─────────────────
  // ── NEW: POPULAR SERVICES ─────────────────
  Widget _buildPopularServices() {
    if (popularServices.isEmpty) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(AppLocalizations.of(context)!.popularServices, () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const StoreScreen()),
          );
        }),
        const SizedBox(height: 12),
        // Slides on its own every few seconds so Home feels alive; swiping
        // still works and pauses it.
        SizedBox(
          height: 220,
          child: CarouselSlider.builder(
            itemCount: popularServices.length,
            options: CarouselOptions(
              height: 220,
              viewportFraction: 199 / (MediaQuery.of(context).size.width - 40),
              padEnds: false,
              enableInfiniteScroll: popularServices.length > 2,
              autoPlay: popularServices.length > 2,
              autoPlayInterval: const Duration(seconds: 4),
              autoPlayAnimationDuration: const Duration(milliseconds: 700),
              autoPlayCurve: Curves.easeInOutCubic,
              pauseAutoPlayOnTouch: true,
            ),
            itemBuilder: (_, i, __) {
              final service = popularServices[i];
              final provider = service['profiles'] ?? {};
              final providerName = provider['full_name'] ?? 'Unknown';

              // USE THE NEW SAFE IMAGE HELPER HERE
              final String coverImage = _getSafeImage(service);

              final double avgRating = (service['average_rating'] is int)
                  ? (service['average_rating'] as int).toDouble()
                  : (service['average_rating'] ?? 0.0);
              final price = service['price'] ?? 0;
              final sId = service['id'];
              final pId = service['provider_id'];
              final isOwn =
                  pId != null &&
                  pId.toString() == userProfile?['id']?.toString();

              return Pressable(
                onTap: () {
                  if (isOwn) {
                    AppToast.info(context, AppLocalizations.of(context)!.homeMyServiceBadge);
                    return;
                  }
                  // Safely check IDs before navigating to prevent crashes
                  if (sId == null || pId == null) {
                    AppToast.info(context, AppLocalizations.of(context).msgServiceUnavailable);
                    return;
                  }

                  showServiceActionSheet(
                    context: context,
                    serviceTitle: service['title'] ?? 'Service',
                    providerName: providerName,
                    coverImageUrl: coverImage,
                    isSwappable: service['is_skill_swap_available'] == true,
                    onBook: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ServiceBookingDetailScreen(
                          serviceId: sId,
                          providerId: pId,
                          providerName: providerName,
                          providerPic: provider['profile_picture_url'],
                          heroTag: 'home-pop-$sId',
                          heroImageUrl: coverImage,
                          serviceTitle: service['title'] ?? 'Service',
                        ),
                      ),
                    ),
                    onSwap: () => showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => SkillSwapBottomSheet(
                        initialTargetCategoryId: service['category_id']
                            ?.toString(),
                        initialTargetCategoryName:
                            (service['service_categories']?['name'] ??
                                    service['title'] ??
                                    'Service')
                                .toString(),
                        initialTargetCoverImageUrl: coverImage,
                        initialTargetServiceId: sId,
                        initialTargetProviderId: pId,
                        initialTargetProviderName: providerName,
                        initialTargetServiceTitle:
                            (service['title'] ?? 'Service').toString(),
                        initialTargetProviderPic:
                            provider['profile_picture_url']?.toString(),
                      ),
                    ),
                  );
                },
                child: Opacity(
                  opacity: isOwn ? 0.75 : 1.0,
                  child: Container(
                    width: 185,
                    // Gap between carousel pages (each page is 199 wide).
                    margin: const EdgeInsets.only(right: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Stack(
                          children: [
                            ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(20),
                              ),
                              child: Hero(tag: 'home-pop-$sId', child: ServiceCover(
                                imageUrl: coverImage,
                                categoryName: ServiceCover.categoryOf(service),
                                height: 110,
                              )),
                            ),
                            Positioned(
                              top: 8,
                              left: 8,
                              child: isOwn
                                  ? _buildYourServiceBadge()
                                  : service['is_skill_swap_available'] == true
                                  ? _buildSwappableBadge()
                                  : const SizedBox(),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                service['title'] ?? 'Untitled',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                    providerName,
                                    style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      color: Colors.grey[600],
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  ),
                                  const SizedBox(width: 4),
                                  NationalityFlag(provider['nationality'] as String?, size: 12),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.star,
                                        color: Colors.amber,
                                        size: 14,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        avgRating == 0 ? "New" : "$avgRating",
                                        style: GoogleFonts.poppins(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    "$price ₾",
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ── Recent Searches ───────────────────────
  /// Providers behind the popular services: one entry per person, with up to
  /// three of their service photos for a collage, best rated first.
  List<Map<String, dynamic>> get _popularProviders {
    final byId = <String, Map<String, dynamic>>{};
    for (final s in popularServices) {
      final id = '${s['provider_id'] ?? ''}';
      if (id.isEmpty || id == '${userProfile?['id']}') continue;
      final p = (s['profiles'] is Map) ? s['profiles'] as Map : const {};
      final e = byId.putIfAbsent(id, () => {
            'id': id,
            'name': '${p['full_name'] ?? ''}'.trim(),
            'pic': p['profile_picture_url']?.toString(),
            'nationality': p['nationality'],
            'covers': <Map<String, String?>>[],
            'count': 0,
            'rating': 0.0,
          });
      e['count'] = (e['count'] as int) + 1;
      final r = double.tryParse('${s['average_rating'] ?? 0}') ?? 0;
      if (r > (e['rating'] as double)) e['rating'] = r;
      final covers = e['covers'] as List<Map<String, String?>>;
      if (covers.length < 3) {
        covers.add({'url': _getSafeImage(s, fallback: ''), 'category': ServiceCover.categoryOf(s)});
      }
    }
    final list = byId.values.where((e) => (e['name'] as String).isNotEmpty).toList()
      ..sort((a, b) {
        final r = (b['rating'] as double).compareTo(a['rating'] as double);
        return r != 0 ? r : (b['count'] as int).compareTo(a['count'] as int);
      });
    return list.take(10).toList();
  }

  Widget _buildPopularProviders() {
    final providers = _popularProviders;
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(l10n.popularProviders, null),
        const SizedBox(height: 12),
        SizedBox(
          height: 206,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            clipBehavior: Clip.none,
            itemCount: providers.length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (_, i) => _providerCard(providers[i]).cascadeIn(i),
          ),
        ),
      ],
    );
  }

  Widget _providerCard(Map<String, dynamic> p) {
    final covers = p['covers'] as List<Map<String, String?>>;
    final name = p['name'] as String;
    final pic = p['pic'] as String?;
    final rating = p['rating'] as double;
    final count = p['count'] as int;
    final l10n = AppLocalizations.of(context)!;
    final initials = name.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).take(2).map((w) => w[0].toUpperCase()).join();

    Widget cover(int i, {double? h}) => i < covers.length
        ? ServiceCover(imageUrl: covers[i]['url'], categoryName: covers[i]['category'], height: h)
        : Container(color: const Color(0xFFF6E6EA));

    return Pressable(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ProviderProfileScreen(providerId: p['id'] as String, providerName: name, providerPic: pic),
        ),
      ),
      child: Container(
        width: 168,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Column(
          children: [
            // Collage of their services, avatar overlapping the bottom edge.
            SizedBox(
              height: 96,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
                      child: covers.length <= 1
                          ? cover(0, h: 96)
                          : Row(children: [
                              Expanded(child: cover(0, h: 96)),
                              const SizedBox(width: 2),
                              Expanded(
                                child: Column(children: [
                                  Expanded(child: SizedBox.expand(child: cover(1))),
                                  const SizedBox(height: 2),
                                  Expanded(child: SizedBox.expand(child: cover(2))),
                                ]),
                              ),
                            ]),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: -26,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                        child: CircleAvatar(
                          radius: 25,
                          backgroundColor: CategoryIcons.circle(name),
                          backgroundImage: pic != null && pic.startsWith('http') ? CachedNetworkImageProvider(pic) : null,
                          child: pic != null && pic.startsWith('http')
                              ? null
                              : Text(initials, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 4),
                  NationalityFlag(p['nationality'] as String?, size: 12),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.star_rounded, size: 15, color: Colors.amber),
                const SizedBox(width: 3),
                Text(
                  rating > 0 ? rating.toStringAsFixed(1) : l10n.swapRatingNew,
                  style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
                Text('  ·  ${l10n.homeProviderServices(count)}',
                    style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.grey.shade600)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentSearchesHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          AppLocalizations.of(context).recentSearches,
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Colors.black87,
          ),
        ),
        Pressable(
          onTap: _clearAllRecents,
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.close, size: 14, color: Colors.grey[600]),
          ),
        ),
      ],
    );
  }

  Widget _buildRecentSearchCards() {
    return SizedBox(
      height: 108,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: recentSearches.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final term = recentSearches[i];
          final matchingCat = categories.firstWhere(
            (c) => c['name'].toString().toLowerCase().contains(
              term.toLowerCase().split(' ').first,
            ),
            orElse: () => null,
          );
          final String? catName = matchingCat?['name'];
          final IconData recentIcon =
              catName != null ? CategoryIcons.icon(catName) : Icons.search_rounded;
          final Color recentTint =
              catName != null ? CategoryIcons.tint(catName) : Colors.grey.shade500;

          return Pressable(
            onTap: () => _onSearch(term),
            child: Container(
              width: 150,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: recentTint.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(recentIcon, size: 20, color: recentTint),
                      ),
                      const Spacer(),
                      Pressable(
                        onTap: () => _clearRecent(term),
                        child: Icon(
                          Icons.close,
                          size: 14,
                          color: Colors.grey[400],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    term,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppLocalizations.of(context).txTapToSearch,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: Colors.grey[400],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ── Places category chips ─────────────────
  Future<void> _selectPlaceCat(String key) async {
    setState(() => _placeCat = key);
    if (_placesByCat.containsKey(key)) {
      setState(() => nearbyPlaces = _placesByCat[key]!);
      return;
    }
    setState(() => _placesLoading = true);
    try {
      final loc = await AppLocation.current();
      final places = await _apiService.getNearbyPlaces(loc.lat, loc.lng, category: key);
      _placesByCat[key] = places;
      if (mounted && _placeCat == key) setState(() => nearbyPlaces = places);
    } catch (_) {}
    if (mounted) setState(() => _placesLoading = false);
  }

  /// The city most of these places are in (Google gives it per place).
  String? _cityOf(List<dynamic> places) {
    final counts = <String, int>{};
    for (final p in places) {
      final c = p is Map ? p['city'] : null;
      if (c is String && c.trim().isNotEmpty) counts[c] = (counts[c] ?? 0) + 1;
    }
    if (counts.isEmpty) return null;
    return (counts.entries.toList()..sort((a, b) => b.value - a.value)).first.key;
  }

  /// "Near you" + animated "Discover <city>" title + See all.
  Widget _buildPlacesHeader() {
    final l10n = AppLocalizations.of(context);
    final city = _placesCity;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const PulseDot(color: AppColors.primary, size: 6),
              const SizedBox(width: 2),
              Text(l10n.placesNearYou,
                  style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.grey[600])),
            ]),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 450),
              switchInCurve: Curves.easeOutCubic,
              transitionBuilder: (c, a) => FadeTransition(
                opacity: a,
                child: SlideTransition(
                  position: Tween(begin: const Offset(0, 0.35), end: Offset.zero).animate(a),
                  child: c,
                ),
              ),
              layoutBuilder: (cur, prev) => Stack(alignment: Alignment.centerLeft, children: [...prev, if (cur != null) cur]),
              child: Text(
                city == null ? l10n.placesTitle : l10n.placesDiscoverCity(city),
                key: ValueKey(city),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w700, color: const Color(0xFF1A1A2E)),
              ),
            ),
          ]),
        ),
        const SizedBox(width: 8),
        Pressable(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => PlacesListScreen(initialCategory: _placeCat)),
          ),
          child: Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(17),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8, offset: const Offset(0, 3))],
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(l10n.seeAll,
                  style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
              const SizedBox(width: 4),
              const Icon(Icons.arrow_forward_rounded, size: 15, color: AppColors.primary),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _buildPlaceFilterChips() {
    final l10n = AppLocalizations.of(context);
    final cats = placeCats.take(6).toList();
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: cats.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final c = cats[i];
          final selected = _placeCat == c.key;
          return Pressable(
            onTap: () => _selectPlaceCat(c.key),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 6)],
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(c.icon, size: 15, color: selected ? Colors.white : AppColors.primary),
                const SizedBox(width: 6),
                Text(
                  c.label(l10n),
                  style: GoogleFonts.poppins(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : Colors.black87,
                  ),
                ),
              ]),
            ),
          );
        },
      ),
    );
  }

  // ── AI Success Task Card ─────────────────

  // ── AI Recommendations ────────────────────
  Widget _buildAiRecommendations() {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryBright],
              ).createShader(bounds),
              child: const Icon(
                Icons.auto_awesome,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              l10n.homeAIRecommended,
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1A1A2E),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 150,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: aiRecommendations.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final rec = aiRecommendations[index] as Map<String, dynamic>;
              final type = rec['type'] as String? ?? '';
              final title = rec['title'] as String? ?? '';
              final reason = rec['reason'] as String? ?? '';
              final imageUrl = rec['image_url'] as String? ?? '';
              final id = rec['id'] as String? ?? '';

              return Pressable(
                onTap: () {
                  if (type == 'service' && id.isNotEmpty) {
                    final providerId = rec['provider_id']?.toString() ?? '';
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ServiceBookingDetailScreen(
                          serviceId: id,
                          serviceTitle: title,
                          providerId: providerId,
                        ),
                      ),
                    );
                  } else if (type == 'community' && id.isNotEmpty) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => GroupDetailScreen(groupId: id),
                      ),
                    );
                  } else if (type == 'event' && id.isNotEmpty) {
                    _openEventById(id);
                  }
                },
                child: Container(
                  width: 200,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.07),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (imageUrl.isNotEmpty)
                          CachedNetworkImage(
                            imageUrl: imageUrl,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => Container(
                              color: Colors.grey[200],
                              child: const Icon(
                                Icons.image_not_supported,
                                color: Colors.grey,
                              ),
                            ),
                          )
                        else
                          Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [AppColors.primary, AppColors.primaryBright],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                          ),
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withOpacity(0.75),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withOpacity(0.85),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  // Localized label (the raw API value was English).
                                  (switch (type) {
                                    'service' => AppLocalizations.of(context).recTypeService,
                                    'community' => AppLocalizations.of(context).recTypeCommunity,
                                    'event' => AppLocalizations.of(context).recTypeEvent,
                                    _ => type,
                                  }).toUpperCase(),
                                  style: GoogleFonts.poppins(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                reason,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 10,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ── Places List ───────────────────────────
  Widget _buildPlacesList() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 380),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (c, a) => FadeTransition(
        opacity: a,
        child: SlideTransition(
          position: Tween(begin: const Offset(0.06, 0), end: Offset.zero).animate(a),
          child: c,
        ),
      ),
      child: KeyedSubtree(
        key: ValueKey('$_placeCat|${_placesLoading && nearbyPlaces.isEmpty}|${nearbyPlaces.length}'),
        child: _placesLoading && !_placesByCat.containsKey(_placeCat)
            ? const SizedBox(
                height: 246,
                child: Row(children: [
                  SkeletonBox(width: 180, height: 230, radius: 24),
                  SizedBox(width: 14),
                  Expanded(child: SkeletonBox(height: 230, radius: 24)),
                ]),
              )
            : _buildPlacesRow(),
      ),
    );
  }

  Widget _buildPlacesRow() {
    if (nearbyPlaces.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Center(
          child: Column(
            children: [
              Icon(Icons.place_outlined, size: 40, color: Colors.grey[300]),
              const SizedBox(height: 8),
              Text(
                AppLocalizations.of(context).noPlacesNearby,
                style: GoogleFonts.poppins(
                  color: Colors.grey[400],
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Photos and ratings first (Google), best-known places at the front.
    final displayPlaces = nearbyPlaces.take(10).toList();

    return SizedBox(
      height: 246,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        clipBehavior: Clip.none,
        padding: const EdgeInsets.only(bottom: 16),
        itemCount: displayPlaces.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (_, i) {
          final place = displayPlaces[i];
          final tag = placeHeroTag('home', place);
          return PlacePosterCard(
            place: place,
            width: 180,
            height: 230,
            heroTag: tag,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => PlaceDetailScreen(place: place, heroTag: tag)),
            ),
          ).cascadeIn(i);
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────
// NAV ITEM DATA CLASS
// ─────────────────────────────────────────────
class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int? badge;
  final bool showDot; // <-- NEW
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.badge,
    this.showDot = false, // <-- NEW
  });
}

// ─────────────────────────────────────────────
// CIRCLE ICON BUTTON
// ─────────────────────────────────────────────
class _CircleIconBtn extends StatelessWidget {
  final IconData icon;
  final bool hasBadge;
  const _CircleIconBtn({required this.icon, this.hasBadge = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: Stack(
        children: [
          Center(child: Icon(icon, color: Colors.black87, size: 20)),
          if (hasBadge)
            Positioned(
              right: 9,
              top: 9,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// SERVICE ITEM
// ─────────────────────────────────────────────
class _ServiceItem extends StatelessWidget {
  final Color color;
  final String glyph;
  final String label;
  final VoidCallback onTap;

  const _ServiceItem({
    required this.color,
    required this.glyph,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.35),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: LineGlyph(glyph, size: 26),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: 68,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                height: 1.2,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Alice's floating button: round portrait with a brand gradient ring, a
/// softly breathing glow, and a small sparkle badge so it reads as "the AI".
class _AliceOrb extends StatelessWidget {
  final double size;
  final bool lifted;
  const _AliceOrb({required this.size, this.lifted = false});

  @override
  Widget build(BuildContext context) {
    final orb = AnimatedScale(
      scale: lifted ? 1.12 : 1,
      duration: const Duration(milliseconds: 160),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Breathing glow
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFB0306A).withValues(alpha: 0.45),
                    blurRadius: 18,
                    spreadRadius: 1,
                  ),
                ],
              ),
            )
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .scaleXY(begin: 0.92, end: 1.12, duration: 1600.ms, curve: Curves.easeInOut)
                .fade(begin: 0.55, end: 1),
          ),
          // Gradient ring + portrait
          Container(
            width: size,
            height: size,
            padding: const EdgeInsets.all(3),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF7A1F3D), Color(0xFFE0457B), Color(0xFFF7A35C)],
              ),
            ),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                image: const DecorationImage(
                  image: AssetImage('assets/ai/aihalfpic.jpg'),
                  fit: BoxFit.cover,
                  alignment: Alignment(0, -0.6),
                ),
              ),
            ),
          ),
          // Sparkle badge
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 4, offset: const Offset(0, 1)),
                ],
              ),
              child: const Icon(Icons.auto_awesome_rounded, size: 13, color: Color(0xFFB0306A)),
            )
                .animate(onPlay: (c) => c.repeat())
                .shimmer(delay: 2400.ms, duration: 900.ms, color: const Color(0xFFF7A35C)),
          ),
        ],
      ),
    );
    return Semantics(button: true, label: 'Gracy', child: orb)
        .animate()
        .scale(begin: const Offset(0.4, 0.4), duration: 450.ms, curve: Curves.easeOutBack)
        .fadeIn(duration: 250.ms);
  }
}
