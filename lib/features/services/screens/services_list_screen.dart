import 'dart:convert';
import 'package:lifekit_frontend/core/widgets/app_lottie.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/skeleton.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// --- CORE IMPORTS ---
import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/app_cache.dart';
import '../../../core/services/country_service.dart';
import '../../../core/providers/cart_provider.dart';

import 'skill_swap_dashboard_screen.dart';
import '../../home/screens/search_results_screen.dart';
import '../../home/screens/notifications_screen.dart';
import '../../profile/screens/provider_profile_screen.dart';
import 'store_screen.dart';
import 'categories_screen.dart';
import '../../bookings/screens/cart_screen.dart';
import '../../../l10n/app_localizations.dart';
import 'package:lifekit_frontend/core/widgets/nationality.dart';
import '../../../core/utils/category_icons.dart';
import '../../../core/widgets/lk_ui.dart';
import '../../places/screens/places_list_screen.dart';
import '../../places/screens/place_detail_screen.dart';
import '../../places/widgets/place_widgets.dart';
import '../../../core/services/app_location.dart';

class ServicesListScreen extends StatefulWidget {
  const ServicesListScreen({super.key});

  @override
  State<ServicesListScreen> createState() => _ServicesListScreenState();
}

class _ServicesListScreenState extends State<ServicesListScreen>
    with SingleTickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _swapExpanded = true;

  List<dynamic> categories = [];
  List<dynamic> featuredProviders = [];
  List<dynamic> allServices = [];
  bool isLoading = true;

  String _countryCode = 'GE';
  int _unreadNotifications = 0;
  String? _currentUserId;

  // Discover Tbilisi (Google places: top rated near the city centre)
  List<dynamic> _discoverPlaces = [];
  String? _discoverCity;

  @override
  void initState() {
    super.initState();
    // The Skill Swap button folds to a round icon while scrolling down.
    _scrollController.addListener(() {
      final pos = _scrollController.position;
      final expand = pos.pixels < 40 || pos.userScrollDirection == ScrollDirection.forward;
      if (expand != _swapExpanded && pos.userScrollDirection != ScrollDirection.idle) {
        setState(() => _swapExpanded = expand);
      }
    });
    _loadFlag();
    // SWR: paint from cache immediately, then revalidate in background
    _loadExploreCache().then((_) => _fetchExploreData());
    _fetchUserExtras();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchUserExtras() async {
    try {
      final results = await Future.wait([
        _apiService.getUserProfile(),
        _apiService.getUnreadCounts(),
      ]);
      final Map<String, dynamic> profileData = results[0];
      final Map<String, dynamic> countsData = results[1];
      if (mounted) {
        setState(() {
          _unreadNotifications = countsData['notifications'] ?? 0;
          _currentUserId = profileData['profile']?['id']?.toString();
        });
      }

      // Non-critical: Discover Tbilisi row
      try {
        // The user's own city (GPS if already allowed, else their connection).
        final loc = await AppLocation.current();
        final r = await _apiService.getPlacesDiscover(loc.lat, loc.lng);
        final rows = (r['collections'] as List).cast<Map>();
        final top = rows.firstWhere((c) => c['key'] == 'top_rated', orElse: () => const {});
        if (mounted) {
          setState(() {
            _discoverPlaces = (top['places'] as List?) ?? [];
            _discoverCity = (r['area'] as Map?)?['city'] as String? ?? loc.city;
          });
        }
      } catch (_) {}
    } catch (_) {}
  }

  /// Profiles store either a two-letter code or a country name ("Georgia").
  /// Unknown values fall back to Georgia, where LifeKit launches.
  // Flag of the country the user is in right now, not their profile country.
  Future<void> _loadFlag() async {
    final cached = await CountryService.cached();
    if (mounted) setState(() => _countryCode = cached.toUpperCase());
    final code = await CountryService.current();
    if (mounted) setState(() => _countryCode = code.toUpperCase());
  }

  // ── SWR cache helpers ─────────────────────────────────────────────────────

  Future<void> _loadExploreCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('explore_cache');
      if (raw == null || !mounted) return;
      final data = jsonDecode(raw) as Map;
      CategoryIcons.learn(data);
      setState(() {
        categories = List<dynamic>.from(data['categories'] ?? []);
        featuredProviders = List<dynamic>.from(
          data['featured_providers'] ?? [],
        );
        allServices = List<dynamic>.from(data['all_services'] ?? []);
        isLoading = false; // show stale content immediately
      });
    } catch (_) {}
  }

  Future<void> _saveExploreCache(Map data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('explore_cache', jsonEncode(data));
    } catch (_) {}
  }

  Future<void> _fetchExploreData() async {
    try {
      final data = await _apiService.getExplore();
      if (mounted) {
        setState(() {
          categories = List<dynamic>.from(data['categories'] ?? []);
          featuredProviders = List<dynamic>.from(
            data['featured_providers'] ?? [],
          );
          allServices = List<dynamic>.from(data['all_services'] ?? []);
          isLoading = false;
        });
      }
      // Persist fresh data for the next cold start
      _saveExploreCache(data as Map);
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  // --- HELPER: Get Image for Category ---
  // --- HELPER: Get Background Color ---
  // --- ACTION: Search ---
  void _onSearch(String query) {
    if (query.trim().isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => SearchResultsScreen(query: query)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cityLabel = _countryCode == 'GE' ? l10n.exploreCityTbilisi : _countryCode;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(children: [
        LkBackground(
        child: RefreshIndicator(
          color: AppColors.primary,
          edgeOffset: MediaQuery.of(context).padding.top,
          onRefresh: () {
            AppCache.instance.clear(); // a pull means fresh data
            return _fetchExploreData();
          },
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              // ── Title row: Explore + bell + cart ──────────────────
              SliverToBoxAdapter(
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(l10n.explore, maxLines: 1, style: Lk.title()),
                          ),
                        ),
                        const SizedBox(width: 10),
                        LkRoundButton(
                          glyph: Lk.gBell,
                          tooltip: l10n.notificationsTitle,
                          dot: _unreadNotifications > 0,
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const NotificationsScreen(),
                              ),
                            );
                            _fetchUserExtras();
                          },
                        ),
                        const SizedBox(width: 10),
                        Consumer<CartProvider>(
                          builder: (context, cart, _) => LkRoundButton(
                            glyph: Lk.gCart,
                            badge: cart.items.length,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const CartScreen()),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ).fadeSlideIn(index: 0),
              ),
              // ── Search pill with the city ─────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                  child: Container(
                    height: 54,
                    padding: const EdgeInsets.only(left: 18, right: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: Lk.shadow(1.1),
                    ),
                    child: Row(
                      children: [
                        const LineGlyph(Lk.gSearch, size: 21, color: Color(0xFF555555), stroke: 2),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            onSubmitted: _onSearch,
                            textInputAction: TextInputAction.search,
                            style: GoogleFonts.poppins(fontSize: 14, color: Lk.ink),
                            decoration: InputDecoration(
                              isCollapsed: true,
                              hintText: l10n.searchServicesProviders,
                              hintStyle: GoogleFonts.poppins(
                                color: Colors.grey[500],
                                fontSize: 13.5,
                              ),
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                        Container(
                          height: 38,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: Lk.blush,
                            borderRadius: BorderRadius.circular(19),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const LineGlyph(Lk.gPin, size: 14, color: AppColors.primary, stroke: 2.2),
                              const SizedBox(width: 4),
                              Text(
                                cityLabel,
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ).fadeSlideIn(index: 1),
              ),
              // ── Quick pills: Skill Swap + all categories ──────────
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 64,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
                    clipBehavior: Clip.none,
                    children: [
                      LkPill(
                        label: l10n.txAllCategories,
                        glyph: Lk.gGrid,
                        selected: true,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const CategoriesScreen()),
                        ),
                      ),
                    ],
                  ),
                ).fadeSlideIn(index: 2),
              ),
              SliverToBoxAdapter(
                child: const Padding(
                  padding: EdgeInsets.fromLTRB(20, 18, 20, 0),
                  child: StoreBanner(),
                ).fadeSlideIn(index: 3),
              ),
              if (isLoading)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: SizedBox(height: 600, child: SkeletonList(count: 5)),
                )
              else ...[
                if (_discoverPlaces.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 22),
                      child: PlaceCarousel(
                        title: _discoverCity != null
                            ? l10n.placesDiscoverCity(_discoverCity!)
                            : l10n.placesDiscoverTitle,
                        places: _discoverPlaces,
                        heroPrefix: 'explore',
                        cardWidth: 190,
                        cardHeight: 240,
                        actionLabel: l10n.seeAll,
                        onAction: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const PlacesListScreen()),
                        ),
                        onOpen: (p, tag) => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => PlaceDetailScreen(place: p, heroTag: tag)),
                        ),
                      ),
                    ),
                  ),
                // ── Categories card ───────────────────────────────
                if (categories.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LkSectionHeader(
                            title: l10n.exploreBrowseCategories,
                            actionLabel: l10n.seeAll,
                            onAction: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const StoreScreen()),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.fromLTRB(8, 18, 8, 12),
                            decoration: Lk.card(radius: 28),
                            child: LayoutBuilder(
                              builder: (context, box) {
                                final w = box.maxWidth / 4;
                                return Wrap(
                                  runSpacing: 14,
                                  children: [
                                    for (final (i, c) in categories.take(8).indexed)
                                      SizedBox(
                                        width: w,
                                        child: _buildCategoryChip(c).cascadeIn(i),
                                      ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                // ── Featured helpers ──────────────────────────────
                if (featuredProviders.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 26),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: LkSectionHeader(title: l10n.exploreFeaturedProfessionals),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 104,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              clipBehavior: Clip.none,
                              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                              itemCount: featuredProviders.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 12),
                              itemBuilder: (context, index) =>
                                  _buildFeaturedProviderCard(featuredProviders[index])
                                      .fadeSlideIn(index: index, dy: 0.15)
                                      .cascadeIn(index),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                // Every service lives in the Marketplace (banner above),
                // so Explore no longer ends in an endless list.
                const SliverToBoxAdapter(child: SizedBox(height: 170)),
              ],
            ],
          ),
        ),
      ),
        // Skill Swap: floating bottom right, clear of the bottom bar.
        Positioned(
          right: 16,
          bottom: MediaQuery.of(context).padding.bottom + 70 + 16 + 14,
          child: _swapButton(l10n),
        ),
      ]),
    );
  }

  Widget _swapButton(AppLocalizations l10n) {
    const gold = Color(0xFFE8A020);
    const amber = Color(0xFFF5B942);
    return Pressable(
      pressedScale: 0.92,
      onTap: () {
        HapticFeedback.mediumImpact();
        Navigator.push(context, MaterialPageRoute(builder: (_) => const SkillSwapDashboardScreen()));
      },
      child: AnimatedContainer(
        duration: Motion.medium,
        curve: Curves.easeOutBack,
        height: 56,
        padding: EdgeInsets.only(left: 4, right: _swapExpanded ? 18 : 4),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [gold, amber], begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [BoxShadow(color: gold.withValues(alpha: 0.45), blurRadius: 18, offset: const Offset(0, 8))],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.25), shape: BoxShape.circle),
            alignment: Alignment.center,
            child: AppLottie(AppAnim.handshake, size: 42),
          ),
          AnimatedSize(
            duration: Motion.medium,
            curve: Motion.curve,
            child: _swapExpanded
                ? Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: Text(l10n.skillSwap,
                        style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
                  )
                : const SizedBox.shrink(),
          ),
        ]),
      )
          // A soft glow pulse so the button invites a tap.
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .boxShadow(
            begin: BoxShadow(color: gold.withValues(alpha: 0.0), blurRadius: 0, spreadRadius: 0),
            end: BoxShadow(color: gold.withValues(alpha: 0.35), blurRadius: 24, spreadRadius: 4),
            borderRadius: BorderRadius.circular(28),
            duration: 1600.ms,
            curve: Curves.easeInOut,
          ),
    ).animate().scale(begin: const Offset(0.4, 0.4), duration: 600.ms, curve: Curves.elasticOut, delay: 400.ms).fadeIn();
  }

  // ── AI City Pulse Banner ──────────────────────────────────────────────────

  Future<void> _openCategory(dynamic category) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StoreScreen(initialCategoryId: '${category['id']}'),
      ),
    );
  }

  Widget _buildFeaturedProviderCard(dynamic provider) {
    final providerId = (provider['id'] ?? '').toString();
    final providerName = (provider['full_name'] ?? 'Professional').toString();
    final providerPic = provider['profile_picture_url']?.toString();
    final initials = providerName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();

    return Pressable(
      onTap: () {
        if (providerId.isEmpty) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProviderProfileScreen(
              providerId: providerId,
              providerName: providerName,
              providerPic: providerPic,
            ),
          ),
        );
      },
      child: Container(
        width: 250,
        padding: const EdgeInsets.all(14),
        decoration: Lk.card(),
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Lk.blush,
                  ),
                  child: CircleAvatar(
                    backgroundColor: CategoryIcons.circle(providerName),
                    backgroundImage: providerPic != null && providerPic.startsWith('http')
                        ? CachedNetworkImageProvider(providerPic)
                        : null,
                    child: providerPic != null && providerPic.startsWith('http')
                        ? null
                        : Text(
                            initials.isEmpty ? '?' : initials,
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 17,
                            ),
                          ),
                  ),
                ),
                Positioned(
                  right: -3,
                  bottom: -3,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    alignment: Alignment.center,
                    child: const LineGlyph(Lk.gCheck, size: 11, stroke: 3.2),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          providerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Lk.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      NationalityFlag(provider['nationality'] as String?, size: 13),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          AppLocalizations.of(context).exploreViewProfile,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const LineGlyph(Lk.gArrow, size: 13, color: AppColors.primary, stroke: 2.2),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Home-style category bubble with its name underneath.
  Widget _buildCategoryChip(dynamic category) {
    final name = (category['name'] ?? '').toString();
    return Pressable(
      onTap: () => _openCategory(category),
      child: Column(
        children: [
          CategoryIcons.bubble(name, size: 56),
          const SizedBox(height: 7),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                height: 1.2,
                color: Lk.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }



}
