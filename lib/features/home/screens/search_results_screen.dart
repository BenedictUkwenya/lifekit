import 'package:lifekit_frontend/core/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/utils/error_handler.dart';
import 'package:lifekit_frontend/core/widgets/app_lottie.dart';
import '../../../l10n/app_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../services/screens/service_booking_detail_screen.dart';
import '../../profile/screens/provider_profile_screen.dart';
import '../../../core/utils/category_icons.dart';
import 'package:lifekit_frontend/core/widgets/nationality.dart';

class SearchResultsScreen extends StatefulWidget {
  final String query;
  const SearchResultsScreen({super.key, required this.query});

  @override
  State<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  final ApiService _apiService = ApiService();
  bool isLoading = true;
  List<dynamic> services = [];
  List<dynamic> providers = [];
  String? currentUserId;

  @override
  void initState() {
    super.initState();
    _performSearch();
  }

  /// Set when the search itself failed (offline, server): not "no results".
  Object? _error;

  Future<void> _performSearch() async {
    if (_error != null) {
      setState(() {
        _error = null;
        isLoading = true;
      });
    }
    try {
      // The user id only hides "book" on my own listings: without it the
      // search still works.
      final results = await Future.wait([
        _apiService.search(widget.query),
        _apiService.getUserProfile().then<Map<String, dynamic>>((p) => p, onError: (_) => <String, dynamic>{}),
      ]);
      final data = results[0];
      final myId = results[1]['profile']?['id']?.toString();

      if (mounted) {
        setState(() {
          currentUserId = myId;
          services = data['services'] ?? [];
          providers = data['providers'] ?? [];
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Colors.black),
        centerTitle: true,
        title: Text(
          AppLocalizations.of(context).searchResultsFor(widget.query),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(
            color: Colors.black,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: isLoading
          ? const SkeletonList()
          : _error != null
          ? EmptyState(
              icon: Icons.wifi_off_rounded,
              title: appErrorMessage(context, _error!),
              actionLabel: AppLocalizations.of(context).retry,
              onAction: _performSearch,
            )
          : services.isEmpty && providers.isEmpty
          ? _buildEmptyState()
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (services.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      AppLocalizations.of(context).servicesTitle,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  ...services.map((s) => _buildBeautifulServiceCard(s)),
                  const SizedBox(height: 20),
                ],

                // Show Providers
                if (providers.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      AppLocalizations.of(context).txProviders,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  ...providers.map((p) => _buildSimpleProviderTile(p)),
                ],
              ],
            ),
    );
  }

  /// Nothing found: let the person ask for it. Requests land in the admin
  /// panel's requested categories, so the team knows what to bring in.
  bool _requested = false;
  bool _requesting = false;

  Future<void> _requestService() async {
    setState(() => _requesting = true);
    try {
      await _apiService.requestNewCategory(widget.query.trim(), 'Requested from search by a customer');
      if (mounted) {
        HapticFeedback.mediumImpact();
        setState(() => _requested = true);
      }
    } catch (e) {
      if (mounted) AppToast.error(context, appErrorMessage(context, e));
    } finally {
      if (mounted) setState(() => _requesting = false);
    }
  }

  Widget _buildEmptyState() {
    final l10n = AppLocalizations.of(context);
    final q = widget.query.trim();
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 450),
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a,
            child: ScaleTransition(scale: Tween(begin: 0.92, end: 1.0).animate(a), child: child),
          ),
          child: _requested
              ? Column(
                  key: const ValueKey('done'),
                  children: [
                    const AppLottie(AppAnim.confetti, size: 170, repeat: false),
                    Text(l10n.searchRequestDoneTitle,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Text(l10n.searchRequestDoneBody(q),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(fontSize: 13.5, height: 1.5, color: Colors.grey.shade600)),
                  ],
                )
              : Column(
                  key: const ValueKey('ask'),
                  children: [
                    const AppLottie(AppAnim.search, size: 170),
                    Text(l10n.searchRequestTitle(q),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w700, height: 1.3)),
                    const SizedBox(height: 8),
                    Text(l10n.searchRequestBody,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(fontSize: 13.5, height: 1.5, color: Colors.grey.shade600)),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton.icon(
                        key: const Key('search_request_service'),
                        onPressed: _requesting || q.isEmpty ? null : _requestService,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                        ),
                        icon: _requesting
                            ? const SizedBox(
                                width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                            : const Icon(Icons.add_circle_outline_rounded),
                        label: Text(l10n.searchRequestButton(q),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(l10n.searchRequestHint,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey.shade500)),
                  ],
                ),
        ),
      ],
    );
  }

  // --- MODIFIED CARD WITH SUB-OPTION CHECK ---
  Widget _buildBeautifulServiceCard(dynamic service) {
    final Map<String, dynamic> provider = service['profiles'] ?? {};
    final l10n = AppLocalizations.of(context);
    final String providerName = '${provider['full_name'] ?? l10n.unknown}';
    final String? providerPic = provider['profile_picture_url'];

    // Real Data Logic
    final String location = '${service['location_text'] ?? ''}'.trim();
    final double price = double.tryParse(service['price'].toString()) ?? 0.0;
    // "10 ₾" rather than "10.0 ₾".
    final String priceText = price % 1 == 0 ? price.toStringAsFixed(0) : price.toStringAsFixed(2);
    final String currency = '₾';
    final double avgRating = (service['average_rating'] is int)
        ? (service['average_rating'] as int).toDouble()
        : (service['average_rating'] ?? 0.0);

    // Checks
    final bool isMe = (service['provider_id'] == currentUserId);

    // Image
    String? coverImage;
    var rawImages = service['image_urls'];
    if (rawImages != null && rawImages is List && rawImages.isNotEmpty) {
      coverImage = (rawImages[0] is String) ? rawImages[0] : null;
    }

    // --- NEW: Check Sub-Options for Match ---
    final List options = service['service_options'] ?? [];
    bool matchesOption = options.any(
      (opt) => opt['name'].toString().toLowerCase().contains(
        widget.query.toLowerCase(),
      ),
    );

    return GestureDetector(
      onTap: () {
        // Prevent Self-Booking
        if (isMe) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(
                AppLocalizations.of(context).txActionNotAllowed,
                style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
              ),
              content: Text(
                AppLocalizations.of(context).providerRestrictedBody,
                style: GoogleFonts.poppins(),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    "OK",
                    style: GoogleFonts.poppins(color: AppColors.primary),
                  ),
                ),
              ],
            ),
          );
          return;
        }

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ServiceBookingDetailScreen(
              serviceId: service['id'],
              providerId: service['provider_id'],
              providerName: providerName,
              providerPic: providerPic,
              serviceTitle: service['title'],
              heroImageUrl: coverImage,
              heroTag: 'svc-${service['id']}-${identityHashCode(service)}',
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: isMe
              ? Border.all(
                  color: AppColors.primary.withOpacity(0.5),
                  width: 1.5,
                )
              : Border.all(color: Colors.grey.shade100),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            // Image Section
            SizedBox(
              height: 150,
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                    child: Container(
                      width: double.infinity,
                      height: 150,
                      color: Colors.grey[200],
                      child: coverImage != null
                          ? Hero(tag: 'svc-${service['id']}-${identityHashCode(service)}', child: CachedNetworkImage(
                              imageUrl: coverImage,
                              fit: BoxFit.cover,
                            ))
                          : const Icon(Icons.image, color: Colors.grey),
                    ),
                  ),

                  // Location (hidden when the listing has none)
                  if (location.isNotEmpty) Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.95),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_on,
                            size: 12,
                            color: Colors.red,
                          ),
                          const SizedBox(width: 4),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 180),
                            child: Text(
                            location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Me Badge
                  if (isMe)
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          AppLocalizations.of(context).categoryYourListing,
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),

                  // Avatar
                  Positioned(
                    bottom: 0,
                    left: 20,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: CircleAvatar(
                        radius: 28,
                        backgroundColor: Colors.grey[300],
                        backgroundImage: providerPic != null
                            ? CachedNetworkImageProvider(providerPic)
                            : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Details Section
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 60),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                            isMe ? l10n.searchYouSuffix(providerName) : providerName,
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: isMe ? AppColors.primary : Colors.black,
                            ),
                          ),
                            const SizedBox(width: 4),
                            NationalityFlag(provider['nationality'] as String?, size: 15),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          const Icon(Icons.star, size: 16, color: Colors.amber),
                          Text(
                            " ${avgRating == 0 ? l10n.swapRatingNew : avgRating.toStringAsFixed(1)}",
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // --- NEW: MATCH BADGE ---
                  if (matchesOption)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.blue[50],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        l10n.searchOffers(widget.query),
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          color: Colors.blue[800],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                  Row(
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F5F5),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${service['title'] ?? ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(fontSize: 11),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        "$priceText $currency",
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                          fontSize: 16,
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
    );
  }

  // Simple tile for direct provider matches (if any)
  Widget _buildSimpleProviderTile(dynamic provider) {
    final name = '${provider['full_name'] ?? ''}'.trim();
    final pic = provider['profile_picture_url']?.toString();
    final hasPic = pic != null && pic.startsWith('http');
    final initials = name.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).take(2).map((w) => w[0].toUpperCase()).join();
    return ListTile(
      leading: CircleAvatar(
        backgroundImage: hasPic ? CachedNetworkImageProvider(pic) : null,
        backgroundColor: CategoryIcons.circle(name),
        child: hasPic
            ? null
            : Text(initials, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      title: Text(
        name,
        style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
      ),
      trailing: const Icon(Icons.chevron_right),
      // Opens the person's profile.
      onTap: () {
        final id = '${provider['id'] ?? ''}';
        if (id.isEmpty) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProviderProfileScreen(providerId: id, providerName: name, providerPic: hasPic ? pic : null),
          ),
        );
      },
    );
  }
}
