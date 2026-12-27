import 'package:flutter/material.dart';
import 'package:lifekit_frontend/core/widgets/motion.dart';
import 'package:lifekit_frontend/core/widgets/app_lottie.dart';
import 'package:lifekit_frontend/core/widgets/celebrate.dart';
import 'package:lifekit_frontend/core/widgets/chunky.dart';
import '../../../core/utils/tbilisi_time.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/utils/error_handler.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/store_rules.dart';
import '../../../core/widgets/service_action_sheet.dart';
import 'skill_swap_screens.dart';
import 'swap_detail_screen.dart';
import '../widgets/swap_wants.dart';
import 'service_booking_detail_screen.dart';
import '../../provider/screens/subscription_plans_screen.dart';
import 'package:lifekit_frontend/core/services/app_cache.dart';

const _kGold = Color(0xFFE8A020);
const _kDark = Color(0xFF0A0A14);
const _kNavy = Color(0xFF1A1A2E);

class SkillSwapDashboardScreen extends StatefulWidget {
  const SkillSwapDashboardScreen({super.key});

  @override
  State<SkillSwapDashboardScreen> createState() =>
      _SkillSwapDashboardScreenState();
}

class _SkillSwapDashboardScreenState extends State<SkillSwapDashboardScreen>
    with TickerProviderStateMixin {
  final ApiService _apiService = ApiService();

  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;
  late AnimationController _glowCtrl;
  late Animation<double> _glowAnim;

  List<dynamic> _incoming = [];
  List<dynamic> _outgoing = [];
  List<dynamic> _swappable = [];
  bool _isLoading = true;
  String? _currentUserId;

  int get _pendingIncoming => _myTurn.length;
  List<dynamic> get _myTurn => [
        ..._incoming.where((s) => s['status'] == 'pending' && s['my_turn'] != false),
        ..._outgoing.where((s) => s['status'] == 'pending' && s['my_turn'] == true),
      ];
  int get _pendingOutgoing =>
      [..._incoming, ..._outgoing].where((s) => s['status'] == 'pending' && s['my_turn'] == false).length;
  int get _activeSwaps =>
      // Accepted swaps are stored as 'accepted' ('confirmed' is a booking status).
      _incoming.where((s) => s['status'] == 'accepted').length +
      _outgoing.where((s) => s['status'] == 'accepted').length;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(
      begin: 0.94,
      end: 1.06,
    ).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _glowAnim = Tween<double>(
      begin: 8.0,
      end: 22.0,
    ).animate(CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut));
    _load();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _glowCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _apiService.getIncomingSwaps(),
        _apiService.getOutgoingSwaps(),
        _apiService.getPopularServices(),
        _apiService.getUserProfile(),
      ]);
      if (!mounted) return;
      setState(() {
        _incoming = results[0] as List<dynamic>;
        _outgoing = results[1] as List<dynamic>;
        _swappable = (results[2] as List<dynamic>)
            .where((s) => s['is_skill_swap_available'] == true)
            .take(12)
            .toList();
        _currentUserId = (results[3] as Map<String, dynamic>)['profile']?['id']
            ?.toString();
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleSwapAction(String swapId, String action) async {
    try {
      if (action == 'accept') {
        await _apiService.acceptSwap(swapId);
      } else {
        await _apiService.declineSwap(swapId);
      }
      _load();
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        if (action == 'accept') {
          Celebrate.show(context, title: l10n.swapAcceptedToast, anim: AppAnim.handshake);
        } else {
          AppToast.info(context, l10n.swapDeclinedToast);
        }
      }
    } catch (e) {
      if (mounted) {
        AppToast.error(context, appErrorMessage(context, e));
      }
    }
  }

  // ───────────────────────────────────────────────────────────────
  // BUILD
  // ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      body: RefreshIndicator(
        onRefresh: () {
        AppCache.instance.clear(); // a pull means fresh data
        return _load();
      },
        color: _kGold,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            _buildHeroAppBar(),
            if (_isLoading)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator(color: _kGold)),
              )
            else
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildStatsRow(),
                      const SizedBox(height: 20),
                      _buildWantsCard().fadeSlideIn(index: 1),
                      const SizedBox(height: 24),
                      _buildAiMatchCta(),
                      if (_pendingIncoming > 0) ...[
                        const SizedBox(height: 28),
                        _buildPendingSection(),
                      ],
                      if (_active.isNotEmpty) ...[
                        const SizedBox(height: 28),
                        _buildActiveSection(),
                      ],
                      const SizedBox(height: 24),
                      _buildBrowseBoardCard(),
                      if (_swappable.isNotEmpty) ...[
                        const SizedBox(height: 28),
                        _buildSwappableSection(),
                      ],
                      const SizedBox(height: 28),
                      _buildHowItWorks(),
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ── HERO APP BAR ───────────────────────────────────────────────
  SliverAppBar _buildHeroAppBar() {
    return SliverAppBar(
      expandedHeight: 220,
      pinned: true,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      backgroundColor: _kDark,
      leading: IconButton(
        icon: const Icon(
          Icons.arrow_back_ios_new_rounded,
          color: Colors.white,
          size: 20,
        ),
        onPressed: () => Navigator.pop(context),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [_kDark, _kNavy, Color(0xFF0D1B2A)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              // Decorative dots
              _dot(30, 25, 5), _dot(340, 45, 8), _dot(60, 150, 4),
              _dot(300, 115, 6), _dot(175, 18, 4), _dot(260, 175, 5),
              _dot(110, 80, 3), _dot(200, 190, 7),
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 50),
                    AnimatedBuilder(
                      animation: _glowAnim,
                      builder: (_, child) => Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: _kGold.withOpacity(0.45),
                              blurRadius: _glowAnim.value,
                              spreadRadius: 3,
                            ),
                          ],
                        ),
                        child: child,
                      ),
                      child: ScaleTransition(
                        scale: _pulseAnim,
                        child: Container(
                          width: 70,
                          height: 70,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [_kGold, Color(0xFFD97706)],
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.swap_horiz_rounded,
                            color: Colors.white,
                            size: 36,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      AppLocalizations.of(context).txSkillSwapHub,
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppLocalizations.of(context).txTradeSkillsBuildYourWorld,
                      style: GoogleFonts.poppins(
                        color: Colors.white54,
                        fontSize: 12,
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
  }

  Widget _dot(double left, double top, double size) => Positioned(
    left: left,
    top: top,
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.07),
        shape: BoxShape.circle,
      ),
    ),
  );

  // ── STATS ROW ─────────────────────────────────────────────────
  Widget _buildStatsRow() {
    return Row(
      children: [
        _statCard(
          AppLocalizations.of(context).swapStatYourTurn,
          _pendingIncoming,
          Icons.call_received_rounded,
          _kGold,
          highlight: _pendingIncoming > 0,
        ),
        const SizedBox(width: 12),
        _statCard(
          AppLocalizations.of(context).swapStatWaiting,
          _pendingOutgoing,
          Icons.call_made_rounded,
          const Color(0xFF3B82F6),
        ),
        const SizedBox(width: 12),
        _statCard(
          AppLocalizations.of(context).swapStatActive,
          _activeSwaps,
          Icons.swap_horiz_rounded,
          const Color(0xFF22C55E),
        ),
      ],
    );
  }

  Widget _statCard(
    String label,
    int count,
    IconData icon,
    Color color, {
    bool highlight = false,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const SwapBoardScreen(initialTab: 1)),
        ).then((_) => _load()),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: highlight
                ? Border.all(color: color.withOpacity(0.45), width: 1.5)
                : null,
            boxShadow: [
              BoxShadow(
                color: highlight
                    ? color.withOpacity(0.14)
                    : Colors.black.withOpacity(0.05),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(height: 8),
              Text(
                '$count',
                style: GoogleFonts.poppins(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.black87,
                ),
              ),
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  color: Colors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── AI MATCH CTA ───────────────────────────────────────────────
  Widget _buildAiMatchCta() {
    return GestureDetector(
      onTap: () => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const SkillSwapBottomSheet(),
      ).then((_) => _load()),
      child: AnimatedBuilder(
        animation: _glowAnim,
        builder: (_, child) => Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_kDark, _kNavy],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: _kNavy.withOpacity(0.4),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: child,
        ),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_kGold, Color(0xFFD97706)],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _kGold.withOpacity(0.5),
                    blurRadius: 14,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context).txFindMyAiMatch,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppLocalizations.of(context).txAiRanksTheBestSwapPartners,
                    style: GoogleFonts.poppins(
                      color: Colors.white54,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_forward_ios_rounded,
                color: Colors.white70,
                size: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── PENDING PROPOSALS ─────────────────────────────────────────
  Widget _buildPendingSection() {
    final pending = _myTurn;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: const BoxDecoration(
                    color: _kGold,
                    shape: BoxShape.circle,
                  ),
                ),
                Text(
                  AppLocalizations.of(context).txPendingProposals,
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SwapBoardScreen(initialTab: 1)),
              ).then((_) => _load()),
              child: Text(
                AppLocalizations.of(context).txSeeAll,
                style: GoogleFonts.poppins(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...pending.take(3).map((swap) => _buildPendingCard(swap)),
      ],
    );
  }

  /// Agreed swaps with sessions still to come, soonest first.
  List<dynamic> get _active {
    final list = [..._incoming, ..._outgoing].where((s) => s['status'] == 'accepted').toList();
    DateTime next(dynamic s) {
      final times = [s['booking'], s['reverse_booking']]
          .whereType<Map>()
          .where((b) => b['status'] == 'booked' || b['status'] == 'awaiting_confirmation')
          .map((b) => DateTime.tryParse('${b['scheduled_time']}'))
          .whereType<DateTime>()
          .toList()
        ..sort();
      return times.isEmpty ? DateTime(9999) : times.first;
    }
    list.sort((a, b) => next(a).compareTo(next(b)));
    return list;
  }

  Widget _buildActiveSection() {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.only(right: 8),
            decoration: const BoxDecoration(color: Color(0xFF22C55E), shape: BoxShape.circle),
          ),
          Text(l10n.swapActiveTitle, style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 10),
        ..._active.take(3).map((s) {
          final other = (s['my_role'] == 'proposer' ? s['target_user'] : s['proposer']) as Map? ?? {};
          final sessions = [s['booking'], s['reverse_booking']].whereType<Map>().toList();
          final done = sessions.where((b) => b['status'] == 'completed').length;
          final upcoming = sessions
              .where((b) => b['status'] == 'booked')
              .map((b) => DateTime.tryParse('${b['scheduled_time']}')?.toLocal())
              .whereType<DateTime>()
              .toList()
            ..sort();
          final pic = '${other['profile_picture_url'] ?? ''}';
          return GestureDetector(
            onTap: () => _openSwap(s),
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF22C55E).withOpacity(0.25)),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 3))],
              ),
              child: Row(children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: const Color(0xFFECFDF5),
                  backgroundImage: pic.isNotEmpty ? CachedNetworkImageProvider(pic) : null,
                  child: pic.isEmpty ? const Icon(Icons.person_rounded, color: Color(0xFF059669)) : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${other['full_name'] ?? ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13.5)),
                    Text(
                      upcoming.isNotEmpty
                          ? l10n.swapNextSession(DateFormat('EEE d MMM · HH:mm', locale).format(toTbilisi(upcoming.first)))
                          : l10n.swapSessionsDone(done, sessions.length),
                      style: GoogleFonts.poppins(fontSize: 12, color: Colors.black54),
                    ),
                  ]),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: const Color(0xFFECFDF5), borderRadius: BorderRadius.circular(10)),
                  child: Text('$done/${sessions.length}',
                      style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w700, color: const Color(0xFF059669))),
                ),
                const Icon(Icons.chevron_right_rounded, color: Colors.black26),
              ]),
            ),
          );
        }),
      ],
    );
  }

  Future<void> _openSwap(dynamic swap) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SwapDetailScreen(swapId: '${swap['id']}')),
    );
    _load();
  }

  /// "I'm looking for" — edit right here; matches update straight away.
  Widget _buildWantsCard() {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kGold.withValues(alpha: 0.25)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(color: _kGold.withValues(alpha: 0.14), shape: BoxShape.circle),
                child: const Icon(Icons.manage_search_rounded, color: _kGold, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.swapWantsTitle, style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700)),
                    Text(l10n.swapWantsSub, style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey[600])),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const SwapWantsEditor(),
        ],
      ),
    );
  }

  Widget _buildPendingCard(dynamic swap) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _openSwap(swap),
        child: _buildPendingCardBody(swap),
      );

  Widget _buildPendingCardBody(dynamic swap) {
    final mine = swap['my_role'] == 'proposer';
    final proposer = (mine ? swap['target_user'] : swap['proposer']) ?? {};
    final name = (proposer['full_name'] ?? 'LifeKit').toString();
    final pic = proposer['profile_picture_url']?.toString();
    final offerTitle = (swap['proposer_service']?['title'] ?? AppLocalizations.of(context).aiCardService)
        .toString();
    final wantTitle =
        (swap['target_category_name'] ??
                swap['target_service']?['title'] ??
                AppLocalizations.of(context).aiCardService)
            .toString();
    final score = ((swap['ai_match_score'] ?? 0) as num).toInt();
    final swapId = swap['id']?.toString() ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kGold.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: Colors.grey[200],
                backgroundImage: (pic != null && pic.isNotEmpty)
                    ? CachedNetworkImageProvider(pic)
                    : null,
                child: (pic == null || pic.isEmpty)
                    ? Text(
                        name.isNotEmpty ? name[0].toUpperCase() : '?',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _chip(AppLocalizations.of(context).swapChipOffers(offerTitle), const Color(0xFF3B82F6)),
                        _chip(AppLocalizations.of(context).swapChipWants(wantTitle), _kGold),
                      ],
                    ),
                  ],
                ),
              ),
              if (score > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _scoreColor(score).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$score%',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _scoreColor(score),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _handleSwapAction(swapId, 'decline'),
                  style: chunky(OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.redAccent),
                    foregroundColor: Colors.redAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  )),
                  child: Text(
                    AppLocalizations.of(context).skillSwapDecline,
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _handleSwapAction(swapId, 'accept'),
                  style: chunky(ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF22C55E),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    elevation: 0,
                  )),
                  child: Text(
                    AppLocalizations.of(context).txAccept,
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      label,
      style: GoogleFonts.poppins(
        fontSize: 9,
        color: color,
        fontWeight: FontWeight.w600,
      ),
      overflow: TextOverflow.ellipsis,
      maxLines: 1,
    ),
  );

  Color _scoreColor(int score) {
    if (score >= 80) return const Color(0xFF22C55E);
    if (score >= 60) return AppColors.primary;
    return _kGold;
  }

  // ── BROWSE BOARD CARD ─────────────────────────────────────────
  Widget _buildBrowseBoardCard() {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SwapBoardScreen()),
      ).then((_) => _load()),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.primary.withOpacity(0.9), AppColors.primary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.35),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.explore_rounded,
                color: Colors.white,
                size: 26,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context).txBrowseTheSwapBoard,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    AppLocalizations.of(context).txSeeAllOpenSwapProposalsPost,
                    style: GoogleFonts.poppins(
                      color: Colors.white70,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: Colors.white70,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  // ── SWAPPABLE SERVICES ────────────────────────────────────────
  Widget _buildSwappableSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context).hcSwappableServices,
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  AppLocalizations.of(context).txServicesOpenToSkillTrading,
                  style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 200,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: _swappable.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => Builder(builder: (_) {
              final s = _swappable[i];
              final title = (s['title'] ?? 'Service').toString();
              final rawImages = s['image_urls'];
              final img = (rawImages is List && rawImages.isNotEmpty)
                  ? rawImages[0]?.toString()
                  : null;
              final sId = s['id']?.toString();
              final pId = s['provider_id']?.toString();
              final providerName = (s['profiles']?['full_name'] ?? 'Provider')
                  .toString();
              final isOwn = pId != null && pId == _currentUserId;

              return GestureDetector(
                onTap: () {
                  if (isOwn) {
                    AppToast.info(context, AppLocalizations.of(context).homeMyServiceBadge);
                    return;
                  }
                  if (sId == null || pId == null) return;
                  showServiceActionSheet(
                    context: context,
                    serviceTitle: title,
                    providerName: providerName,
                    coverImageUrl: img,
                    isSwappable: true,
                    preferSwap: true,
                    onBook: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ServiceBookingDetailScreen(
                          serviceId: sId,
                          providerId: pId,
                          providerName: providerName,
                          providerPic: s['profiles']?['profile_picture_url'],
                          serviceTitle: title,
                        ),
                      ),
                    ),
                    onSwap: () => showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => SkillSwapBottomSheet(
                        initialTargetCategoryId: s['category_id']?.toString(),
                        initialTargetCategoryName:
                            (s['service_categories']?['name'] ?? title)
                                .toString(),
                        initialTargetCoverImageUrl: img,
                        initialTargetServiceId: sId,
                        initialTargetProviderId: pId,
                        initialTargetProviderName: providerName,
                        initialTargetServiceTitle: title,
                        initialTargetProviderPic:
                            s['profiles']?['profile_picture_url']?.toString(),
                      ),
                    ),
                  );
                },
                child: Opacity(
                  opacity: isOwn ? 0.75 : 1.0,
                  child: Container(
                    width: 140,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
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
                                top: Radius.circular(16),
                              ),
                              child: img != null
                                  ? CachedNetworkImage(
                                      imageUrl: img,
                                      height: 90,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                    )
                                  : Container(
                                      height: 90,
                                      color: Colors.grey[200],
                                      child: const Icon(
                                        Icons.image,
                                        color: Colors.grey,
                                      ),
                                    ),
                            ),
                            Positioned(
                              top: 6,
                              left: 7,
                              child: isOwn
                                  ? _buildYourServiceBadge()
                                  : Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            Color(0xFF22C55E),
                                            Color(0xFF16A34A),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(20),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(
                                              0xFF22C55E,
                                            ).withOpacity(0.4),
                                            blurRadius: 6,
                                          ),
                                        ],
                                      ),
                                      child: Text(
                                        AppLocalizations.of(context).hcSwap,
                                        style: GoogleFonts.poppins(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(9, 8, 9, 4),
                          child: Text(
                            title,
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(9, 0, 9, 0),
                          child: Text(
                            AppLocalizations.of(context).swapNoMoney,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const Spacer(),
                        // ✨ AI Pitch button
                        GestureDetector(
                          onTap: () => _showAiPitchDialog(
                            targetServiceTitle: title,
                            targetUserName: providerName,
                          ),
                          child: Container(
                            margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [_kNavy, _kDark],
                              ),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Center(
                              child: Text(
                                AppLocalizations.of(context).txAiPitch,
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).cascadeIn(i),
          ),
        ),
      ],
    );
  }

  Widget _buildYourServiceBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6366F1), Color(0xFF4F46E5)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withOpacity(0.45),
            blurRadius: 6,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.person_rounded, color: Colors.white, size: 9),
          const SizedBox(width: 3),
          Text(
            AppLocalizations.of(context).swapYoursLabel,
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

  // ── AI PITCH DIALOG ───────────────────────────────────────────
  void _showAiPitchDialog({
    required String targetServiceTitle,
    required String targetUserName,
  }) {
    final myServiceCtrl = TextEditingController();
    String? generatedProposal;
    bool isGenerating = false;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          Future<void> generate() async {
            final myTitle = myServiceCtrl.text.trim();
            if (myTitle.isEmpty) return;
            setDialogState(() => isGenerating = true);
            try {
              final proposal = await _apiService.generateSwapProposal(
                myServiceTitle: myTitle,
                targetServiceTitle: targetServiceTitle,
                targetUserName: targetUserName,
              );
              setDialogState(() {
                generatedProposal = proposal;
                isGenerating = false;
              });
            } catch (e) {
              setDialogState(() => isGenerating = false);
              if (e is UpgradeRequiredException && ctx.mounted && mounted) {
                Navigator.pop(ctx);
                if (!StoreRules.showUpgrades) {
                  AppToast.info(context, AppLocalizations.of(context).featureNotAvailable);
                  return;
                }
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const SubscriptionPlansScreen(),
                  ),
                );
                return;
              }
              if (mounted) {
                AppToast.error(context, AppLocalizations.of(context).msgProposalFailed);
              }
            }
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            actionsPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            title: Row(
              children: [
                const Text('\u2728', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 8),
                Text(
                  AppLocalizations.of(context).txAiPitchGenerator,
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      _chip(AppLocalizations.of(context).swapChipTo(targetUserName), _kNavy),
                      _chip(AppLocalizations.of(context).swapChipService(targetServiceTitle), _kGold),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    AppLocalizations.of(context).txWhatServiceAreYouOffering,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: myServiceCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      hintText: AppLocalizations.of(context).hcSwapSkillHint,
                      hintStyle: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    style: GoogleFonts.poppins(fontSize: 13),
                  ),
                  if (generatedProposal != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F9FF),
                        border: Border.all(
                          color: AppColors.primary.withOpacity(0.3),
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        generatedProposal!,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          height: 1.55,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              if (generatedProposal != null)
                TextButton.icon(
                  icon: const Icon(Icons.copy_rounded, size: 14),
                  label: Text(
                    AppLocalizations.of(context).txCopy,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Colors.black54,
                    ),
                  ),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: generatedProposal!));
                    Navigator.pop(ctx);
                    AppToast.info(context, AppLocalizations.of(context).hcCopied);
                  },
                ),
              ElevatedButton(
                onPressed: isGenerating ? null : generate,
                style: chunky(ElevatedButton.styleFrom(
                  backgroundColor: _kDark,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                )),
                child: isGenerating
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(
                        generatedProposal == null
                            ? 'Generate \u2728'
                            : 'Regenerate \u2728',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ── HOW IT WORKS ──────────────────────────────────────────────
  Widget _buildHowItWorks() {
    final l10n = AppLocalizations.of(context);
    final steps = [
      [
        '1',
        l10n.swapHowDiscover,
        l10n.swapHowDiscoverText,
      ],
      [
        '2',
        l10n.swapHowPropose,
        l10n.swapHowProposeText,
      ],
      [
        '3',
        l10n.swapHowSwap,
        l10n.swapHowSwapText,
      ],
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.help_outline_rounded,
                size: 16,
                color: Colors.black54,
              ),
              const SizedBox(width: 8),
              Text(
                AppLocalizations.of(context).txHowSkillSwapWorks,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...steps.map(
            (step) => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                      color: _kDark,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        step[0],
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          step[1],
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          step[2],
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: Colors.grey[600],
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
