import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

import '../../../core/utils/tbilisi_time.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/service_option_text.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/chunky.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/nationality.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../l10n/app_localizations.dart';
import '../../bookings/screens/book_service_screen.dart';
import '../../home/screens/enquiry_chat_screen.dart';
import '../../home/screens/report_user_screen.dart';
import '../../profile/screens/provider_profile_screen.dart';
import 'skill_swap_screens.dart';

/// The one page for a listing: what it is, what it costs, who runs it,
/// when they work and what others thought, with booking one tap away.
///
/// It replaced two older screens that showed the same thing differently
/// (ServiceProfileScreen and ProviderFullDetailScreen).
class ServiceBookingDetailScreen extends StatefulWidget {
  final String providerId;
  final String serviceId;
  final String serviceTitle;
  final String providerName;
  final String? providerPic;

  /// Optional: the card's cover image + a unique Hero tag. When given, the
  /// image glides from the card into this screen's header and is shown
  /// immediately while the rest of the service loads.
  final String? heroImageUrl;
  final String? heroTag;

  /// The listing, when the caller already has it: the page draws at once.
  final Map<String, dynamic>? initialService;

  const ServiceBookingDetailScreen({
    super.key,
    required this.providerId,
    required this.serviceId,
    required this.serviceTitle,
    this.providerName = 'Provider',
    this.providerPic,
    this.heroImageUrl,
    this.heroTag,
    this.initialService,
  });

  @override
  State<ServiceBookingDetailScreen> createState() =>
      _ServiceBookingDetailScreenState();
}

class _ServiceBookingDetailScreenState extends State<ServiceBookingDetailScreen> {
  static const double _heroHeight = 340;
  static const Color _bg = Color(0xFFF7F5F6);
  static const Color _green = Color(0xFF10B981);
  static const Color _gold = Color(0xFFE8A020);

  final ApiService _api = ApiService();
  final ScrollController _scroll = ScrollController();
  final PageController _gallery = PageController();
  final GlobalKey _availabilityKey = GlobalKey();
  final GlobalKey _reviewsKey = GlobalKey();

  bool _loading = true;
  bool _failed = false;
  bool _collapsed = false;
  bool _sharing = false;
  bool _descOpen = false;

  /// Names of the options ticked here; Book Now carries them into the booking.
  final Set<String> _picked = {};
  int _photo = 0;

  String? _me;
  Map<String, dynamic>? _provider;
  Map<String, dynamic>? _service;
  List<dynamic> _services = [];
  List<dynamic> _reviews = [];
  List<dynamic> _week = [];
  Map<String, dynamic> _settings = const {};
  Map<String, dynamic> _payMethods = const {};
  int? _swapsDone;

  double _rating = 0;
  int _reviewCount = 0;
  Map<int, int> _breakdown = {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};

  @override
  void initState() {
    super.initState();
    _service = widget.initialService;
    _scroll.addListener(_onScroll);
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _gallery.dispose();
    super.dispose();
  }

  void _onScroll() {
    final c = _scroll.hasClients &&
        _scroll.offset > _heroHeight - kToolbarHeight - 60;
    if (c != _collapsed) setState(() => _collapsed = c);
  }

  // ── Data ────────────────────────────────────────────────────────────────

  Future<T?> _safe<T>(Future<T> f) async {
    try {
      return await f;
    } catch (_) {
      return null;
    }
  }

  /// Everything is fetched side by side; only the listing itself is needed
  /// to draw the page, the rest fills in as it arrives.
  Future<void> _load() async {
    if (mounted && _failed) setState(() => _failed = false);
    final token = await _safe(_api.storage.read(key: 'jwt_token'));
    final results = await Future.wait<dynamic>([
      _safe(_api.getProviderServices(widget.providerId)),
      _safe(_api.getUserProfile()),
      _safe(_api.getReviews(widget.serviceId)),
      _safe(http
          .get(
            Uri.parse('${_api.baseUrl}/users/schedule/${widget.providerId}'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 15))),
      _safe(_api.getPlatformSettings()),
      _safe(_api.getProviderPaymentMethods(widget.providerId)),
    ]);
    _safe(_api.getSwapsCompleted(widget.providerId)).then((n) {
      if (mounted && n != null) setState(() => _swapsDone = n);
    });
    if (!mounted) return;

    final servicesData = results[0] as Map<String, dynamic>?;
    final me = results[1] as Map<String, dynamic>?;
    final reviewsData = results[2] as Map<String, dynamic>?;
    final scheduleRes = results[3] as http.Response?;
    final settings = results[4] as Map<String, dynamic>?;
    final pay = results[5] as Map<String, dynamic>?;

    setState(() {
      _me = me?['profile']?['id']?.toString();
      _services = (servicesData?['services'] as List?) ?? const [];
      if (_services.isNotEmpty) {
        _service = Map<String, dynamic>.from(_services.firstWhere(
          (s) => '${s['id']}' == widget.serviceId,
          orElse: () => _services.first,
        ));
      }
      _provider = servicesData?['provider_profile'] is Map
          ? Map<String, dynamic>.from(servicesData!['provider_profile'])
          : (_service?['profiles'] is Map
              ? Map<String, dynamic>.from(_service!['profiles'])
              : null);
      if (scheduleRes != null && scheduleRes.statusCode == 200) {
        _week = weekOrDefault((jsonDecode(scheduleRes.body)['schedule'] as List?) ?? const []);
      }
      _settings = settings ?? const {};
      _payMethods = pay ?? const {};

      _reviews = (reviewsData?['reviews'] as List?) ?? const [];
      _breakdown = _normalizeBreakdown(reviewsData?['ratings_breakdown']);
      if (_reviews.isNotEmpty) {
        final sum = _reviews.fold<num>(0, (a, r) => a + ((r['rating'] as num?) ?? 0));
        _rating = sum / _reviews.length;
        _reviewCount = _reviews.length;
      } else {
        // No reviews means no rating ("New"), whatever the listing row says.
        _rating = 0;
        _reviewCount = 0;
      }
      _failed = _service == null;
      _loading = false;
    });
  }

