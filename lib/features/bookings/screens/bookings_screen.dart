import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lifekit_frontend/core/widgets/celebrate.dart';
import 'package:lifekit_frontend/core/widgets/chunky.dart';
import 'package:lifekit_frontend/core/widgets/app_lottie.dart';
import '../widgets/booking_fee_note.dart';
import '../../../core/utils/tbilisi_time.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/skeleton.dart';
import '../booking_progress.dart';
import '../widgets/booking_mini_progress.dart';
import '../../../core/utils/error_handler.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/notification_center.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/app_cache.dart';
import '../../../l10n/app_localizations.dart';

// IMPORT THE TRACKING & CHAT SCREENS
import 'booking_tracking_screen.dart';
import '../../home/screens/chat_detail_screen.dart';
import '../../services/screens/service_booking_detail_screen.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/booking_status.dart';
import '../../services/screens/store_screen.dart';

class BookingsScreen extends StatefulWidget {
  /// 0 = my bookings, 1 = client requests, 2 = swaps.
  final int initialTab;
  const BookingsScreen({super.key, this.initialTab = 0});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen>
    with TickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  late TabController _tabController;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  List<dynamic> clientBookings = [];
  List<dynamic> providerRequests = [];
  int _pendingRequestCount = 0;
  bool _autoTabDone = false;
  bool isLoading = true;

