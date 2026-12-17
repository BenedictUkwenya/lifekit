import 'dart:convert';
import '../../../core/utils/service_option_text.dart';
import '../../home/screens/enquiry_chat_screen.dart';
import 'skill_swap_screens.dart';
import 'package:lifekit_frontend/core/widgets/chunky.dart';
import 'package:flutter/material.dart';
import '../../../core/widgets/lifekit_loader.dart';
import '../../../core/widgets/app_toast.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'package:table_calendar/table_calendar.dart';
import 'package:carousel_slider/carousel_slider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../home/screens/report_user_screen.dart';
import '../../../l10n/app_localizations.dart';
import '../../bookings/screens/book_service_screen.dart';
import '../../home/screens/chats_list_screen.dart';
import 'package:lifekit_frontend/core/widgets/nationality.dart';

class ServiceBookingDetailScreen extends StatefulWidget {
  final String providerId;
  final String serviceId;

  // FIX: Renamed back to 'serviceTitle' to match your Home/Search screens
  final String serviceTitle;

  final String providerName;
  final String? providerPic;

  /// Optional: the card's cover image + a unique Hero tag. When given, the
  /// image glides from the card into this screen's header and is shown
  /// immediately while the rest of the service loads.
  final String? heroImageUrl;
  final String? heroTag;

  const ServiceBookingDetailScreen({
    this.heroImageUrl,
    this.heroTag,
    super.key,
    required this.providerId,
    required this.serviceId,
    required this.serviceTitle, // FIX: Matches the parameter name used in other files
    this.providerName = "Provider",
    this.providerPic,
  });

  @override
  State<ServiceBookingDetailScreen> createState() =>
      _ServiceBookingDetailScreenState();
}