  Map<int, int> _normalizeBreakdown(dynamic raw) {
    final out = {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
    if (raw is Map) {
      raw.forEach((k, v) {
        final key = int.tryParse('$k');
        if (key != null && out.containsKey(key)) {
          out[key] = v is num ? v.toInt() : int.tryParse('$v') ?? 0;
        }
      });
    }
    // Fall back to counting the reviews we have.
    if (out.values.every((v) => v == 0)) {
      for (final r in _reviews) {
        final s = (r['rating'] as num?)?.round();
        if (s != null && out.containsKey(s)) out[s] = out[s]! + 1;
      }
    }
    return out;
  }

  // ── Derived values ──────────────────────────────────────────────────────

  bool get _isMine => _me != null && _me == widget.providerId;
  bool get _canAct => _me != null && !_isMine;

  String get _name =>
      (_provider?['full_name'] ?? widget.providerName).toString();
  String get _pic =>
      (_provider?['profile_picture_url'] ?? widget.providerPic ?? '').toString();

  List<String> get _images {
    final raw = _service?['image_urls'];
    final out = <String>[];
    if (raw is List) {
      for (final img in raw) {
        if (img is String && img.startsWith('http')) out.add(img);
        if (img is List && img.isNotEmpty && img.first is String) {
          out.add(img.first as String);
        }
      }
    }
    if (out.isEmpty && widget.heroImageUrl != null) out.add(widget.heroImageUrl!);
    return out;
  }

  List<Map> get _options =>
      ((_service?['service_options'] as List?) ?? const []).whereType<Map>().toList();

  /// Options are a real choice only for someone who can book this listing.
  bool get _canPick => _options.isNotEmpty && !_isMine;

  List<Map> get _pickedOptions =>
      _options.where((o) => _picked.contains('${o['name']}')).toList();

  bool get _hourly => _service?['pricing_type'] == 'hourly';

  /// Lowest price a customer can pay: the cheapest option, or the base price.
  double? get _fromPrice {
    final prices = _options
        .map((o) => double.tryParse('${o['price']}'))
        .whereType<double>()
        .where((p) => p > 0)
        .toList();
    if (prices.isNotEmpty) return prices.reduce((a, b) => a < b ? a : b);
    return double.tryParse('${_service?['price']}');
  }

  String _money(double v) =>
      '${v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2)} ₾';

  String? get _category {
    final c = _service?['service_categories'] ?? _service?['category'];
    final n = c is Map ? c['name']?.toString() : null;
    return (n == null || n.isEmpty) ? null : n;
  }

  String _fmt(String pattern, DateTime d) {
    final locale = AppLocalizations.of(context).localeName;
    try {
      return DateFormat(pattern, locale).format(d);
    } catch (_) {
      return DateFormat(pattern).format(d);
    }
  }

  Map? _dayRow(DateTime day) {
    final name = DateFormat('EEEE').format(day);
    for (final d in _week) {
      if (d is Map && d['day_of_week'] == name) return d;
    }
    return null;
  }

  bool _works(DateTime day) => _dayRow(day)?['is_active'] == true;

  String _hhmm(dynamic t) {
    final s = '${t ?? ''}';
    return s.length >= 5 ? s.substring(0, 5) : s;
  }

  String _hoursOf(Map row) =>
      '${_hhmm(row['start_time'] ?? '09:00')}–${_hhmm(row['end_time'] ?? '17:00')}';

  DateTime? get _nextWorkingDay {
    final now = tbilisiNow();
    for (var i = 1; i <= 14; i++) {
      final d = DateTime(now.year, now.month, now.day).add(Duration(days: i));
      if (_works(d)) return d;
    }
    return null;
  }

  // ── Actions ─────────────────────────────────────────────────────────────

  void _book([Map? service]) {
    final l10n = AppLocalizations.of(context);
    final s = service ?? _service;
    if (s == null) return;
    HapticFeedback.mediumImpact();
    if (_isMine) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(l10n.providerRestrictedTitle,
              style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
          content: Text(l10n.providerRestrictedBody, style: GoogleFonts.poppins()),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.providerOk,
                  style: GoogleFonts.poppins(color: AppColors.primary)),
            ),
          ],
        ),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookServiceScreen(
          service: s,
          providerName: _name,
          providerPic: _pic.isEmpty ? null : _pic,
          initialOptions: service == null ? _picked.toSet() : const {},
        ),
      ),
    );
  }

  void _ask() {
    final id = _service?['id']?.toString();
    if (id == null) return;
    HapticFeedback.selectionClick();
    EnquiryChatScreen.open(context, id);
  }

  Future<void> _shareToFeed() async {
    if (_sharing) return;
    final l10n = AppLocalizations.of(context);
    HapticFeedback.selectionClick();
    setState(() => _sharing = true);
    try {
      await _api.shareServiceToFeed(widget.serviceId);
      if (mounted) AppToast.info(context, l10n.providerSharedToFeed);
    } catch (_) {
      if (mounted) AppToast.info(context, l10n.providerShareFailed);
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  void _report() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReportUserScreen(
          targetUserId: widget.providerId,
          serviceId: widget.serviceId,
        ),
      ),
    );
  }

  void _openProvider() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProviderProfileScreen(
          providerId: widget.providerId,
          providerName: _name,
          providerPic: _pic.isEmpty ? null : _pic,
        ),
      ),
    );
  }

  void _openOther(Map s) {
    final imgs = s['image_urls'];
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ServiceBookingDetailScreen(
          providerId: widget.providerId,
          serviceId: '${s['id']}',
          serviceTitle: '${s['title'] ?? ''}',
          providerName: _name,
          providerPic: _pic.isEmpty ? null : _pic,
          heroImageUrl: imgs is List && imgs.isNotEmpty ? '${imgs.first}' : null,
          initialService: Map<String, dynamic>.from(s),
        ),
      ),
    );
  }

  void _scrollTo(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(ctx,
        duration: Motion.slow, curve: Motion.curve, alignment: 0.08);
  }

  void _openPhoto(int index) {
    final imgs = _images;
    if (imgs.isEmpty) return;
    Navigator.of(context).push(PageRouteBuilder(
      opaque: false,
      barrierColor: Colors.black,
      pageBuilder: (_, _, _) => _PhotoViewer(images: imgs, initial: index),
      transitionsBuilder: (_, a, _, child) =>
          FadeTransition(opacity: a, child: child),
    ));
  }

  // ── Build ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (_loading && _service == null) return _skeleton();
    if (_failed && _service == null) return _errorState(l10n);

    var i = 0;
    return Scaffold(
      backgroundColor: _bg,
      body: RefreshIndicator(
        color: AppColors.primary,
        edgeOffset: _heroHeight * 0.3,
        onRefresh: _load,
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          slivers: [
            _appBar(l10n),
            SliverToBoxAdapter(
              child: ColoredBox(
                color: _bg,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _headline(l10n).fadeSlideIn(index: i++),
                      const SizedBox(height: 18),
                      _providerCard(l10n).fadeSlideIn(index: i++),
                      if ('${_service?['description'] ?? ''}'.trim().isNotEmpty) ...[
                        const SizedBox(height: 26),
                        _description(l10n).fadeSlideIn(index: i++),
                      ],
                      const SizedBox(height: 26),
                      _prices(l10n).fadeSlideIn(index: i++),
                      const SizedBox(height: 26),
                      _goodToKnow(l10n).fadeSlideIn(index: i++),
                      if (_service?['is_skill_swap_available'] == true && _canAct) ...[
                        const SizedBox(height: 22),
                        _swapCard(l10n, _service!).fadeSlideIn(index: i++),
                      ],
                      const SizedBox(height: 26),
                      KeyedSubtree(
                        key: _availabilityKey,
                        child: _availability(l10n).fadeSlideIn(index: i++),
                      ),
                      const SizedBox(height: 26),
                      KeyedSubtree(
                        key: _reviewsKey,
                        child: _reviewsSection(l10n).fadeSlideIn(index: i++),
                      ),
                      if (_others.isNotEmpty) ...[
                        const SizedBox(height: 26),
                        _moreFromProvider(l10n).fadeSlideIn(index: i++),
                      ],
                      if (_canAct) ...[
                        const SizedBox(height: 18),
                        Center(
                          child: TextButton.icon(
                            onPressed: _report,
                            icon: Icon(Icons.flag_outlined, size: 16, color: Colors.grey[500]),
                            label: Text(l10n.sdReportListing,
                                style: GoogleFonts.poppins(
                                    fontSize: 12.5, color: Colors.grey[600])),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _bottomBar(l10n),
    );
  }

  List<Map> get _others => _services
      .whereType<Map>()
      .where((s) => '${s['id']}' != '${_service?['id']}')
      .toList();

  // ── Header / gallery ────────────────────────────────────────────────────

  Widget _heroWrap(Widget child) =>
      widget.heroTag == null ? child : Hero(tag: widget.heroTag!, child: child);

  Widget _roundBtn({
    required IconData icon,
    required VoidCallback? onTap,
    String? tooltip,
    Widget? child,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Tooltip(
        message: tooltip ?? '',
        child: Pressable(
          onTap: onTap,
          child: AnimatedContainer(
            duration: Motion.medium,
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _collapsed ? const Color(0xFFF2F0F1) : Colors.white.withValues(alpha: 0.92),
              shape: BoxShape.circle,
              boxShadow: _collapsed
                  ? null
                  : [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 10)],
            ),
            child: Center(child: child ?? Icon(icon, size: 20, color: AppColors.textDark)),
          ),
        ),
      ),
    );
  }

  Widget _appBar(AppLocalizations l10n) {
    final imgs = _images;
    final top = MediaQuery.of(context).padding.top;
    return SliverAppBar(
      expandedHeight: _heroHeight,
      pinned: true,
      stretch: true,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      automaticallyImplyLeading: false,
      // Light status bar over the photo, dark once the bar turns white.
      systemOverlayStyle: _collapsed ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      leadingWidth: 60,
      leading: Padding(
        padding: const EdgeInsets.only(left: 12),
        child: Center(
          child: _roundBtn(
            icon: Icons.arrow_back_ios_new_rounded,
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onTap: () => Navigator.maybePop(context),
            child: const Icon(Icons.arrow_back_ios_new_rounded, size: 17, color: AppColors.textDark),
          ),
        ),
      ),
      title: AnimatedOpacity(
        opacity: _collapsed ? 1 : 0,
        duration: Motion.fast,
        child: Text(
          '${_service?['title'] ?? widget.serviceTitle}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(
              fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textDark),
        ),
      ),
      actions: [
        if (_canAct)
          _roundBtn(
            icon: Icons.chat_bubble_outline_rounded,
            tooltip: l10n.enqAskQuestion,
            onTap: _ask,
          ),
        _roundBtn(
          icon: Icons.campaign_outlined,
          tooltip: l10n.sdShareFeed,
          onTap: _sharing ? null : _shareToFeed,
          child: _sharing
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary))
              : null,
        ),
        const SizedBox(width: 10),
      ],
      flexibleSpace: FlexibleSpaceBar(
        stretchModes: const [StretchMode.zoomBackground],
        background: Stack(
          fit: StackFit.expand,
          children: [
            if (imgs.isEmpty)
              _heroWrap(_imagePlaceholder())
            else
              PageView.builder(
                controller: _gallery,
                itemCount: imgs.length,
                onPageChanged: (p) => setState(() => _photo = p),
                itemBuilder: (_, p) {
                  final img = GestureDetector(
                    onTap: () => _openPhoto(p),
                    child: CachedNetworkImage(
                      imageUrl: imgs[p],
                      fit: BoxFit.cover,
                      fadeInDuration: Motion.medium,
                      placeholder: (_, _) => Container(color: const Color(0xFFEDEDF0)),
                      errorWidget: (_, _, _) => _imagePlaceholder(),
                    ),
                  );
                  return p == 0 ? _heroWrap(img) : img;
                },
              ),
            // Soft shade so the round buttons and counter always read.
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0, 0.3, 0.7, 1],
                    colors: [
                      Colors.black.withValues(alpha: 0.42),
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.25),
                    ],
                  ),
                ),
              ),
            ),
            if (imgs.length > 1) ...[
              Positioned(
                bottom: 40,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(imgs.length, (d) {
                    final on = d == _photo;
                    return AnimatedContainer(
                      duration: Motion.medium,
                      curve: Motion.curve,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: on ? 18 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: on ? Colors.white : Colors.white.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    );
                  }),
                ),
              ),
              Positioned(
                right: 16,
                bottom: 36,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.photo_library_outlined, size: 13, color: Colors.white),
                    const SizedBox(width: 5),
                    Text('${_photo + 1}/${imgs.length}',
                        style: GoogleFonts.poppins(
                            fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.white)),
                  ]),
                ),
              ),
            ],
            // The page's rounded top edge, drawn over the photo so it sits
            // above the gallery rather than underneath it.
            Positioned(
              left: 0,
              right: 0,
              bottom: -1,
              height: 25,
              child: IgnorePointer(
                child: Container(
                  decoration: const BoxDecoration(
                    color: _bg,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                  ),
                ),
              ),
            ),
            SizedBox(height: top),
          ],
        ),
      ),
    );
  }

  Widget _imagePlaceholder() => Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.primary.withValues(alpha: 0.85), AppColors.primaryBright],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Icon(Icons.auto_awesome_rounded,
            size: 64, color: Colors.white.withValues(alpha: 0.5)),
      );

  // ── Sections ────────────────────────────────────────────────────────────

  Widget _chip(String text, {IconData? icon, Color? color}) {
    final c = color ?? AppColors.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 13, color: c), const SizedBox(width: 4)],
        Text(text,
            style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600, color: c)),
      ]),
    );
  }

  Widget _stars(double value, {double size = 15}) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(5, (k) {
          final fill = (value - k).clamp(0.0, 1.0);
          return Icon(
            fill >= 0.75
                ? Icons.star_rounded
                : fill >= 0.25
                    ? Icons.star_half_rounded
                    : Icons.star_outline_rounded,
            size: size,
            color: fill >= 0.25 ? Colors.amber : Colors.grey[350],
          );
        }),
      );

  Widget _headline(AppLocalizations l10n) {
    final s = _service ?? const {};
    final from = _fromPrice;
    final location = '${s['location_text'] ?? ''}'.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(spacing: 6, runSpacing: 6, children: [
          if (_category != null) _chip(_category!, icon: Icons.local_offer_outlined),
          if (s['is_skill_swap_available'] == true)
            _chip(l10n.swapOpenToSwapTitle, icon: Icons.swap_horiz_rounded, color: _gold),
        ]),
        const SizedBox(height: 10),
        Text(
          '${s['title'] ?? widget.serviceTitle}',
          style: GoogleFonts.poppins(
            fontSize: 23,
            height: 1.25,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 8),
        Pressable(
          onTap: () => _scrollTo(_reviewsKey),
          haptic: false,
          pressedScale: 0.98,
          child: Row(children: [
            _stars(_rating),
            const SizedBox(width: 6),
            Text(
              _reviewCount == 0 ? l10n.sdNew : _rating.toStringAsFixed(1),
              style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            if (_reviewCount > 0) ...[
              const SizedBox(width: 4),
              Text('· ${l10n.providerReviewsCount(_reviewCount)}',
                  style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[600])),
            ],
          ]),
        ),
        const SizedBox(height: 6),
        Row(children: [
          Icon(Icons.place_outlined, size: 16, color: Colors.grey[600]),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              location.isNotEmpty ? location : l10n.providerOnlineRemote,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[700]),
            ),
          ),
        ]),
        if (from != null && from > 0) ...[
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _options.length > 1 ? l10n.sdFromPrice(_money(from)) : _money(from),
                style: GoogleFonts.poppins(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              if (_hourly && _options.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 3),
                  child: Text(l10n.serviceHourlyRate,
                      style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[600])),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _card({required Widget child, EdgeInsets? padding, Color? color}) => Container(
        width: double.infinity,
        padding: padding ?? const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color ?? Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.045),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: child,
      );

  Widget _title(String text, {Widget? trailing}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          Expanded(
            child: Text(text,
                style: GoogleFonts.poppins(
                    fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textDark)),
          ),
          if (trailing != null) trailing,
        ]),
      );

  Widget _providerCard(AppLocalizations l10n) {
    final since = DateTime.tryParse('${_provider?['created_at'] ?? ''}');
    final stat = <Widget>[
      _miniStat(
        _reviewCount == 0 ? '—' : _rating.toStringAsFixed(1),
        l10n.sdStatRating,
        Icons.star_rounded,
        Colors.amber,
      ),
      _miniStat('${_services.length}', l10n.sdStatServices, Icons.grid_view_rounded,
          AppColors.primary),
      _miniStat('${_swapsDone ?? 0}', l10n.sdStatSwaps, Icons.swap_horiz_rounded, _gold),
    ];
    return _card(
      child: Column(children: [
        Pressable(
          onTap: _openProvider,
          pressedScale: 0.98,
          child: Row(children: [
            Stack(clipBehavior: Clip.none, children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: const Color(0xFFEDEDF0),
                backgroundImage: _pic.isNotEmpty ? CachedNetworkImageProvider(_pic) : null,
                child: _pic.isEmpty
                    ? Text(_name.isEmpty ? '?' : _name[0].toUpperCase(),
                        style: GoogleFonts.poppins(
                            fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.primary))
                    : null,
              ),
              Positioned(
                right: -1,
                bottom: -1,
                child: Container(
                  width: 15,
                  height: 15,
                  decoration: BoxDecoration(
                    color: _works(tbilisiNow()) ? _green : Colors.grey[400],
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2.5),
                  ),
                ),
              ),
            ]),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l10n.sdYourProvider,
                    style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.grey[500])),
                Row(children: [
                  Flexible(
                    child: Text(_name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(fontSize: 16.5, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 5),
                  NationalityFlag(_provider?['nationality'] as String?, size: 17),
                ]),
                if (since != null)
                  Text(l10n.sdMemberSince(_fmt('MMM yyyy', since)),
                      style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600])),
              ]),
            ),
            Icon(Icons.chevron_right_rounded, color: Colors.grey[400]),
          ]),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: _bg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              for (var k = 0; k < stat.length; k++) ...[
                if (k > 0) Container(width: 1, height: 28, color: Colors.grey[300]),
                Expanded(child: stat[k]),
              ],
            ],
          ),
        ),
        if ('${_provider?['bio'] ?? ''}'.trim().isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            '${_provider!['bio']}'.trim(),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(fontSize: 13, height: 1.5, color: Colors.grey[700]),
          ),
        ],
        if (_canAct) ...[
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _openProvider,
                icon: const Icon(Icons.person_outline_rounded, size: 18),
                label: Text(l10n.sdViewProfile,
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13)),
                style: _outlined(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _ask,
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 17),
                label: Text(l10n.sdAskShort,
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13)),
                style: _outlined(),
              ),
            ),
          ]),
        ],
      ]),
    );
  }

  ButtonStyle _outlined() => OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: BorderSide(color: AppColors.primary.withValues(alpha: 0.25), width: 1.3),
        padding: const EdgeInsets.symmetric(vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      );

  Widget _miniStat(String value, String label, IconData icon, Color color) => Column(
        children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 4),
            Text(value, style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700)),
          ]),
          Text(label, style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey[600])),
        ],
      );

  Widget _description(AppLocalizations l10n) {
    final text = '${_service?['description'] ?? ''}'.trim();
    final long = text.length > 220;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _title(l10n.providerDescription),
      AnimatedSize(
        duration: Motion.medium,
        curve: Motion.curve,
        alignment: Alignment.topCenter,
        child: Text(
          text,
          maxLines: _descOpen || !long ? null : 4,
          overflow: _descOpen || !long ? null : TextOverflow.fade,
          style: GoogleFonts.poppins(fontSize: 14, height: 1.65, color: Colors.grey[800]),
        ),
      ),
      if (long)
        TextButton(
          onPressed: () => setState(() => _descOpen = !_descOpen),
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: const Size(0, 34),
            foregroundColor: AppColors.primary,
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(_descOpen ? l10n.sdShowLess : l10n.sdReadMore,
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13)),
            AnimatedRotation(
              turns: _descOpen ? 0.5 : 0,
              duration: Motion.medium,
              child: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
            ),
          ]),
        ),
    ]);
  }

  Widget _prices(AppLocalizations l10n) {
    final opts = _options;
    final base = double.tryParse('${_service?['price']}');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _title(l10n.sdPricesTitle),
      if (_canPick)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(l10n.sdFactOptions,
              style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[600])),
        ),
      if (_canPick)
        for (final o in opts) _optionTile(l10n, o)
      else
        _card(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Column(children: [
            if (opts.isEmpty)
              _priceRow(
                '${_service?['title'] ?? ''}',
                _hourly ? l10n.sdFactHourlySub : l10n.sdFactFixedSub,
                base == null ? l10n.providerPriceVaries : '${_money(base)}${_hourly ? ' ${l10n.serviceHourlyRate}' : ''}',
                last: true,
              )
            else
              for (var k = 0; k < opts.length; k++)
                _priceRow(
                  '${opts[k]['name'] ?? ''}',
                  optionNote(opts[k]),
                  optionPriceText(l10n, opts[k]),
                  last: k == opts.length - 1,
                ),
          ]),
        ),
    ]);
  }

  /// One option the customer can tick, styled like the booking page's list.
  Widget _optionTile(AppLocalizations l10n, Map opt) {
    final name = '${opt['name'] ?? ''}';
    final on = _picked.contains(name);
    return Semantics(
      button: true,
      checked: on,
      child: Pressable(
        pressedScale: 0.98,
        onTap: () => setState(() => on ? _picked.remove(name) : _picked.add(name)),
        child: AnimatedContainer(
          duration: Motion.fast,
          curve: Motion.curve,
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: on
                ? Color.alphaBlend(AppColors.primary.withValues(alpha: 0.06), Colors.white)
                : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: on ? AppColors.primary : Colors.grey.shade300,
              width: on ? 1.5 : 1,
            ),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AnimatedContainer(
              duration: Motion.fast,
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: on ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                    color: on ? AppColors.primary : Colors.grey.shade400, width: 1.5),
              ),
              child: on
                  ? const Icon(Icons.check_rounded, size: 15, color: Colors.white).popIn()
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(child: _priceText(name, optionNote(opt))),
            const SizedBox(width: 10),
            _priceAmount(optionPriceText(l10n, opt)),
          ]),
        ),
      ),
    );
  }

  Widget _priceText(String name, String? note) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(name, style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600)),
        if (note != null && note.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(note,
                style: GoogleFonts.poppins(
                    fontSize: 12, height: 1.4, color: Colors.grey[600])),
          ),
      ]);

  Widget _priceAmount(String price) => Text(price,
      style: GoogleFonts.poppins(
          fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primary));

  /// A price that is only information: no tick, nothing to tap.
  Widget _priceRow(String name, String? note, String price, {bool last = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: last ? null : Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: _priceText(name, note)),
        const SizedBox(width: 10),
        _priceAmount(price),
      ]),
    );
  }

  Widget _goodToKnow(AppLocalizations l10n) {
    final s = _service ?? const {};
    final type = '${s['service_type'] ?? ''}';
    final location = '${s['location_text'] ?? ''}'.trim();
    final cancelHours = num.tryParse('${_settings['free_cancellation_hours'] ?? ''}');
    final pay = [
      if (_payMethods['cash'] == true) l10n.payMethodCash,
      if (_payMethods['card'] == true) l10n.payMethodCard,
      if (_payMethods['transfer'] == true) l10n.payMethodTransfer,
    ];

    String? whereTitle;
    IconData whereIcon = Icons.place_outlined;
    if (type.contains('Both')) {
      whereTitle = l10n.sdFactBoth;
      whereIcon = Icons.home_work_outlined;
    } else if (type.contains('HS') || type.toLowerCase().contains('home')) {
      whereTitle = l10n.sdFactHome;
      whereIcon = Icons.home_outlined;
    } else if (type.contains('OS') || type.toLowerCase().contains('outdoor')) {
      whereTitle = l10n.sdFactOutdoor;
      whereIcon = Icons.park_outlined;
    }

    // The options above already say this, so only single-price listings do.
    final facts = <(IconData, String, String)>[
      if (_options.isEmpty)
        _hourly
            ? (Icons.timer_outlined, l10n.sdFactHourly, l10n.sdFactHourlySub)
            : (Icons.sell_outlined, l10n.sdFactFixed, l10n.sdFactFixedSub),
      (whereIcon, whereTitle ?? l10n.sdFactWhere,
          location.isNotEmpty ? location : l10n.bookingAddressInChat),
      (Icons.verified_outlined, l10n.sdFactConfirm, l10n.sdFactConfirmSub(_name)),
      if (cancelHours != null && cancelHours > 0)
        (Icons.event_available_outlined, l10n.sdFactCancel,
            l10n.sdFactCancelSub(cancelHours.toInt())),
      (Icons.handshake_outlined, l10n.sdFactPay,
          pay.isEmpty ? l10n.sdFactPaySub : pay.join(' · ')),
    ];

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _title(l10n.sdGoodToKnow),
      for (var k = 0; k < facts.length; k++)
        _fact(facts[k].$1, facts[k].$2, facts[k].$3, last: k == facts.length - 1),
    ]);
  }

  /// Plain text on the page, on purpose: a card or a coloured icon tile here
  /// looked like a button.
  Widget _fact(IconData icon, String title, String sub, {bool last = false}) => Padding(
        padding: EdgeInsets.only(bottom: last ? 0 : 16),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 20, color: Colors.grey[600]),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: GoogleFonts.poppins(
                      fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textDark)),
              Text(sub,
                  style: GoogleFonts.poppins(
                      fontSize: 12.5, height: 1.45, color: Colors.grey[600])),
            ]),
          ),
        ]),
      );

  Widget _availability(AppLocalizations l10n) {
    final now = tbilisiNow();
    final today = DateTime(now.year, now.month, now.day);
    final todayRow = _dayRow(today);
    final next = _nextWorkingDay;
    final worksToday = todayRow?['is_active'] == true;

    final Widget status;
    if (_week.isEmpty) {
      status = Text(l10n.sdNoSchedule(_name),
          style: GoogleFonts.poppins(fontSize: 13, height: 1.45, color: Colors.grey[700]));
    } else {
      status = Row(children: [
        Pulse(
          active: worksToday,
          child: Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: worksToday ? _green : Colors.grey[400],
              shape: BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            worksToday
                ? l10n.sdAvailableToday(_hoursOf(todayRow!))
                : next != null
                    ? '${l10n.sdNotToday} · ${l10n.sdNextDay(_fmt('EEE d MMM', next))}'
                    : l10n.sdNotToday,
            style: GoogleFonts.poppins(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: worksToday ? const Color(0xFF047857) : Colors.grey[800],
            ),
          ),
        ),
      ]);
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _title(l10n.providerTabAvailability),
      _card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          status,
          if (_week.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              children: List.generate(7, (k) {
                final d = today.add(Duration(days: k));
                final row = _dayRow(d);
                final on = row?['is_active'] == true;
                final isToday = k == 0;
                return Expanded(
                  child: Pressable(
                    onTap: on && _canAct ? () => _book() : null,
                    child: AnimatedContainer(
                      duration: Motion.medium,
                      margin: const EdgeInsets.symmetric(horizontal: 2.5),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: isToday && on
                            ? AppColors.primary
                            : on
                                ? AppColors.primary.withValues(alpha: 0.07)
                                : const Color(0xFFF3F3F5),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(children: [
                        Text(
                          _fmt('EEE', d),
                          maxLines: 1,
                          overflow: TextOverflow.clip,
                          style: GoogleFonts.poppins(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: isToday && on ? Colors.white70 : Colors.grey[600],
                          ),
                        ),
                        Text(
                          '${d.day}',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: isToday && on
                                ? Colors.white
                                : on
                                    ? AppColors.textDark
                                    : Colors.grey[400],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: on ? (isToday ? Colors.white : _green) : Colors.transparent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ]),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 8),
            // Weekly hours, Monday first.
            ...List.generate(7, (k) {
              final monday = today.subtract(Duration(days: today.weekday - 1));
              final d = monday.add(Duration(days: k));
              final row = _dayRow(d);
              final on = row?['is_active'] == true;
              final isToday = d == today;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  SizedBox(
                    width: 110,
                    child: Text(
                      _fmt('EEEE', d),
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                        color: isToday ? AppColors.primary : AppColors.textDark,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    on ? _hoursOf(row!) : l10n.sdDayOff,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                      color: on ? AppColors.textDark : Colors.grey[400],
                    ),
                  ),
                ]),
              );
            }),
          ],
        ]),
      ),
    ]);
  }

  Widget _reviewsSection(AppLocalizations l10n) {
    if (_reviews.isEmpty) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _title(l10n.providerTabReviews),
        _card(
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.rate_review_outlined, color: AppColors.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l10n.providerNoReviews,
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 2),
                Text(l10n.providerBeFirstReview(50),
                    style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600])),
              ]),
            ),
          ]),
        ),
      ]);
    }

    final total = _breakdown.values.fold<int>(0, (a, b) => a + b);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _title(
        l10n.providerTabReviews,
        trailing: _reviews.length > 3
            ? TextButton(
                onPressed: _allReviews,
                style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                child: Text(l10n.sdSeeAll,
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13)),
              )
            : null,
      ),
      _card(
        child: Row(children: [
          Column(children: [
            Text(_rating.toStringAsFixed(1),
                style: GoogleFonts.poppins(fontSize: 38, fontWeight: FontWeight.w800, height: 1.1)),
            _stars(_rating, size: 14),
            const SizedBox(height: 4),
            Text(l10n.providerReviewsCount(_reviewCount),
                style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.grey[600])),
          ]),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              children: [5, 4, 3, 2, 1].map((star) {
                final share = total == 0 ? 0.0 : (_breakdown[star] ?? 0) / total;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2.5),
                  child: Row(children: [
                    SizedBox(
                      width: 12,
                      child: Text('$star',
                          style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey[700])),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: share),
                          duration: const Duration(milliseconds: 900),
                          curve: Motion.curve,
                          builder: (_, v, _) => LinearProgressIndicator(
                            value: v,
                            minHeight: 7,
                            backgroundColor: const Color(0xFFEFEFF2),
                            valueColor: const AlwaysStoppedAnimation(Colors.amber),
                          ),
                        ),
                      ),
                    ),
                  ]),
                );
              }).toList(),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 12),
      ..._reviews.take(3).map((r) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _reviewTile(l10n, r),
          )),
      if (_reviews.length > 3)
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: _allReviews,
            style: _outlined(),
            child: Text(l10n.sdSeeAllReviews(_reviews.length),
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13)),
          ),
        ),
    ]);
  }

  Widget _reviewTile(AppLocalizations l10n, dynamic r) {
    final user = r['profiles'];
    final pic = '${user?['profile_picture_url'] ?? ''}';
    final name = '${user?['full_name'] ?? l10n.providerUserFallback}';
    final date = DateTime.tryParse('${r['created_at'] ?? ''}');
    final comment = '${r['comment'] ?? ''}'.trim();
    return _card(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: const Color(0xFFEDEDF0),
            backgroundImage: pic.isNotEmpty ? CachedNetworkImageProvider(pic) : null,
            child: pic.isEmpty
                ? Text(name.isEmpty ? '?' : name[0].toUpperCase(),
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.primary))
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                  child: Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13.5)),
                ),
                if (r['verified'] == true) ...[
                  const SizedBox(width: 4),
                  const Icon(Icons.verified_rounded, size: 14, color: AppColors.primary),
                ],
              ]),
              Row(children: [
                _stars(((r['rating'] as num?) ?? 0).toDouble(), size: 12),
                if (date != null) ...[
                  const SizedBox(width: 6),
                  Text(_fmt('d MMM yyyy', date),
                      style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey[500])),
                ],
              ]),
            ]),
          ),
        ]),
        if (comment.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(comment,
              style: GoogleFonts.poppins(fontSize: 13, height: 1.5, color: Colors.grey[800])),
        ],
      ]),
    );
  }

  void _allReviews() {
    final l10n = AppLocalizations.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        maxChildSize: 0.95,
        minChildSize: 0.4,
        builder: (ctx, controller) => Container(
          decoration: const BoxDecoration(
            color: _bg,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: ListView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(children: [
                Text(l10n.providerTabReviews,
                    style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w700)),
                const Spacer(),
                const Icon(Icons.star_rounded, color: Colors.amber, size: 20),
                Text(' ${_rating.toStringAsFixed(1)} · ${l10n.providerReviewsCount(_reviewCount)}',
                    style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[700])),
              ]),
              const SizedBox(height: 14),
              for (var k = 0; k < _reviews.length; k++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _reviewTile(l10n, _reviews[k]).cascadeIn(k),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _moreFromProvider(AppLocalizations l10n) {
    final list = _others;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _title(l10n.sdMoreFrom(_name.split(' ').first)),
      SizedBox(
        height: 214,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (_, k) {
            final s = list[k];
            final imgs = s['image_urls'];
            final img = imgs is List && imgs.isNotEmpty && imgs.first is String ? imgs.first as String : '';
            final opts = (s['service_options'] as List?) ?? const [];
            final price = double.tryParse('${s['price']}');
            return Pressable(
              onTap: () => _openOther(s),
              child: SizedBox(
                width: 160,
                child: _card(
                  padding: EdgeInsets.zero,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                      child: SizedBox(
                        height: 112,
                        width: double.infinity,
                        child: img.isEmpty
                            ? _imagePlaceholder()
                            : CachedNetworkImage(
                                imageUrl: img,
                                fit: BoxFit.cover,
                                errorWidget: (_, _, _) => _imagePlaceholder(),
                              ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${s['title'] ?? ''}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                                fontSize: 13, fontWeight: FontWeight.w600, height: 1.3)),
                        const SizedBox(height: 4),
                        Text(
                          opts.isNotEmpty
                              ? l10n.providerPriceVaries
                              : price == null
                                  ? ''
                                  : _money(price),
                          style: GoogleFonts.poppins(
                              fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary),
                        ),
                      ]),
                    ),
                  ]),
                ),
              ),
            ).cascadeIn(k);
          },
        ),
      ),
    ]);
  }

  /// "Open to a skill swap": propose trading one of my services for this one.
  Widget _swapCard(AppLocalizations l10n, Map service) {
    final images = service['image_urls'];
    final img = images is List && images.isNotEmpty ? images.first?.toString() : null;
    final done = _swapsDone ?? 0;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF7E6), Color(0xFFFFFBF2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _gold.withValues(alpha: 0.35)),
      ),
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(color: _gold, shape: BoxShape.circle),
          child: const Icon(Icons.swap_horiz_rounded, color: Colors.white, size: 24),
        ).popIn(delay: 200.ms),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l10n.swapOpenToSwapTitle,
                style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 14)),
            const SizedBox(height: 2),
            Text(
              done > 0 ? l10n.swapCompletedCount(done) : l10n.swapOpenToSwapBody,
              style: GoogleFonts.poppins(fontSize: 12, color: Colors.black54, height: 1.35),
            ),
          ]),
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
                  (_category ?? service['title'] ?? l10n.swapServiceFallback).toString(),
              initialTargetCoverImageUrl: img,
              initialTargetServiceId: service['id']?.toString(),
              initialTargetProviderId: widget.providerId,
              initialTargetProviderName: _name,
              initialTargetServiceTitle: (service['title'] ?? l10n.swapServiceFallback).toString(),
              initialTargetProviderPic: _pic.isEmpty ? null : _pic,
            ),
          ),
          style: chunky(ElevatedButton.styleFrom(
            backgroundColor: _gold,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          )),
          child: Text(l10n.swapProposeCta,
              style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 13)),
        ),
      ]),
    );
  }

  // ── Bottom bar ──────────────────────────────────────────────────────────

  Widget? _bottomBar(AppLocalizations l10n) {
    if (_service == null) return null;
    final picked = _canPick ? _pickedOptions : const <Map>[];
    // Same sum as the booking page's total.
    final from = picked.isEmpty
        ? _fromPrice
        : picked.fold<double>(0, (sum, o) => sum + (double.tryParse('${o['price']}') ?? 0));
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  picked.isNotEmpty
                      ? l10n.bkSelectedCount(picked.length)
                      : _options.length > 1
                          ? l10n.sdStartingAt
                          : l10n.servicePrice,
                  style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.grey[600]),
                ),
                Text(
                  from == null || from <= 0
                      ? l10n.providerPriceVaries
                      : '${_money(from)}${_hourly && _options.isEmpty ? ' ${l10n.serviceHourlyRate}' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                      fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.textDark),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            height: 54,
            child: ElevatedButton(
              onPressed: _isMine ? null : () => _book(),
              style: chunky(ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                disabledBackgroundColor: Colors.grey[300],
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 26),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              )),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(
                  _isMine ? l10n.sdYourListing : l10n.providerBookNow,
                  style: GoogleFonts.poppins(
                    color: _isMine ? Colors.grey[600] : Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 15.5,
                  ),
                ),
                if (!_isMine) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 19),
                ],
              ]),
            ),
          ),
        ]),
      ),
    ).animate().slideY(begin: 1, end: 0, duration: Motion.slow, curve: Motion.curve);
  }

  // ── Loading & error ─────────────────────────────────────────────────────

  Widget _skeleton() {
    final top = MediaQuery.of(context).padding.top;
    return Scaffold(
      backgroundColor: _bg,
      body: Stack(children: [
        Column(children: [
          SizedBox(
            height: _heroHeight,
            width: double.infinity,
            child: widget.heroImageUrl != null
                ? _heroWrap(CachedNetworkImage(
                    imageUrl: widget.heroImageUrl!,
                    fit: BoxFit.cover,
                    errorWidget: (_, _, _) => _imagePlaceholder(),
                  ))
                : Shimmer(child: Container(color: const Color(0xFFEDEDF0))),
          ),
          Expanded(
            child: Shimmer(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
                  SkeletonBox(width: 90, height: 22, radius: 20),
                  SizedBox(height: 12),
                  SkeletonBox(width: 260, height: 26),
                  SizedBox(height: 10),
                  SkeletonBox(width: 180, height: 16),
                  SizedBox(height: 22),
                  SkeletonBox(height: 120, radius: 20),
                  SizedBox(height: 22),
                  SkeletonBox(height: 14),
                  SizedBox(height: 8),
                  SkeletonBox(height: 14),
                  SizedBox(height: 8),
                  SkeletonBox(width: 220, height: 14),
                ]),
              ),
            ),
          ),
        ]),
        Positioned(
          left: 12,
          top: top + 8,
          child: _roundBtn(
            icon: Icons.arrow_back_ios_new_rounded,
            onTap: () => Navigator.maybePop(context),
            child: const Icon(Icons.arrow_back_ios_new_rounded, size: 17, color: AppColors.textDark),
          ),
        ),
      ]),
    );
  }

  Widget _errorState(AppLocalizations l10n) => Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(backgroundColor: _bg, elevation: 0),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.wifi_off_rounded, size: 56, color: Colors.grey[400]).popIn(),
              const SizedBox(height: 14),
              Text(l10n.sdLoadFailed,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: () {
                  setState(() => _loading = true);
                  _load();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(l10n.sdTryAgain, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
              ),
            ]),
          ),
        ),
      );
}

/// Full-screen, swipeable, pinch-to-zoom photos.
class _PhotoViewer extends StatefulWidget {
  final List<String> images;
  final int initial;
  const _PhotoViewer({required this.images, required this.initial});

  @override
  State<_PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<_PhotoViewer> {
  late final PageController _pc = PageController(initialPage: widget.initial);
  late int _i = widget.initial;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        PageView.builder(
          controller: _pc,
          itemCount: widget.images.length,
          onPageChanged: (p) => setState(() => _i = p),
          itemBuilder: (_, p) => InteractiveViewer(
            minScale: 1,
            maxScale: 4,
            child: Center(
              child: CachedNetworkImage(imageUrl: widget.images[p], fit: BoxFit.contain),
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(children: [
              IconButton(
                icon: const Icon(Icons.close_rounded, color: Colors.white, size: 28),
                onPressed: () => Navigator.pop(context),
              ),
              const Spacer(),
              Text('${_i + 1} / ${widget.images.length}',
                  style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
              const SizedBox(width: 16),
            ]),
          ),
        ),
      ]),
    );
  }
}
