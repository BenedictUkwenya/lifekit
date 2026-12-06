import 'dart:convert';
import 'package:lifekit_frontend/core/widgets/app_lottie.dart';
import 'package:flutter/material.dart';
import '../../../core/widgets/app_toast.dart';
import 'package:intl/intl.dart';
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

import 'category_items_screen.dart';
import 'skill_swap_dashboard_screen.dart';
import '../../home/screens/search_results_screen.dart';
import '../../home/screens/notifications_screen.dart';
import 'service_booking_detail_screen.dart';
import '../../profile/screens/provider_profile_screen.dart';
import 'all_categories_screen.dart';
import '../../../core/widgets/service_action_sheet.dart';
import 'skill_swap_screens.dart' show SkillSwapBottomSheet;
import '../../bookings/screens/cart_screen.dart';
import '../../../l10n/app_localizations.dart';
import 'package:lifekit_frontend/core/widgets/nationality.dart';
import '../../../core/utils/category_icons.dart';
import '../../../core/widgets/lk_ui.dart';
import '../../../core/widgets/service_cover.dart';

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

  List<dynamic> categories = [];
  List<dynamic> featuredProviders = [];
  List<dynamic> allServices = [];
  bool isLoading = true;

  String _countryCode = 'GE';
  int _unreadNotifications = 0;
  String? _currentUserId;

  // AI City Pulse
  String? _cityPulseInsight;
  String? _cityPulseCategorySuggestion;

  @override
  void initState() {
    super.initState();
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

      // Non-critical: AI City Pulse
      try {
        // e.g. "Tuesday 18:40 (evening)" — lets the AI tailor the insight.
        final now = DateTime.now();
        final part = now.hour < 12
            ? 'morning'
            : now.hour < 17
            ? 'afternoon'
            : 'evening';
        final String timeOfDay =
            '${DateFormat('EEEE HH:mm').format(now)} ($part)';
        // profiles has no city column; country is the best location we have.
        final String userCity =
            (profileData['profile']?['country'] ?? '').toString().trim().isNotEmpty
            ? profileData['profile']['country'].toString()
            : 'your area';
        final pulseData = await _apiService.getCityPulse(
          city: userCity,
          localTime: timeOfDay,
        );
        if (mounted) {
          setState(() {
            _cityPulseInsight = pulseData['insight'] as String?;
            _cityPulseCategorySuggestion =
                pulseData['category_suggestion'] as String?;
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
      body: LkBackground(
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
                          child: Text(
                            l10n.explore,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Lk.title(),
                          ),
                        ),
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
                        label: l10n.skillSwap,
                        glyph: Lk.gSwap,
                        selected: true,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SkillSwapDashboardScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      LkPill(
                        label: l10n.txAllCategories,
                        glyph: Lk.gGrid,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AllCategoriesScreen()),
                        ),
                      ),
                    ],
                  ),
                ).fadeSlideIn(index: 2),
              ),
              if (isLoading)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: SizedBox(height: 600, child: SkeletonList(count: 5)),
                )
              else ...[
                if (_cityPulseInsight != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                      child: _buildCityPulseBanner(),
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
                              MaterialPageRoute(builder: (_) => const AllCategoriesScreen()),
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
                // ── All services ──────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
                    child: LkSectionHeader(
                      title: l10n.exploreAllServices,
                    ),
                  ),
                ),
                if (allServices.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: _buildEmptyState(
                        icon: Icons.storefront_outlined,
                        title: l10n.noServicesFound,
                        subtitle: l10n.noServicesFoundSubtitle,
                      ),
                    ),
                  )
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _buildServiceCard(allServices[index]),
                      childCount: allServices.length,
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 120)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ── AI City Pulse Banner ──────────────────────────────────────────────────
  Widget _buildCityPulseBanner() {
    return Pressable(
      onTap: () {
        final suggestion = _cityPulseCategorySuggestion;
        if (suggestion != null && suggestion.isNotEmpty) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SearchResultsScreen(query: suggestion),
            ),
          );
        }
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFF0F7FF),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFBBD9F5), width: 1),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFDDEEFD),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.lightbulb_outline_rounded,
                color: Color(0xFF1A78C2),
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context).exploreCityPulse,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1A78C2),
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _cityPulseInsight ?? '',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: const Color(0xFF1A2D40),
                      height: 1.45,
                    ),
                  ),
                  if (_cityPulseCategorySuggestion != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      AppLocalizations.of(context).exploreTapToExplore(_cityPulseCategorySuggestion!),
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: const Color(0xFF1A78C2),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openCategory(dynamic category) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CategoryItemsScreen(
          categoryId: category['id'],
          categoryName: category['name'],
        ),
      ),
    );
  }

  Map<String, dynamic>? _getProvider(dynamic service) {
    final raw = service['profiles'];
    if (raw is Map<String, dynamic>) return raw;
    if (raw is List && raw.isNotEmpty && raw.first is Map<String, dynamic>) {
      return raw.first as Map<String, dynamic>;
    }
    return null;
  }

  String? _getServiceImage(dynamic service) {
    final rawImages = service['image_urls'];
    if (rawImages is List && rawImages.isNotEmpty) {
      final first = rawImages.first;
      if (first is String && first.isNotEmpty) return first;
    }
    return null;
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

  Widget _buildServiceCard(dynamic service) {
    final provider = _getProvider(service);
    final providerName = (provider?['full_name'] ?? 'Service Provider')
        .toString();
    final serviceTitle = (service['title'] ?? 'Service').toString();
    final price = service['price'] ?? 0;
    final rating =
        double.tryParse((service['average_rating'] ?? '0').toString()) ?? 0.0;
    final coverImage = _getServiceImage(service);
    final providerId = (service['provider_id'] ?? '').toString();
    final isOwn = _currentUserId != null && providerId == _currentUserId;

    return Pressable(
      onTap: () {
        if (isOwn) {
          AppToast.info(context, AppLocalizations.of(context).homeMyServiceBadge);
          return;
        }
        final serviceId = (service['id'] ?? '').toString();
        if (serviceId.isEmpty || providerId.isEmpty) return;
        showServiceActionSheet(
          context: context,
          serviceTitle: serviceTitle,
          providerName: providerName,
          coverImageUrl: coverImage,
          isSwappable: service['is_skill_swap_available'] == true,
          onBook: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ServiceBookingDetailScreen(
                serviceId: serviceId,
                providerId: providerId,
                providerName: providerName,
                providerPic: provider?['profile_picture_url']?.toString(),
                serviceTitle: serviceTitle,
              ),
            ),
          ),
          onSwap: () => showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (_) => SkillSwapBottomSheet(
              initialTargetCategoryId: service['category_id']?.toString(),
              initialTargetCategoryName:
                  (service['service_categories']?['name'] ?? serviceTitle)
                      .toString(),
              initialTargetCoverImageUrl: coverImage,
              initialTargetServiceId:
                  (service['id'] ?? '').toString().isNotEmpty
                  ? (service['id']).toString()
                  : null,
              initialTargetProviderId: providerId.isNotEmpty
                  ? providerId
                  : null,
              initialTargetProviderName: providerName,
              initialTargetServiceTitle: serviceTitle,
              initialTargetProviderPic: provider?['profile_picture_url']
                  ?.toString(),
            ),
          ),
        );
      },
      child: Opacity(
        opacity: isOwn ? 0.75 : 1.0,
        child: Container(
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 18),
          decoration: Lk.card(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                    child: SizedBox(
                      height: 170,
                      width: double.infinity,
                      child: ServiceCover(
                        imageUrl: coverImage,
                        categoryName: ServiceCover.categoryOf(service),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    left: 12,
                    child: isOwn
                        ? _buildYourServiceBadge()
                        : service['is_skill_swap_available'] == true
                        ? _buildSwappableBadge()
                        : const SizedBox(),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      serviceTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                          providerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: Colors.grey.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        ),
                        const SizedBox(width: 4),
                        NationalityFlag(provider?['nationality'] as String?, size: 13),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const LineGlyph(Lk.gStar, size: 15, color: Color(0xFFE8A93B), stroke: 2),
                        const SizedBox(width: 4),
                        Text(
                          rating == 0 ? "New" : rating.toStringAsFixed(1),
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          "$price ₾",
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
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
  }

  Widget _buildYourServiceBadge() {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 130),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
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
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                AppLocalizations.of(context).homeYourServiceBadge,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSwappableBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const LineGlyph(Lk.gSwap, size: 12, color: AppColors.primary, stroke: 2.4),
          const SizedBox(width: 4),
          Text(
            AppLocalizations.of(context).badgeSwappable,
            style: GoogleFonts.poppins(
              color: AppColors.primary,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppLottie(icon == Icons.search_off_rounded ? AppAnim.search : AppAnim.emptyBox, size: 140),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