class _ServiceBookingDetailScreenState extends State<ServiceBookingDetailScreen>
    with SingleTickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  late TabController _tabController;
  Future<Map<String, dynamic>>? _paymentMethods; // loaded once for the About tab

  bool isLoading = true;
  bool _isSharingToFeed = false;
  String? currentUserId;
  int? _swapsCompleted; // provider's finished swaps, for the swap card

  // Data Containers
  Map<String, dynamic>? providerProfile;
  List<dynamic> services = [];
  List<dynamic> filteredServices = []; // For Search
  List<dynamic> reviews = [];
  List<dynamic> weeklySchedule = [];

  // Current Service Data
  dynamic currentService;
  List<String> serviceImages = []; // List to hold all images

  // Calculated Fields
  double averageRating = 0.0;
  int totalReviewsCount = 0;
  Map<int, int> ratingsBreakdown = {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
  final int firstReviewRewardPoints = 50;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _fetchAllData();
  }

  Future<void> _fetchAllData() async {
    try {
      final token = await _apiService.storage.read(key: 'jwt_token');

      // 1. Fetch Current User (For self-booking check)
      final profileData = await _apiService.getUserProfile();
      final myId = profileData['profile']['id'];

      // 2. Fetch Provider Services & Profile
      final servicesData = await _apiService.getProviderServices(
        widget.providerId,
      );

      // 3. Fetch Schedule
      final scheduleRes = await http.get(
        Uri.parse('${_apiService.baseUrl}/users/schedule/${widget.providerId}'),
        headers: {'Authorization': 'Bearer $token'},
      );

      // 4. Fetch Reviews
      final reviewsData = await _apiService.getReviews(widget.serviceId);
      // Not needed to show the page: load the swap count on the side.
      _apiService.getSwapsCompleted(widget.providerId).then((n) {
        if (mounted) setState(() => _swapsCompleted = n);
      }).catchError((_) {});

      if (mounted) {
        setState(() {
          currentUserId = myId;
          services = servicesData['services'] ?? [];
          filteredServices = services; // Initialize search list

          // Identify Current Service
          if (services.isNotEmpty) {
            currentService = services.firstWhere(
              (s) => s['id'] == widget.serviceId,
              orElse: () => services[0],
            );

            // --- EXTRACT ALL IMAGES ---
            serviceImages.clear();
            var rawImages = currentService['image_urls'];
            if (rawImages != null && rawImages is List) {
              for (var img in rawImages) {
                if (img is String) {
                  serviceImages.add(img);
                } else if (img is List && img.isNotEmpty) {
                  serviceImages.add(img[0]); // Handle nested arrays if any
                }
              }
            }
          }

          // Provider Profile
          if (servicesData['provider_profile'] != null) {
            providerProfile = servicesData['provider_profile'];
          } else if (services.isNotEmpty && services[0]['profiles'] != null) {
            providerProfile = services[0]['profiles'];
          }

          // Schedule
          if (scheduleRes.statusCode == 200) {
            weeklySchedule = jsonDecode(scheduleRes.body)['schedule'] ?? [];
          }

          // Reviews
          reviews = reviewsData['reviews'] ?? [];
          ratingsBreakdown = _normalizeRatingsBreakdown(
            reviewsData['ratings_breakdown'],
          );
          if (reviews.isNotEmpty) {
            double sum = 0;
            for (var r in reviews) {
              sum += (r['rating'] as int);
            }
            averageRating = sum / reviews.length;
            totalReviewsCount = reviews.length;
          } else if (currentService != null) {
            averageRating = (currentService['average_rating'] ?? 0).toDouble();
            totalReviewsCount = (currentService['total_reviews'] ?? 0);
          }

          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
      print("Error fetching details: $e");
    }
  }

  Map<int, int> _normalizeRatingsBreakdown(dynamic raw) {
    final Map<int, int> normalized = {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};

    if (raw is Map) {
      raw.forEach((key, value) {
        final intKey = int.tryParse(key.toString());
        if (intKey != null && normalized.containsKey(intKey)) {
          if (value is int) {
            normalized[intKey] = value;
          } else if (value is double) {
            normalized[intKey] = value.toInt();
          } else if (value is String) {
            normalized[intKey] = int.tryParse(value) ?? 0;
          }
        }
      });
    }

    return normalized;
  }

  // --- SEARCH LOGIC ---
  void _onSearch(String query) {
    setState(() {
      filteredServices = services
          .where((s) => s['title'].toLowerCase().contains(query.toLowerCase()))
          .toList();
    });
  }

  bool _isDayAvailable(DateTime day) {
    if (weeklySchedule.isEmpty) return true;
    String dayName = DateFormat('EEEE').format(day);
    var scheduleDay = weeklySchedule.firstWhere(
      (d) => d['day_of_week'] == dayName,
      orElse: () => null,
    );
    return scheduleDay != null && scheduleDay['is_active'];
  }

  void _showChatInfo(String name) {
    final l10n = AppLocalizations.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.chat_bubble_rounded, color: AppColors.primary),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.providerChatInfoTitle(name),
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.providerChatInfoBody,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[600], height: 1.45),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: currentService == null
                      ? null
                      : () {
                          Navigator.pop(sheetCtx);
                          _attemptBooking(currentService);
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(l10n.bookNow, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(sheetCtx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ChatsListScreen()),
                  );
                },
                child: Text(l10n.providerChatInfoOpenChats,
                    style: GoogleFonts.poppins(color: AppColors.primary)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _attemptBooking(dynamic service) {
    final l10n = AppLocalizations.of(context)!;
    if (widget.providerId == currentUserId) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            l10n.providerRestrictedTitle,
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
          ),
          content: Text(
            l10n.providerRestrictedBody,
            style: GoogleFonts.poppins(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                l10n.providerOk,
                style: GoogleFonts.poppins(color: AppColors.primary),
              ),
            ),
          ],
        ),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BookServiceScreen(
            service: service,
            providerName:
                providerProfile?['full_name'] ?? l10n.providerProviderFallback,
          ),
        ),
      );
    }
  }

  Future<void> _shareServiceToFeed() async {
    if (_isSharingToFeed) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() => _isSharingToFeed = true);
    try {
      await _apiService.shareServiceToFeed(widget.serviceId);
      if (!mounted) return;
      AppToast.info(context, l10n.providerSharedToFeed);
    } catch (_) {
      if (!mounted) return;
      AppToast.info(context, l10n.providerShareFailed);
    } finally {
      if (mounted) {
        setState(() => _isSharingToFeed = false);
      }
    }
  }

  Widget _heroWrap(Widget child) => widget.heroTag == null
      ? child
      : Hero(tag: widget.heroTag!, child: child);

  /// Header shows the card's image straight away; details load underneath.
  Widget _loadingWithHero() {
    return Column(
      children: [
        SizedBox(
          height: 250 + MediaQuery.of(context).padding.top,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _heroWrap(CachedNetworkImage(
                imageUrl: widget.heroImageUrl!,
                fit: BoxFit.cover,
                errorWidget: (_, _, _) => Container(color: Colors.grey[300]),
              )),
              const Positioned(
                left: 4,
                top: 0,
                child: SafeArea(child: BackButton(color: Colors.black)),
              ),
            ],
          ),
        ),
        const Expanded(child: Center(child: LifeKitLoader(showSlowHint: false))),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color brandColor = Color(0xFF89273B); // Use consistent brand color
    final l10n = AppLocalizations.of(context)!;

    final String name = providerProfile?['full_name'] ?? widget.providerName;
    final String pic =
        providerProfile?['profile_picture_url'] ?? widget.providerPic ?? "";
    final String bio = providerProfile?['bio'] ?? l10n.providerDefaultBio;
    // An empty location_text rendered a pin with nothing next to it.
    final String rawLocation =
        (currentService?['location_text'] ?? '').toString().trim();
    String location =
        rawLocation.isNotEmpty ? rawLocation : l10n.providerOnlineRemote;

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      body: isLoading
          ? (widget.heroTag != null && widget.heroImageUrl != null
              ? _loadingWithHero()
              : const Center(child: LifeKitLoader()))
          : NestedScrollView(
              headerSliverBuilder: (context, innerBoxIsScrolled) => [
                SliverAppBar(
                  expandedHeight: 250,
                  pinned: true,
                  backgroundColor: Colors.white,
                  leading: const BackButton(color: Colors.black),
                  actions: [
                    if (currentUserId != null && widget.providerId != currentUserId)
                      IconButton(
                        tooltip: AppLocalizations.of(context).listingReport,
                        icon: const Icon(Icons.flag_outlined, color: Colors.black),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ReportUserScreen(
                              targetUserId: widget.providerId,
                              serviceId: widget.serviceId,
                            ),
                          ),
                        ),
                      ),
                    IconButton(
                      icon: _isSharingToFeed
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primary,
                              ),
                            )
                          : const Icon(
                              Icons.share_outlined,
                              color: Colors.black,
                            ),
                      onPressed: _isSharingToFeed ? null : _shareServiceToFeed,
                    ),
                  ],
                  flexibleSpace: FlexibleSpaceBar(
                    background: _heroWrap(Stack(
                      fit: StackFit.expand,
                      children: [
                        // --- IMAGE CAROUSEL LOGIC ---
                        if (serviceImages.length > 1)
                          CarouselSlider(
                            options: CarouselOptions(
                              height: double.infinity,
                              viewportFraction: 1.0,
                              autoPlay: true,
                              autoPlayInterval: const Duration(seconds: 4),
                              scrollDirection: Axis.horizontal,
                            ),
                            items: serviceImages.map((imageUrl) {
                              return CachedNetworkImage(
                                imageUrl: imageUrl,
                                fit: BoxFit.cover,
                                width: double.infinity,
                                errorWidget: (context, url, error) =>
                                    Container(color: Colors.grey[300]),
                              );
                            }).toList(),
                          )
                        else
                          CachedNetworkImage(
                            imageUrl: serviceImages.isNotEmpty
                                ? serviceImages[0]
                                : "https://via.placeholder.com/400",
                            fit: BoxFit.cover,
                            errorWidget: (context, url, error) =>
                                Container(color: Colors.grey[300]),
                          ),

                        // Dim Overlay for text readability (optional)
                        Container(color: Colors.black.withOpacity(0.1)),
                      ],
                    )),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // --- AVATAR & NAME ROW ---
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black12,
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                              child: CircleAvatar(
                                radius: 35,
                                backgroundColor: Colors.grey[200],
                                backgroundImage: pic.isNotEmpty
                                    ? CachedNetworkImageProvider(pic)
                                    : null,
                                child: pic.isEmpty
                                    ? const Icon(
                                        Icons.person,
                                        color: Colors.grey,
                                      )
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 15),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                        name,
                                        style: GoogleFonts.poppins(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      ),
                                      const SizedBox(width: 4),
                                      NationalityFlag(providerProfile?['nationality'] as String?, size: 20),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.star,
                                        size: 16,
                                        color: Colors.amber,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        "${averageRating.toStringAsFixed(1)} (${l10n.providerReviewsCount(totalReviewsCount)})",
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          color: Colors.grey[800],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.location_on_outlined,
                                        size: 16,
                                        color: Colors.grey,
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          location,
                                          style: GoogleFonts.poppins(
                                            fontSize: 12,
                                            color: Colors.grey,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            // Chat Button
                            IconButton(
                              // Chats belong to bookings; explain instead of
                              // opening an empty Messages list.
                              onPressed: () => _showChatInfo(name),
                              icon: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.grey[100],
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.chat_bubble_outline,
                                  size: 20,
                                  color: Colors.black,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // --- TABS ---
                SliverPersistentHeader(
                  delegate: _SliverAppBarDelegate(
                    TabBar(
                      controller: _tabController,
                      isScrollable: true,
                      labelColor: Colors.white,
                      unselectedLabelColor: Colors.black,
                      indicator: BoxDecoration(
                        color: brandColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      indicatorSize: TabBarIndicatorSize.tab,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      labelPadding: const EdgeInsets.symmetric(horizontal: 20),
                      tabAlignment: TabAlignment.start,
                      dividerColor: Colors.transparent,
                      tabs: [
                        Tab(text: l10n.providerTabAbout),
                        Tab(text: l10n.providerTabReviews),
                        Tab(text: l10n.providerTabAvailability),
                        Tab(text: l10n.providerTabServices),
                      ],
                    ),
                  ),
                  pinned: true,
                ),
              ],
              body: Container(
                color: const Color(0xFFFAFAFA),
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    // 1. ABOUT
                    SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (currentService != null) ...[
                            // The page never named the service or its price
                            // before the customer tapped Book.
                            Text(
                              (currentService['title'] ?? '').toString(),
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                            if (currentService['price'] != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                '${currentService['price']} ₾'
                                '${currentService['pricing_type'] == 'hourly' ? ' ${l10n.serviceHourlyRate}' : ''}',
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                  color: brandColor,
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            Text(
                              l10n.providerDescription,
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              currentService['description'] ??
                                  l10n.providerNoDescription,
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                height: 1.6,
                                color: Colors.grey[800],
                              ),
                            ),
                            if (currentService['is_skill_swap_available'] == true &&
                                currentUserId != null &&
                                currentUserId != widget.providerId) ...[
                              const SizedBox(height: 18),
                              _swapCard(l10n, currentService),
                            ],
                            const SizedBox(height: 20),
                            const Divider(),
                            const SizedBox(height: 20),
                          ],
                          Text(
                            l10n.providerAboutProvider,
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            bio,
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              height: 1.6,
                              color: Colors.grey[600],
                            ),
                          ),
                          // How this provider accepts payment (clients pay
                          // providers directly). Hidden if they haven't said.
                          FutureBuilder<Map<String, dynamic>>(
                            future: _paymentMethods ??=
                                _apiService.getProviderPaymentMethods(widget.providerId),
                            builder: (context, snap) {
                              final m = snap.data ?? const {};
                              final labels = [
                                if (m['cash'] == true) l10n.payMethodCash,
                                if (m['card'] == true) l10n.payMethodCard,
                                if (m['transfer'] == true) l10n.payMethodTransfer,
                              ];
                              if (labels.isEmpty) return const SizedBox.shrink();
                              return Padding(
                                padding: const EdgeInsets.only(top: 16),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(Icons.handshake_outlined,
                                        size: 18, color: AppColors.primary),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '${l10n.payAccepts}: ${labels.join(' · ')}',
                                        style: GoogleFonts.poppins(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.grey[800],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    // 2. REVIEWS
                    reviews.isEmpty
                        ? _buildEmptyReviewsState()
                        : ListView(
                            padding: const EdgeInsets.all(20),
                            children: [
                              _buildRatingsSummary(),
                              const SizedBox(height: 20),
                              ...reviews.map((r) => _buildReviewItem(r)),
                            ],
                          ),

                    // 3. AVAILABILITY
                    SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Container(
                        padding: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: TableCalendar(
                          firstDay: DateTime.now(),
                          lastDay: DateTime.now().add(const Duration(days: 90)),
                          focusedDay: DateTime.now(),
                          calendarFormat: CalendarFormat.month,
                          enabledDayPredicate: _isDayAvailable,
                          availableGestures: AvailableGestures.horizontalSwipe,
                          headerStyle: HeaderStyle(
                            titleCentered: true,
                            formatButtonVisible: false,
                            titleTextStyle: GoogleFonts.poppins(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          calendarStyle: CalendarStyle(
                            todayDecoration: BoxDecoration(
                              color: brandColor.withOpacity(0.3),
                              shape: BoxShape.circle,
                            ),
                            selectedDecoration: BoxDecoration(
                              color: brandColor,
                              shape: BoxShape.circle,
                            ),
                            disabledTextStyle: const TextStyle(
                              color: Colors.grey,
                            ),
                          ),
                          onDaySelected: (s, f) {},
                        ),
                      ),
                    ),

                    // 4. SERVICES (With Search & Standalone Options Logic)
                    Column(
                      children: [
                        // Search Bar
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0F0F0),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: TextField(
                              onChanged: _onSearch,
                              decoration: InputDecoration(
                                hintText: l10n.providerSearchServicesHint,
                                hintStyle: GoogleFonts.poppins(
                                  color: Colors.grey,
                                  fontSize: 13,
                                ),
                                prefixIcon: const Icon(
                                  Icons.search,
                                  color: Colors.grey,
                                ),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ),
                        ),
                        // List
                        Expanded(
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: filteredServices.length,
                            itemBuilder: (context, index) {
                              return _buildBookableServiceCard(
                                filteredServices[index],
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
      // --- BOTTOM ACTION BUTTON (If on specific service) ---
      bottomNavigationBar: (currentService != null)
          ? Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Colors.white,
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
              ),
              child: SafeArea(
                top: false,
                child: Row(children: [
                  // Questions before booking stay on LifeKit (contact details hidden).
                  if (currentUserId != null && currentUserId != widget.providerId) ...[
                    OutlinedButton.icon(
                      onPressed: () => EnquiryChatScreen.open(context, currentService['id'].toString()),
                      icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                      label: Text(
                        l10n.enqAskQuestion,
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: brandColor,
                        side: BorderSide(color: brandColor.withValues(alpha: 0.35), width: 1.5),
                        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _attemptBooking(currentService),
                      style: chunky(ElevatedButton.styleFrom(
                        backgroundColor: brandColor,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      )),
                      child: Text(
                        l10n.providerBookThisService,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
            )
          : null,
    );
  }

  /// "Open to a skill swap": propose trading one of my services for this one.
  Widget _swapCard(AppLocalizations l10n, dynamic service) {
    const gold = Color(0xFFE8A020);
    final images = service['image_urls'];
    final img = images is List && images.isNotEmpty ? images.first?.toString() : null;
    final done = _swapsCompleted ?? 0;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF7E6), Color(0xFFFFFBF2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: gold.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(color: gold, shape: BoxShape.circle),
            child: const Icon(Icons.swap_horiz_rounded, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.swapOpenToSwapTitle,
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 2),
                Text(
                  done > 0 ? l10n.swapCompletedCount(done) : l10n.swapOpenToSwapBody,
                  style: GoogleFonts.poppins(fontSize: 12, color: Colors.black54, height: 1.35),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => SkillSwapBottomSheet(
                initialTargetCategoryId:
                    service['category']?['id']?.toString() ?? service['category_id']?.toString(),
                initialTargetCategoryName:
                    (service['category']?['name'] ?? service['title'] ?? l10n.swapServiceFallback).toString(),
                initialTargetCoverImageUrl: img,
                initialTargetServiceId: service['id']?.toString(),
                initialTargetProviderId: widget.providerId,
                initialTargetProviderName: providerProfile?['full_name']?.toString() ?? widget.providerName,
                initialTargetServiceTitle: (service['title'] ?? l10n.swapServiceFallback).toString(),
                initialTargetProviderPic:
                    providerProfile?['profile_picture_url']?.toString() ?? widget.providerPic,
              ),
            ),
            style: chunky(ElevatedButton.styleFrom(
              backgroundColor: gold,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            )),
            child: Text(l10n.swapProposeCta, style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  // --- WIDGET HELPER: Service Card with Standalone Options ---
  Widget _buildBookableServiceCard(dynamic service) {
    const Color brandColor = Color(0xFF89273B);
    final l10n = AppLocalizations.of(context)!;
    String currency = '₾';

    // Highlight if it's the current service
    bool isCurrentService =
        (currentService != null && service['id'] == widget.serviceId);

    // Check for sub-options (Standalone)
    List<dynamic> subOptions = service['service_options'] ?? [];
    bool isStandalone = subOptions.isNotEmpty;

    return GestureDetector(
      onTap: () {
        if (!isCurrentService) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => ServiceBookingDetailScreen(
                providerId: widget.providerId,
                serviceId: service['id'],
                serviceTitle:
                    service['title'], // FIX: Renamed back to serviceTitle
                providerName: widget.providerName,
              ),
            ),
          );
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isCurrentService ? const Color(0xFFF9FAFB) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: isCurrentService
              ? Border.all(color: brandColor, width: 1.5)
              : Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 10),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              service['title'],
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            Text(
              service['description'] ?? "",
              style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),

            // --- DISPLAY STANDALONE SUB-OPTIONS ---
            if (isStandalone)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context).txAvailableOptions,
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 6),
                    // The open listing shows every service with its price
                    // and note; other cards show the first three.
                    ...subOptions
                        .take(isCurrentService ? subOptions.length : 3)
                        .map(
                          (opt) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.check_circle_outline,
                                  size: 12,
                                  color: brandColor,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        opt['name'],
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          color: Colors.grey[800],
                                        ),
                                      ),
                                      if (isCurrentService && optionNote(opt) != null)
                                        Text(
                                          optionNote(opt)!,
                                          style: GoogleFonts.poppins(
                                            fontSize: 11,
                                            height: 1.3,
                                            color: Colors.grey[500],
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  optionPriceText(l10n, opt),
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    if (!isCurrentService && subOptions.length > 3)
                      Text(
                        "+ ${subOptions.length - 3} more",
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          color: Colors.blue,
                        ),
                      ),
                  ],
                ),
              ),

            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // If standalone, show "Price Varies", else show Price
                Text(
                  isStandalone
                      ? l10n.providerPriceVaries
                      : "${service['price']} $currency",
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: brandColor,
                  ),
                ),

                ElevatedButton(
                  onPressed: () => _attemptBooking(service),
                  style: chunky(ElevatedButton.styleFrom(
                    backgroundColor: brandColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 10,
                    ),
                  )),
                  child: Text(
                    l10n.providerBookNow,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRatingsSummary() {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.providerRatingsSummary,
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                averageRating.toStringAsFixed(1),
                style: GoogleFonts.poppins(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: List.generate(
                      5,
                      (index) => Icon(
                        Icons.star,
                        size: 16,
                        color: index < averageRating.round()
                            ? Colors.amber
                            : Colors.grey[300],
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "$totalReviewsCount reviews",
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Column(
            children: [
              5,
              4,
              3,
              2,
              1,
            ].map((stars) => _buildRatingRow(stars)).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildRatingRow(int stars) {
    final int count = ratingsBreakdown[stars] ?? 0;
    final int total = totalReviewsCount == 0 ? 1 : totalReviewsCount;
    final double fill = count / total;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              "$stars",
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),
          const Icon(Icons.star, size: 14, color: Colors.amber),
          const SizedBox(width: 8),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      width: constraints.maxWidth * fill,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(6),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withOpacity(0.25),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 10),
          Text(
            "$count",
            style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[700]),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewItem(dynamic r) {
    final user = r['profiles'];
    final bool isVerified = r['verified'] == true;
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: Colors.grey[200],
                backgroundImage: (user?['profile_picture_url'] ?? "").isNotEmpty
                    ? CachedNetworkImageProvider(
                        user?['profile_picture_url'] ?? '',
                      )
                    : null,
                child: (user?['profile_picture_url'] ?? "").isEmpty
                    ? const Icon(Icons.person, color: Colors.grey)
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user?['full_name'] ??
                          AppLocalizations.of(context)!.providerUserFallback,
                      style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
                    ),
                    if (isVerified)
                      Container(
                        margin: const EdgeInsets.only(top: 4),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.verified_rounded,
                              size: 12,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              AppLocalizations.of(
                                context,
                              )!.providerVerifiedService,
                              style: GoogleFonts.poppins(
                                fontSize: 10,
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
              const Icon(Icons.star, size: 14, color: Colors.amber),
              Text(
                " ${r['rating']}",
                style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            r['comment'] ?? "",
            style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[700]),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyReviewsState() {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Container(
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 14,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.card_giftcard_rounded,
                color: AppColors.primary,
                size: 28,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.providerNoReviews,
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.providerBeFirstReview(firstReviewRewardPoints),
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Text(
        text,
        style: GoogleFonts.poppins(fontSize: 11, color: Colors.black54),
      ),
    );
  }
}

// --- STICKY HEADER DELEGATE ---
class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar _tabBar;
  _SliverAppBarDelegate(this._tabBar);
  @override
  double get minExtent => 60;
  @override
  double get maxExtent => 60;
  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: const Color(0xFFFAFAFA),
      padding: const EdgeInsets.only(bottom: 10, top: 10),
      alignment: Alignment.centerLeft,
      child: _tabBar,
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) => false;
}