  /// Provider side of the account: offers a service, or has received a
  /// request or swap. Client-only accounts just see "My bookings".
  bool _isProviderAccount = false;
  bool get _showProviderTabs =>
      _isProviderAccount || widget.initialTab > 0 || providerRequests.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      // Swaps live in Skill Swap now, not here.
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 1),
    );
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.9, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _loadFromCache();
    _refetch(); // the cached copy is only a first paint
    NotificationCenter.instance.addListener(_onLiveNotification);
  }

  Future<void> _refetch() {
    AppCache.instance.invalidate('client_bookings');
    AppCache.instance.invalidate('provider_requests');
    return _fetchData();
  }

  String? _lastLiveId;

  /// Accepted, paid, cancelled… while this list is open.
  void _onLiveNotification() {
    final n = NotificationCenter.instance.latest;
    final type = '${n?['type'] ?? ''}';
    if (n == null || !(type.startsWith('booking') || type.contains('dispute'))) return;
    final id = '${n['id']}';
    if (id == _lastLiveId) return;
    _lastLiveId = id;
    _refetch();
  }

  @override
  void dispose() {
    NotificationCenter.instance.removeListener(_onLiveNotification);
    _pulseController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  /// Paint from cache immediately so the screen never feels blank on return
  void _loadFromCache() {
    final cb = AppCache.instance.get<List<dynamic>>('client_bookings');
    final pr = AppCache.instance.get<List<dynamic>>('provider_requests');
    if ((cb != null || pr != null) && mounted) {
      setState(() {
        bool isSwap(b) =>
            (double.tryParse(b['total_price']?.toString() ?? '0') ?? 0) == 0;
        if (cb != null) clientBookings = cb.where((b) => !isSwap(b)).toList();
        if (pr != null) providerRequests = pr.where((b) => !isSwap(b)).toList();
        isLoading = false;
      });
    }
  }

  /// Waiting for the provider's answer.
  static bool _isNewRequest(dynamic b) =>
      BookingStatus.normalize(b['status']) == BookingStatus.requested;

  Future<void> _fetchData() async {
    // Non-blocking: whether to show the provider tabs.
    _apiService.getUserProfile().then((p) {
      final provider = p['profile']?['is_service_provider'] == true;
      if (mounted && provider != _isProviderAccount) setState(() => _isProviderAccount = provider);
    }).catchError((_) {});
    try {
      final results = await Future.wait([
        _apiService.getClientBookings(),
        _apiService.getProviderRequests(),
      ]);
      // Copies: these lists live in AppCache and the swap filter below
      // removes items.
      final cBookings = List<dynamic>.from(results[0]);
      final pRequests = List<dynamic>.from(results[1]);

      if (mounted) {
        setState(() {
          // Free bookings are skill-swap sessions: they live in Skill Swap.
          bool isSwap(b) =>
              (double.tryParse(b['total_price']?.toString() ?? '0') ?? 0) == 0;
          // Remove swaps from regular client/provider views
          cBookings.removeWhere(isSwap);
          pRequests.removeWhere(isSwap);
          cBookings.sort((a, b) {
            final dateA = parseApiDate(a['scheduled_time']);
            final dateB = parseApiDate(b['scheduled_time']);
            return dateB.compareTo(dateA);
          });

          pRequests.sort((a, b) {
            final newA = _isNewRequest(a), newB = _isNewRequest(b);
            if (newA != newB) return newA ? -1 : 1;
            return parseApiDate(
              b['scheduled_time'],
            ).compareTo(parseApiDate(a['scheduled_time']));
          });

          clientBookings = cBookings;
          providerRequests = pRequests;
          _pendingRequestCount =
              pRequests.where(_isNewRequest).length;
          isLoading = false;
        });
        // Open straight on the tab that needs the user, the first time only.
        if (!_autoTabDone && _tabController.index == 0) {
          _autoTabDone = true;
          if (_pendingRequestCount > 0) {
            _tabController.animateTo(1);
          }
        }
      }
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
      print("Error fetching bookings: $e");
    }
  }

  void _goToTracking(dynamic booking, bool isClient) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            BookingTrackingScreen(booking: booking, isClient: isClient),
      ),
    );
    if (mounted) _refetch();
  }

  void _goToChat(dynamic booking, bool isClient) {
    final otherUser = booking['profiles'];
    final otherId = isClient ? booking['provider_id'] : booking['client_id'];

    if (otherUser != null) {
      final chatUserObj = {
        'id': otherId,
        'full_name': otherUser['full_name'],
        'profile_picture_url': otherUser['profile_picture_url'],
      };

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              ChatDetailScreen(otherUser: chatUserObj, bookings: [booking]),
        ),
      );
    }
  }

  /// Declining can't be undone, so ask first.
  Future<void> _confirmReject(String id) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(l10n.trackDeclineTitle, style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        content: Text(l10n.trackDeclineBody, style: GoogleFonts.poppins(height: 1.45)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.bookingsReject,
                style: TextStyle(color: Colors.red[700], fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    if (ok == true && mounted) await _handleProviderAction(id, BookingStatus.cancelled);
  }

  Future<void> _handleProviderAction(String id, String status) async {
    try {
      setState(() => isLoading = true);
      await _apiService.updateBookingStatus(id, status);
      await _fetchData();

      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        if (BookingStatus.normalize(status) == BookingStatus.booked) {
          Celebrate.show(context, title: l10n.bookingsRequestAccepted, anim: AppAnim.handshake);
        } else {
          AppToast.info(context, l10n.bookingsRequestRejected);
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      AppToast.error(context, appErrorMessage(context, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          l10n.bookingTitle,
          style: GoogleFonts.poppins(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        bottom: !_showProviderTabs ? null : PreferredSize(
          preferredSize: const Size.fromHeight(58),
          child: Container(
            height: 46,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFF0ECEE),
              borderRadius: BorderRadius.circular(30),
            ),
            child: TabBar(
              controller: _tabController,
              dividerHeight: 0,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(26),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              labelColor: Colors.white,
              unselectedLabelColor: Colors.black54,
              labelPadding: const EdgeInsets.symmetric(horizontal: 4),
              splashBorderRadius: BorderRadius.circular(26),
              labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 12.5),
              unselectedLabelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 12.5),
              tabs: [
                _pillTab(l10n.bookingsMyBookings, 0),
                _pillTab(l10n.bookingsClientRequests, _pendingRequestCount),
              ],
            ),
          ),
        ),
      ),
      body: isLoading
          ? const SkeletonList()
          : !_showProviderTabs
          ? _buildClientView()
          : TabBarView(
              controller: _tabController,
              children: [
                _buildClientView(),
                _buildProviderView(),
              ],
            ),
    );
  }

  Widget _buildClientView() {
    final l10n = AppLocalizations.of(context)!;
    return RefreshIndicator(
      onRefresh: () {
        AppCache.instance.clear(); // a pull means fresh data
        return _fetchData();
      },
      color: AppColors.primary,
      child: clientBookings.isEmpty
          // Not a dead end: lead to something bookable.
          ? _buildEmptyState(
              l10n.bookingsNoneYet,
              actionLabel: l10n.cartBrowseServices,
              onAction: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const StoreScreen()),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeroBookingCard(_heroBooking(), isClient: true)
                      .fadeSlideIn(),
                  ..._clientSections(),
                ],
              ),
            ),
    );
  }

  /// Bookings below the hero, grouped so finished ones don't crowd live ones.
  List<Widget> _clientSections() {
    final l10n = AppLocalizations.of(context)!;
    final hero = _heroBooking();
    final groups = <int, List<dynamic>>{0: [], 1: [], 2: []};
    for (final b in clientBookings) {
      if (identical(b, hero)) continue;
      final phase = computeBookingProgress(b as Map, isClient: true).phase;
      final k = switch (phase) {
        BookingPhase.completed || BookingPhase.cancelled => 2,
        BookingPhase.upcoming => 1,
        _ => 0,
      };
      groups[k]!.add(b);
    }
    final titles = {0: l10n.bookingsSecAttention, 1: l10n.bookingsSecUpcoming, 2: l10n.bookingsSecPast};
    final icons = {0: Icons.priority_high_rounded, 1: Icons.event_available_outlined, 2: Icons.history_rounded};
    final colors = {0: const Color(0xFFE08A00), 1: AppColors.primary, 2: Colors.grey};
    final out = <Widget>[const SizedBox(height: 10)];
    var n = 0;
    for (final k in [0, 1, 2]) {
      final items = groups[k]!;
      if (items.isEmpty) continue;
      out.add(_sectionHeader(titles[k]!, icons[k]!, colors[k]!, items.length));
      for (final b in items) {
        final card = k == 2 ? _buildPastRow(b, isClient: true) : _buildStandardBookingCard(b, isClient: true);
        out.add(card.fadeSlideIn(index: n++));
      }
    }
    out.add(const SizedBox(height: 90));
    return out;
  }

  Widget _buildProviderView() {
    final l10n = AppLocalizations.of(context)!;
    if (providerRequests.isEmpty) {
      return RefreshIndicator(
        onRefresh: () {
        AppCache.instance.clear(); // a pull means fresh data
        return _fetchData();
      },
        color: AppColors.primary,
        child: _buildEmptyState(l10n.bookingsNoRequestsYet),
      );
    }
    final groups = <int, List<dynamic>>{0: [], 1: [], 2: []};
    for (final b in providerRequests) {
      final st = BookingStatus.normalize(b['status']);
      groups[st == BookingStatus.requested
          ? 0
          : (BookingStatus.isClosed(st) ? 2 : 1)]!.add(b);
    }
    final titles = {0: l10n.bookingsSecNew, 1: l10n.bookingsSecUpcoming, 2: l10n.bookingsSecPast};
    final icons = {0: Icons.notifications_active_outlined, 1: Icons.event_available_outlined, 2: Icons.history_rounded};
    final colors = {0: const Color(0xFFE08A00), 1: AppColors.primary, 2: Colors.grey};
    final children = <Widget>[];
    var n = 0;
    for (final k in [0, 1, 2]) {
      final items = groups[k]!;
      if (items.isEmpty) continue;
      children.add(_sectionHeader(titles[k]!, icons[k]!, colors[k]!, items.length, first: children.isEmpty));
      for (final b in items) {
        final card = k == 2 ? _buildPastRow(b, isClient: false) : _buildStandardBookingCard(b, isClient: false);
        children.add(card.cascadeIn(n++));
      }
    }
    return RefreshIndicator(
      onRefresh: () {
        AppCache.instance.clear(); // a pull means fresh data
        return _fetchData();
      },
      color: AppColors.primary,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
        physics: const AlwaysScrollableScrollPhysics(),
        children: children,
      ),
    );
  }

  /// The booking most worth showing big: the soonest one still in play,
  /// else the most recent.
  dynamic _heroBooking() {
    final live = clientBookings.where((b) {
      return BookingStatus.isOpen(b['status']);
    }).toList()
      ..sort((a, b) => parseApiDate(a['scheduled_time']).compareTo(parseApiDate(b['scheduled_time'])));
    return live.isNotEmpty ? live.first : clientBookings.first;
  }

  Widget _pillTab(String label, int badge) {
    return Tab(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(label),
          if (badge > 0) ...[
            const SizedBox(width: 5),
            Container(
              constraints: const BoxConstraints(minWidth: 17),
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: const Color(0xFFE53935),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('$badge',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _sectionHeader(String title, IconData icon, Color color, int count, {bool first = false}) {
    return Padding(
      padding: EdgeInsets.fromLTRB(2, first ? 4 : 18, 2, 10),
      child: Row(children: [
        Icon(icon, size: 17, color: color),
        const SizedBox(width: 8),
        Flexible(
          child: Text(title,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                  fontSize: 14, fontWeight: FontWeight.w700, color: color == Colors.grey ? Colors.grey[600] : Colors.black87)),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
          child: Text('$count', style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w700, color: color)),
        ),
      ]),
    );
  }

  // ── Profile Avatar ─────────────────────────────────────────────────────────
  // Shows the network image when available; falls back to a coloured circle
  // with the user's first initial — never shows a generic asset image.
  Widget _buildAvatar(String? picUrl, String name, {double radius = 22}) {
    final hasImage = picUrl != null && picUrl.isNotEmpty;
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primary.withOpacity(0.12),
      backgroundImage: hasImage ? CachedNetworkImageProvider(picUrl) : null,
      child: hasImage
          ? null
          : Text(
              initial,
              style: GoogleFonts.poppins(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
                fontSize: radius * 0.75,
              ),
            ),
    );
  }

  // ── Rounded-square avatar (standard card) ──────────────────────────────────
  // Matches the original 50×50 ClipRRect shape used in _buildStandardBookingCard.
  Widget _buildRoundedAvatar(String? picUrl, String name) {
    final hasImage = picUrl != null && picUrl.isNotEmpty;
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 50,
        height: 50,
        color: AppColors.primary.withOpacity(0.10),
        child: hasImage
            ? CachedNetworkImage(
                imageUrl: picUrl,
                width: 50,
                height: 50,
                fit: BoxFit.cover,
                errorWidget: (_, __, ___) => Center(
                  child: Text(
                    initial,
                    style: GoogleFonts.poppins(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 20,
                    ),
                  ),
                ),
              )
            : Center(
                child: Text(
                  initial,
                  style: GoogleFonts.poppins(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 20,
                  ),
                ),
              ),
      ),
    );
  }

  // ── Integrated Chat Button ──────────────────────────────────────────────────
  Widget _buildChatBtn(dynamic booking, bool isClient) {
    return GestureDetector(
      onTap: () => _goToChat(booking, isClient),
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.08),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.chat_bubble_outline_rounded,
          color: AppColors.primary,
          size: 17,
        ),
      ),
    );
  }

  // ── Relative-time label for upcoming confirmed bookings ─────────────────
  Map<String, dynamic>? _getRelativeTimeLabel(DateTime scheduledTime) {
    final l10n = AppLocalizations.of(context)!;
    final diff = scheduledTime.difference(DateTime.now());

    // Don't show badge for past bookings beyond a short grace window.
    if (diff.inMinutes < -30) return null;

    final at = toTbilisi(scheduledTime);
    final now = tbilisiNow();
    final dayDiff = DateTime.utc(at.year, at.month, at.day)
        .difference(DateTime.utc(now.year, now.month, now.day))
        .inDays;
    final time = DateFormat('HH:mm').format(at);

    if (diff.inMinutes <= 0) {
      return {'text': l10n.nextBookingNow, 'color': Colors.red, 'pulse': true};
    } else if (diff.inMinutes <= 120) {
      final h = diff.inHours, m = diff.inMinutes % 60;
      return {
        'text': l10n.nextBookingIn(h > 0 ? l10n.durHoursMinutes(h, m) : l10n.durMinutes(m)),
        'color': Colors.red,
        'pulse': true,
      };
    } else if (dayDiff == 0) {
      return {'text': l10n.nextBookingToday(time), 'color': AppColors.primary, 'pulse': false};
    } else if (dayDiff == 1) {
      return {'text': l10n.nextBookingTomorrow(time), 'color': Colors.orange[700], 'pulse': false};
    }
    return null;
  }

  // ── Time badge pill widget ───────────────────────────────────────────────
  Widget _buildTimeBadge(DateTime scheduledTime) {
    final label = _getRelativeTimeLabel(scheduledTime);
    if (label == null) return const SizedBox.shrink();

    final bool pulse = label['pulse'] == true;
    final Color color = label['color'] as Color;
    final String text = label['text'] as String;

    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.35), width: 1),
      ),
      child: Text(
        text,
        style: GoogleFonts.poppins(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );

    if (pulse) {
      return ScaleTransition(scale: _pulseAnimation, child: pill);
    }
    return pill;
  }

  Widget _buildEmptyState(String message, {String? actionLabel, VoidCallback? onAction}) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.12),
        EmptyState(
          icon: Icons.event_available_rounded,
          title: message,
          anim: AppAnim.emptyBox,
          actionLabel: actionLabel,
          onAction: onAction,
        ),
      ],
    );
  }

  Widget _buildHeroBookingCard(dynamic booking, {required bool isClient}) {
    final l10n = AppLocalizations.of(context)!;
    final dateObj = parseApiDate(booking['scheduled_time']);
    final dateStr = DateFormat('d MMM\nHH:mm', l10n.localeName).format(toTbilisi(dateObj));
    final num price = booking['total_price'] ?? 0;
    final serviceName = booking['services']['title'];
    final status = BookingStatus.normalize(booking['status']);

    final String locationInfo = bookingPlace('${booking['location_details'] ?? ''}', l10n);
    final bool isPrivateLocation =
        locationInfo.isEmpty ||
        locationInfo.toLowerCase() == "user home address";

    final bool isSwap = (price == 0);

    final otherName = isClient
        ? (booking['profiles']?['full_name'] ?? l10n.bookingsProviderFallback)
        : (booking['profiles']?['full_name'] ?? l10n.bookingsClientFallback);

    final otherPic = booking['profiles']?['profile_picture_url'];

    String statusText = l10n.bookingsUpcomingDue;
    Color statusColor = Colors.black87;
    if (status == BookingStatus.requested) {
      statusText = l10n.bookingsWaitingApproval;
      statusColor = Colors.orange;
    } else if (status == BookingStatus.completed) {
      statusText = l10n.bookingStatusCompleted;
      statusColor = Colors.green;
    } else if (status == BookingStatus.cancelled ||
        status == BookingStatus.lateCancelled) {
      statusText = l10n.bookingStatusCancelled;
      statusColor = Colors.red;
    } else if (status == BookingStatus.disputed) {
      statusText = l10n.bookingStatusDisputed;
      statusColor = Colors.purple;
    } else if (status == BookingStatus.refunded) {
      statusText = l10n.bookingStatusRefunded;
      statusColor = Colors.blue;
    } else if (status == BookingStatus.awaitingConfirmation) {
      statusText = l10n.bookingStatusAwaitingConfirmation;
      statusColor = const Color(0xFFE08A00);
    } else if (status == BookingStatus.booked &&
        dateObj.isBefore(DateTime.now())) {
      // Date has passed: it's waiting to be marked done, not "upcoming".
      statusText = l10n.bookingsHeroPastDue;
      statusColor = const Color(0xFFE08A00);
    }

    return GestureDetector(
      onTap: () => _goToTracking(booking, isClient),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.08),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      _buildAvatar(otherPic, otherName, radius: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              statusText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: statusColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              otherName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  children: [
                    _buildChatBtn(booking, isClient),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFDE8E8),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        dateStr, // date over time: leaves room for the name
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          height: 1.3,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),

            // ── Hero center content ──
            isSwap
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF7B2FF7), Color(0xFFE040FB)],
                      ),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.swap_horiz_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          l10n.bookingsSkillSwap,
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  )
                : Text(
                    "${price.toStringAsFixed(2)} ₾",
                    style: GoogleFonts.poppins(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),

            const SizedBox(height: 8),
            Text(
              '$serviceName',
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(fontSize: 13, color: Colors.black54, fontWeight: FontWeight.w500),
            ),
            // ── Countdown badge (accepted bookings only) ──
            if (status == BookingStatus.booked) ...[
              const SizedBox(height: 10),
              _buildTimeBadge(dateObj),
            ],
            if (isPrivateLocation)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.lock_outline,
                      size: 14,
                      color: Colors.orange,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      l10n.bookingsMessageForDetails,
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: Colors.orange[800],
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              )
            else if (locationInfo.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: Colors.grey,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        locationInfo,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: Colors.grey[700],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () => _goToTracking(booking, isClient),
                style: chunky(ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                )),
                child: Text(
                  l10n.bookingsTrackStatus,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _localiseServiceType(String type, AppLocalizations l10n) {
    switch (type) {
      case 'Home':
        return l10n.bookTypeHome;
      case 'Outdoor':
        return l10n.bookTypeOutdoor;
      case 'Default':
      default:
        return l10n.bookTypeDefault;
    }
  }

  Widget _buildStandardBookingCard(dynamic booking, {required bool isClient}) {
    final l10n = AppLocalizations.of(context)!;
    final serviceName = booking['services']['title'];
    final num price = booking['total_price'] ?? 0;
    final dateObj = parseApiDate(booking['scheduled_time']);
    final dateStr = DateFormat('d MMM, HH:mm', l10n.localeName).format(toTbilisi(dateObj));
    final status = BookingStatus.normalize(booking['status']);
    final isOverdue = _isOverdueBooking(booking);

    final String type = booking['service_type'] ?? "Default";
    final String? note = booking['comments'];

    final String locationInfo = bookingPlace('${booking['location_details'] ?? ''}', l10n);
    final bool isPrivateLocation =
        locationInfo.isEmpty ||
        locationInfo.toLowerCase() == "user home address";

    final bool isSwap = (price == 0);

    final otherName = isClient
        ? (booking['profiles']?['full_name'] ?? l10n.bookingsProviderFallback)
        : (booking['profiles']?['full_name'] ?? l10n.bookingsClientFallback);

    final otherPic = booking['profiles']?['profile_picture_url'];

    return Pressable(
      pressedScale: 0.98,
      onTap: () => _goToTracking(booking, isClient),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.withOpacity(0.1)),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Avatar with initials fallback ──
                _buildRoundedAvatar(otherPic, otherName),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        serviceName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        otherName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.black54,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Right column: price/swap + chat + status ──
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    isSwap
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF7B2FF7), Color(0xFFE040FB)],
                              ),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.swap_horiz_rounded,
                                  color: Colors.white,
                                  size: 13,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  l10n.bookingsSkillSwap,
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Text(
                            "${price.toStringAsFixed(2)} ₾",
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              color: AppColors.primary,
                            ),
                          ),
                    const SizedBox(height: 6),
                    _buildChatBtn(booking, isClient),
                    if (isClient || status != BookingStatus.requested) ...[
                      const SizedBox(height: 6),
                      _buildStatusBadge(status, isOverdue: isOverdue),
                    ],
                    if (isOverdue)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: ScaleTransition(
                          scale: _pulseAnimation,
                          child: const Icon(
                            Icons.warning_amber_rounded,
                            color: Colors.red,
                            size: 18,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),

            const Divider(height: 24),

            // ── Time & service type ──
            Row(
              children: [
                const Icon(
                  Icons.access_time_rounded,
                  size: 14,
                  color: Colors.grey,
                ),
                const SizedBox(width: 6),
                Text(
                  dateStr,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _localiseServiceType(type, l10n),
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: Colors.blue[800],
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            // ── Countdown badge (accepted bookings only) ──
            if (status == BookingStatus.booked) ...[
              const SizedBox(height: 8),
              Row(children: [_buildTimeBadge(dateObj)]),
            ],

            // ── Client note ──
            if (note != null && note.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[200]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                          Text(
                            "${l10n.bookingsClientFallback}:",
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.black54,
                            ),
                          ),
                    const SizedBox(height: 4),
                    Text(
                      note,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // ── Location ──
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(
                children: [
                  Icon(
                    isPrivateLocation
                        ? Icons.lock_outline
                        : Icons.location_on_outlined,
                    size: 14,
                    color: isPrivateLocation ? Colors.orange : Colors.grey,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      isPrivateLocation
                          ? l10n.bookingsMessageForDetails
                          : (isSwap
                                ? "${l10n.bookingsSkillSwap}: $locationInfo"
                                : locationInfo),
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: isPrivateLocation
                            ? Colors.orange[800]
                            : Colors.grey[700],
                        fontStyle: isPrivateLocation
                            ? FontStyle.italic
                            : FontStyle.normal,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

            // ── Provider accept/reject actions ──
            if (!isClient && status == BookingStatus.requested) ...[
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () =>
                          _confirmReject('${booking['id']}'),
                      style: chunky(OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.red),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      )),
                      child: Text(
                        l10n.bookingsReject,
                        style: GoogleFonts.poppins(
                          color: Colors.red,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () =>
                          _handleProviderAction(booking['id'], BookingStatus.booked),
                      style: chunky(ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      )),
                      child: Text(
                        l10n.bookingsAccept,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            BookingMiniProgress(booking: booking as Map, isClient: isClient),
          ],
        ),
      ),
    );
  }

  /// Finished/cancelled booking as a slim row: who, what, when, outcome.
  Widget _buildPastRow(dynamic booking, {required bool isClient}) {
    final l10n = AppLocalizations.of(context)!;
    final name = '${booking['profiles']?['full_name'] ?? (isClient ? l10n.bookingsProviderFallback : l10n.bookingsClientFallback)}';
    final title = '${booking['services']?['title'] ?? l10n.bookingsServiceFallback}';
    final date = DateFormat('d MMM', l10n.localeName).format(toTbilisi(parseApiDate(booking['scheduled_time'])));
    final status = BookingStatus.normalize(booking['status']);
    final done = status == BookingStatus.completed || status == BookingStatus.paidOut;
    final color = done ? const Color(0xFF16A34A) : Colors.red.shade400;
    // Customers rebook the same Helper in one tap.
    final canRebook = isClient && done && booking['service_id'] != null && booking['provider_id'] != null;
    return Pressable(
      pressedScale: 0.98,
      onTap: () => _goToTracking(booking, isClient),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
        ),
        child: Row(children: [
          Opacity(opacity: 0.75, child: _buildAvatar(booking['profiles']?['profile_picture_url'], name, radius: 17)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black54)),
              Text('$name · $date',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.black38)),
            ]),
          ),
          const SizedBox(width: 8),
          if (canRebook)
            Pressable(
              pressedScale: 0.95,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ServiceBookingDetailScreen(
                    providerId: booking['provider_id'].toString(),
                    serviceId: booking['service_id'].toString(),
                    serviceTitle: title,
                    providerName: name,
                  ),
                ),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.replay_rounded, size: 14, color: Colors.white),
                  const SizedBox(width: 4),
                  Text(l10n.bookAgain,
                      style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.white)),
                ]),
              ),
            )
          else ...[
            Icon(done ? Icons.check_circle_rounded : Icons.cancel_rounded, size: 15, color: color),
            const SizedBox(width: 4),
            Text(done ? l10n.bookingStatusCompleted : l10n.bookingStatusCancelled,
                style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
          ],
        ]),
      ),
    );
  }

  String _statusLabel(String status, AppLocalizations l10n) {
    switch (BookingStatus.normalize(status)) {
      case BookingStatus.requested:
        return l10n.bookingStatusRequested;
      case BookingStatus.booked:
        return l10n.bookingStatusBooked;
      case BookingStatus.awaitingConfirmation:
        return l10n.bookingStatusAwaitingConfirmation;
      case BookingStatus.completed:
        return l10n.bookingStatusCompleted;
      case BookingStatus.cancelled:
        return l10n.bookingStatusCancelled;
      case BookingStatus.lateCancelled:
        return l10n.bookingStatusLateCancelled;
      case BookingStatus.disputed:
        return l10n.bookingStatusDisputed;
      case BookingStatus.refunded:
        return l10n.bookingStatusRefunded;
      case BookingStatus.paidOut:
        return l10n.bookingStatusPaidOut;
      default:
        return status;
    }
  }

  Widget _buildStatusBadge(String status, {bool isOverdue = false}) {
    final l10n = AppLocalizations.of(context)!;
    final badgeText = isOverdue
        ? l10n.bookingsOverdue
        : _statusLabel(status, l10n);
    final badgeColor = isOverdue ? Colors.red : _getStatusColor(status);
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: badgeColor.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        badgeText,
        style: GoogleFonts.poppins(
          fontSize: 9,
          fontWeight: FontWeight.bold,
          color: badgeColor,
        ),
      ),
    );
  }

  bool _isOverdueBooking(dynamic booking) {
    final status = BookingStatus.normalize(booking['status']);
    if (status != BookingStatus.booked &&
        status != BookingStatus.awaitingConfirmation) {
      return false;
    }
    final rawTime = booking['scheduled_time'];
    if (rawTime == null) return false;
    final scheduledTime = DateTime.tryParse(rawTime.toString());
    if (scheduledTime == null) return false;
    return DateTime.now().difference(scheduledTime) >= overdueGrace;
  }

  Color _getStatusColor(String status) {
    switch (BookingStatus.normalize(status)) {
      case BookingStatus.booked:
        return Colors.green;
      case BookingStatus.requested:
        return Colors.orange;
      case BookingStatus.awaitingConfirmation:
        return const Color(0xFFE08A00);
      case BookingStatus.cancelled:
      case BookingStatus.lateCancelled:
        return Colors.red;
      case BookingStatus.completed:
      case BookingStatus.refunded:
      case BookingStatus.paidOut:
        return Colors.blue;
      case BookingStatus.disputed:
        return Colors.purple;
      default:
        return Colors.black;
    }
  }
}
