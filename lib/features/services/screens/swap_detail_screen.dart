import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/error_handler.dart';
import '../../../core/utils/time_ago.dart';
import '../../../core/widgets/app_lottie.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/celebrate.dart';
import '../../../core/widgets/chunky.dart';
import '../../../core/widgets/motion.dart';
import '../../../l10n/app_localizations.dart';
import '../../bookings/screens/booking_tracking_screen.dart';
import '../../bookings/widgets/dispute_sheets.dart';
import '../../home/screens/chat_detail_screen.dart';
import '../../profile/screens/provider_profile_screen.dart';
import '../widgets/swap_terms_sheet.dart';
import '../widgets/swap_wants.dart';

const _kGold = Color(0xFFE8A020);
const _kBlue = Color(0xFF3B82F6);
const _kDark = Color(0xFF0F172A);
const _kNavy = Color(0xFF1E293B);

/// One skill swap, start to finish: both halves (what, when, where, how
/// long), the other person, the back-and-forth, and every action — accept,
/// counter, ask for something else, decline, cancel, message.
class SwapDetailScreen extends StatefulWidget {
  final String swapId;
  const SwapDetailScreen({super.key, required this.swapId});

  @override
  State<SwapDetailScreen> createState() => _SwapDetailScreenState();
}

class _SwapDetailScreenState extends State<SwapDetailScreen> with SingleTickerProviderStateMixin {
  final _api = ApiService();
  final _msg = TextEditingController();
  late final AnimationController _spin;
  Map<String, dynamic>? _swap;
  String? _error;
  bool _busy = false;
  bool _sendingMsg = false;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();
    _load();
  }

  @override
  void dispose() {
    _spin.dispose();
    _msg.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final s = await _api.getSwapRequest(widget.swapId);
      if (!mounted) return;
      setState(() {
        _swap = s.isEmpty ? null : s;
        _error = s.isEmpty ? AppLocalizations.of(context).swapNotFound : null;
      });
      _checkReportWindows();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = appErrorMessage(context, e));
    }
  }

  // ── Viewer-relative helpers ──────────────────────────────────────────────
  Map get _s => _swap ?? const {};
  bool get _iAmProposer => _s['my_role'] == 'proposer';
  String get _mine => _iAmProposer ? 'proposer' : 'target';
  String get _theirs => _iAmProposer ? 'target' : 'proposer';
  Map get _meCard => (_s['${_mine}_card'] as Map?) ?? {};
  Map get _themCard => (_s['${_theirs}_card'] as Map?) ?? {};
  String get _theirFirst {
    final n = '${_themCard['full_name'] ?? ''}'.trim();
    return n.isEmpty ? AppLocalizations.of(context).swapUnknown : n.split(' ').first;
  }

  String get _status => '${_s['status'] ?? 'pending'}';
  bool get _myTurn => _s['my_turn'] == true;
  Map? _svc(String side) => _s['${side}_service'] as Map?;
  // booking_id = proposer's half; reverse_booking_id = target's half.
  String? _bookingIdFor(String side) => (side == 'proposer' ? _s['booking_id'] : _s['reverse_booking_id'])?.toString();
  Map? _bookingFor(String side) => (side == 'proposer' ? _s['booking'] : _s['reverse_booking']) as Map?;

  /// Fields the other person changed in their latest counter (highlighted).
  Set<String> get _freshChanges {
    final events = (_s['events'] as List?) ?? const [];
    for (final e in events.reversed) {
      final k = '${e['kind']}';
      if (k == 'countered' || k == 'asked_instead') {
        if (e['actor_id'] == _meCard['id']) return {};
        return ((e['changes'] as Map?) ?? {}).keys.map((x) => '$x').toSet();
      }
      if (k == 'proposed' || k == 'accepted') return {};
    }
    return {};
  }

  // ── Actions ──────────────────────────────────────────────────────────────
  Future<void> _run(Future<void> Function() fn) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await fn();
    } catch (e) {
      if (mounted) AppToast.error(context, appErrorMessage(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    await _load();
  }

  Future<void> _accept() async {
    final l10n = AppLocalizations.of(context);
    String? targetService;
    // A category-only offer: the target picks which service they give.
    if (_s['target_service_id'] == null && !_iAmProposer) {
      targetService = await _pickMyService();
      if (targetService == null) return;
    }
    final ok = await _confirm(l10n.swapAcceptTitle, l10n.swapAcceptBody(_theirFirst), l10n.swapAcceptCta);
    if (!ok) return;
    await _run(() async {
      await _api.acceptSwap(widget.swapId, targetServiceId: targetService);
      if (mounted) Celebrate.show(context, title: l10n.swapAcceptedToast, message: l10n.swapAcceptedSub, anim: AppAnim.handshake);
    });
  }

  Future<String?> _pickMyService() {
    final l10n = AppLocalizations.of(context);
    final svcs = ((_meCard['services'] as List?) ?? []).cast<Map>();
    return showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          children: [
            Text(l10n.swapPickYourService, style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (final s in svcs)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: _thumb(s, 44),
                title: Text('${s['title']}', style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600)),
                onTap: () => Navigator.pop(ctx, '${s['id']}'),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _counter({bool askInstead = false}) async {
    final l10n = AppLocalizations.of(context);
    final sent = await showSwapTermsSheet(context, Map<String, dynamic>.from(_s), askInstead: askInstead);
    if (sent && mounted) {
      AppToast.success(context, askInstead ? l10n.swapAskedToast(_theirFirst) : l10n.swapCounterSentToast(_theirFirst));
      await _load();
    }
  }

  Future<void> _decline() async {
    final l10n = AppLocalizations.of(context);
    final reason = await _reasonSheet(
      title: l10n.swapDeclineTitle,
      reasons: [l10n.swapReasonNotInterested, l10n.swapReasonBadTime, l10n.swapReasonTooFar, l10n.swapReasonOther],
      cta: l10n.swapDecline,
    );
    if (reason == null) return;
    await _run(() async {
      await _api.declineSwap(widget.swapId, reason: reason);
      if (mounted) AppToast.info(context, l10n.swapDeclinedToast);
    });
  }

  Future<void> _cancel() async {
    final l10n = AppLocalizations.of(context);
    final reason = await _reasonSheet(
      title: _status == 'accepted' ? l10n.swapCancelAcceptedTitle : l10n.swapCancelOfferTitle,
      body: _status == 'accepted' ? l10n.swapCancelAcceptedBody(_theirFirst) : null,
      reasons: [l10n.swapReasonCantMakeIt, l10n.swapReasonChangedMind, l10n.swapReasonFoundOther, l10n.swapReasonOther],
      cta: l10n.swapCancelCta,
    );
    if (reason == null) return;
    await _run(() async {
      await _api.cancelSwap(widget.swapId, reason: reason);
      if (mounted) AppToast.info(context, l10n.swapCancelledToast);
    });
  }

  /// Report a problem on one session: on my half (I give) the other person
  /// didn't come; on theirs, the session didn't happen as agreed.
  Future<void> _reportSession(String side) async {
    final id = _bookingIdFor(side);
    if (id == null) return;
    final ok = await showReportProblemSheet(context, id, asProvider: side == _mine);
    if (!ok || !mounted) return;
    AppToast.success(context, AppLocalizations.of(context).disputeSubmitted);
    await _load();
  }

  /// Sessions whose report window is open, as the server says (it uses the
  /// admin's dispute window setting).
  final Map<String, bool> _reportOpen = {};

  bool _sessionStarted(Map? b) {
    if (b == null) return false;
    final st = '${b['status']}';
    if (st != 'booked' && st != 'awaiting_confirmation') return false;
    final at = b['scheduled_time'] != null ? parseApiDate(b['scheduled_time']) : null;
    return at != null && !DateTime.now().isBefore(at);
  }

  Future<void> _checkReportWindows() async {
    for (final side in const ['proposer', 'target']) {
      final b = _bookingFor(side);
      final id = _bookingIdFor(side);
      if (id == null || !_sessionStarted(b)) continue;
      try {
        final d = await _api.getBookingDispute(id);
        if (mounted) setState(() => _reportOpen[id] = d['can_open'] == true);
      } catch (_) {}
    }
  }

  /// A session can be reported from its start until the report window closes.
  bool _canReport(Map? booking) {
    if (!_sessionStarted(booking)) return false;
    return _reportOpen['${booking!['id']}'] == true;
  }

  /// When one side's listing usually costs much more (2x+), say so, so
  /// people can balance the swap with the session length.
  String? get _priceGap {
    num? price(String side) => num.tryParse('${_svc(side)?['price'] ?? ''}');
    final mine = price(_mine);
    final theirs = price(_theirs);
    if (mine == null || theirs == null || mine <= 0 || theirs <= 0) return null;
    if (math.max(mine, theirs) < 2 * math.min(mine, theirs)) return null;
    String gel(num v) => v == v.roundToDouble() ? '${v.toInt()} ₾' : '${v.toStringAsFixed(2)} ₾';
    return AppLocalizations.of(context).swapPriceGapTip(gel(mine), gel(theirs));
  }

  bool get _canCancel => _s['can_cancel'] != false && (_status == 'pending' || _status == 'accepted');

  Future<void> _sendMessage() async {
    final text = _msg.text.trim();
    if (text.isEmpty || _sendingMsg) return;
    setState(() => _sendingMsg = true);
    try {
      final masked = await _api.sendSwapNote(widget.swapId, text);
      _msg.clear();
      if (masked && mounted) AppToast.info(context, AppLocalizations.of(context).enqContactHidden);
      if (mounted) FocusScope.of(context).unfocus();
      await _load();
    } catch (e) {
      if (mounted) AppToast.error(context, appErrorMessage(context, e));
    } finally {
      if (mounted) setState(() => _sendingMsg = false);
    }
  }

  Future<void> _openSession(String side, {bool chat = false}) async {
    final id = _bookingIdFor(side);
    if (id == null) return;
    try {
      final booking = await _api.getBookingById(id);
      if (!mounted) return;
      // I'm the provider of my own half, the client of theirs.
      final isClient = side != _mine;
      final other = _themCard;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => chat
              ? ChatDetailScreen(
                  otherUser: {
                    'id': other['id'],
                    'full_name': other['full_name'],
                    'profile_picture_url': other['profile_picture_url'],
                  },
                  bookings: [booking],
                )
              : BookingTrackingScreen(booking: booking, isClient: isClient),
        ),
      );
      await _load();
    } catch (e) {
      if (mounted) AppToast.error(context, appErrorMessage(context, e));
    }
  }

  Future<bool> _confirm(String title, String body, String cta) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        content: Text(body, style: GoogleFonts.poppins(height: 1.45)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(AppLocalizations.of(context).cancel)),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
            child: Text(cta),
          ),
        ],
      ),
    );
    return ok == true;
  }

  /// Reason picker; returns the chosen reason text ('' if skipped) or null.
  Future<String?> _reasonSheet({required String title, String? body, required List<String> reasons, required String cta}) {
    final l10n = AppLocalizations.of(context);
    String? picked;
    final other = TextEditingController();
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.fromLTRB(20, 18, 20, 16 + MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: GoogleFonts.poppins(fontSize: 17, fontWeight: FontWeight.w700)),
              if (body != null) ...[
                const SizedBox(height: 6),
                Text(body, style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[700], height: 1.4)),
              ],
              const SizedBox(height: 12),
              Text(l10n.swapReasonOptional, style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600])),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final r in reasons)
                    ChoiceChip(
                      label: Text(r, style: GoogleFonts.poppins(fontSize: 12.5)),
                      selected: picked == r,
                      showCheckmark: false,
                      selectedColor: Colors.red.withValues(alpha: 0.1),
                      side: BorderSide(color: picked == r ? Colors.red.shade300 : Colors.grey.shade300),
                      onSelected: (_) => set(() => picked = picked == r ? null : r),
                    ),
                ],
              ),
              if (picked == l10n.swapReasonOther) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: other,
                  maxLength: 200,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: l10n.swapReasonOtherHint,
                    counterText: '',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(
                    ctx,
                    picked == null ? '' : (picked == l10n.swapReasonOther ? other.text.trim() : picked!),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red[600],
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(cta, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Center(child: Text(l10n.swapKeepIt, style: GoogleFonts.poppins(color: Colors.grey[700]))),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Build ────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (_swap == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.swapDetailTitle)),
        body: Center(
          child: _error == null
              ? const CircularProgressIndicator(color: _kGold)
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.swap_horiz_rounded, size: 48, color: Colors.grey[400]),
                      const SizedBox(height: 12),
                      Text(_error!, textAlign: TextAlign.center, style: GoogleFonts.poppins(color: Colors.grey[700])),
                      const SizedBox(height: 12),
                      OutlinedButton(onPressed: () {
                        setState(() => _error = null);
                        _load();
                      }, child: Text(l10n.retry)),
                    ],
                  ),
                ),
        ),
      );
    }

    final open = _status == 'pending' || _status == 'accepted';
    final fresh = _freshChanges;
    final myMins = (_s['${_mine}_minutes'] as num?)?.toInt();
    final theirMins = (_s['${_theirs}_minutes'] as num?)?.toInt();
    final unfair = myMins != null && theirMins != null && math.max(myMins, theirMins) >= 2 * math.min(myMins, theirMins);
    final atHome = ['provider', 'client'].contains(_s['${_mine}_place_type']) || ['provider', 'client'].contains(_s['${_theirs}_place_type']);

    final children = <Widget>[
      _hero(l10n),
      const SizedBox(height: 16),
      _halfCard(l10n, side: _mine, give: true, fresh: fresh).fadeSlideIn(index: 1),
      _swapArrow(),
      _halfCard(l10n, side: _theirs, give: false, fresh: fresh).fadeSlideIn(index: 2),
      if (unfair && open) ...[
        const SizedBox(height: 12),
        _tip(Icons.balance_rounded, const Color(0xFFB45309), const Color(0xFFFFF7E6),
            l10n.swapFairnessTip(swapMinutesLabel(l10n, myMins), swapMinutesLabel(l10n, theirMins))),
      ],
      if (open && _priceGap != null) ...[
        const SizedBox(height: 12),
        _tip(Icons.payments_outlined, const Color(0xFF6D28D9), const Color(0xFFF5F3FF), _priceGap!),
      ],
      if (atHome && open && ((_meCard['swaps_completed'] ?? 0) == 0 || (_themCard['swaps_completed'] ?? 0) == 0)) ...[
        const SizedBox(height: 12),
        _tip(Icons.shield_outlined, const Color(0xFF0F766E), const Color(0xFFE6FFFA), l10n.swapSafetyTip),
      ],
      const SizedBox(height: 16),
      _personCard(l10n).fadeSlideIn(index: 3),
      const SizedBox(height: 16),
      _timeline(l10n).fadeSlideIn(index: 4),
      if (open) ...[
        const SizedBox(height: 12),
        _composer(l10n),
      ],
      const SizedBox(height: 16),
      if (_status == 'pending' && !_myTurn) _waitingActions(l10n),
      if (_status == 'accepted') _acceptedActions(l10n),
      if (_status == 'partial')
        _tip(Icons.incomplete_circle_rounded, const Color(0xFFB45309), const Color(0xFFFFF7E6), l10n.swapPartialHint),
      if (_status == 'expired')
        _tip(Icons.timer_off_rounded, Colors.grey.shade700, const Color(0xFFF3F4F6), l10n.swapExpiredHint(_theirFirst)),
      const SizedBox(height: 24),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        backgroundColor: _kDark,
        foregroundColor: Colors.white,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: Text(l10n.swapDetailTitle, style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 17)),
        actions: [
          if (open)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded),
              onSelected: (v) {
                if (v == 'cancel') _cancel();
                if (v == 'wants') showSwapWantsSheet(context);
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'wants', child: Text(l10n.swapEditMyWants)),
                if (_canCancel)
                PopupMenuItem(
                  value: 'cancel',
                  child: Text(_status == 'accepted' ? l10n.swapCancelSwap : l10n.swapCancelOffer, style: const TextStyle(color: Colors.red)),
                ),
              ],
            ),
        ],
      ),
      body: RefreshIndicator(
        color: _kGold,
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          children: children,
        ),
      ),
      bottomNavigationBar: (_status == 'pending' && _myTurn) ? _turnBar(l10n) : null,
    );
  }

  // ── Hero: both people, spinning swap icon, status ────────────────────────
  Widget _hero(AppLocalizations l10n) {
    final (label, color, icon) = switch (_status) {
      'pending' when _myTurn => (l10n.swapStatusYourTurn, _kGold, Icons.touch_app_rounded),
      'pending' => (l10n.swapStatusWaiting(_theirFirst), const Color(0xFF93C5FD), Icons.hourglass_top_rounded),
      'accepted' => (l10n.swapStatusOn, const Color(0xFF34D399), Icons.handshake_rounded),
      'completed' => (l10n.swapStatusDone, const Color(0xFF34D399), Icons.verified_rounded),
      'partial' => (l10n.swapStatusPartialLong, const Color(0xFFFBBF24), Icons.incomplete_circle_rounded),
      'declined' => (l10n.swapStatusDeclined, const Color(0xFFFCA5A5), Icons.do_not_disturb_alt_rounded),
      'expired' => (l10n.swapStatusExpired, Colors.white54, Icons.timer_off_rounded),
      _ => (l10n.swapStatusCancelled, const Color(0xFFFCA5A5), Icons.cancel_rounded),
    };
    final expires = _s['expires_at'] != null ? parseApiDate(_s['expires_at']) : null;
    final round = (_s['round'] as num?)?.toInt() ?? 1;
    final reason = '${_s['cancel_reason'] ?? _s['decline_reason'] ?? ''}'.trim();

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [_kDark, _kNavy, Color(0xFF0D1B2A)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: _kDark.withValues(alpha: 0.25), blurRadius: 18, offset: const Offset(0, 8))],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _avatarCol(_meCard, l10n.swapYou),
              const SizedBox(width: 18),
              AnimatedBuilder(
                animation: _spin,
                builder: (_, child) => Transform.rotate(
                  angle: _status == 'pending' ? _spin.value * 2 * math.pi : 0,
                  child: child,
                ),
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [_kGold, Color(0xFFD97706)]),
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: _kGold.withValues(alpha: 0.5), blurRadius: 16, spreadRadius: 1)],
                  ),
                  child: const Icon(Icons.swap_horiz_rounded, color: Colors.white, size: 28),
                ),
              ),
              const SizedBox(width: 18),
              _avatarCol(_themCard, _theirFirst),
            ],
          ),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Container(
              key: ValueKey(label),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: color.withValues(alpha: 0.5)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 16, color: color),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(label, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                  ),
                ],
              ),
            ),
          ),
          if (_status == 'pending') ...[
            const SizedBox(height: 8),
            Text(
              [
                if (round > 1) l10n.swapRound(round),
                if (expires != null && expires.isAfter(DateTime.now())) l10n.swapExpiresIn(_until(l10n, expires)),
              ].join(' · '),
              style: GoogleFonts.poppins(color: Colors.white60, fontSize: 11.5),
            ),
          ],
          if ((_status == 'cancelled' || _status == 'declined') && reason.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('“$reason”', textAlign: TextAlign.center, style: GoogleFonts.poppins(color: Colors.white70, fontSize: 12, fontStyle: FontStyle.italic)),
          ],
        ],
      ),
    );
  }

  String _until(AppLocalizations l10n, DateTime t) {
    final d = t.difference(DateTime.now());
    if (d.inHours >= 48) return l10n.swapDays(d.inDays);
    if (d.inHours >= 1) return l10n.swapHours(d.inHours);
    return l10n.swapMinutes(math.max(1, d.inMinutes));
  }

  Widget _avatarCol(Map p, String label) {
    final pic = p['profile_picture_url'] as String?;
    final name = '${p['full_name'] ?? '?'}';
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(2.5),
          decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [_kGold, Color(0xFFFCD34D)])),
          child: CircleAvatar(
            radius: 30,
            backgroundColor: _kNavy,
            backgroundImage: pic != null && pic.isNotEmpty ? CachedNetworkImageProvider(pic) : null,
            child: pic == null || pic.isEmpty
                ? Text(name.isNotEmpty ? name[0].toUpperCase() : '?', style: GoogleFonts.poppins(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700))
                : null,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          width: 90,
          child: Text(label, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }

  Widget _swapArrow() => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Center(
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: Colors.grey.shade200)),
            child: const Icon(Icons.swap_vert_rounded, color: _kGold, size: 20),
          ),
        ),
      );

  // ── A half: what, when, where, how long (+ its session once agreed) ─────
  Widget _halfCard(AppLocalizations l10n, {required String side, required bool give, required Set<String> fresh}) {
    final svc = _svc(side);
    final color = give ? _kGold : _kBlue;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final timeRaw = _s['${side}_time'];
    final time = timeRaw != null ? parseApiDate(timeRaw) : null;
    final mins = (_s['${side}_minutes'] as num?)?.toInt();
    final placeType = _s['${side}_place_type'] as String?;
    final place = '${_s['${side}_place'] ?? ''}'.trim();
    final booking = _bookingFor(side);
    bool isNew(String f) => fresh.contains('${side}_$f');

    // 'provider' = giver's place. If I give, the giver is me.
    String placeText() {
      final giverMe = side == _mine;
      final base = switch (placeType) {
        'provider' => giverMe ? l10n.swapAtYourPlace : l10n.swapAtTheirPlace(_theirFirst),
        'client' => giverMe ? l10n.swapAtTheirPlace(_theirFirst) : l10n.swapAtYourPlace,
        'online' => l10n.swapPlaceOnline,
        'meet' => l10n.swapPlaceMeet,
        _ => l10n.swapPlaceTbd,
      };
      return place.isEmpty ? base : '$base · $place';
    }

    final categoryName = _s['target_category_name'];
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(give ? Icons.north_east_rounded : Icons.south_west_rounded, size: 14, color: color),
                      const SizedBox(width: 4),
                      Text(give ? l10n.swapYouGive : l10n.swapYouGet(_theirFirst),
                          style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
                    ],
                  ),
                ),
                const Spacer(),
                if (booking != null) _sessionPill(l10n, '${booking['status']}'),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _thumb(svc, 64),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              svc?['title'] ?? (categoryName != null ? l10n.swapAnyIn(categoryName) : l10n.swapNotChosen),
                              style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700, height: 1.25),
                            ),
                          ),
                          if (isNew('service_id')) _newBadge(l10n),
                        ],
                      ),
                      if (svc?['price'] != null && num.tryParse('${svc!['price']}') != null && num.parse('${svc['price']}') > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(l10n.swapUsuallyCosts('${svc['price']}'),
                              style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.grey[600])),
                        ),
                      if ('${svc?['description'] ?? ''}'.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text('${svc!['description']}', maxLines: 2, overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[700], height: 1.35)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Column(
              children: [
                _factRow(Icons.event_rounded,
                    time == null ? l10n.swapTimeTbd : DateFormat('EEEE d MMMM · HH:mm', locale).format(time), isNew('time')),
                _factRow(Icons.timelapse_rounded, mins == null ? l10n.swapLengthTbd : swapMinutesLabel(l10n, mins), isNew('minutes')),
                _factRow(_placeIcon(placeType), placeText(), isNew('place_type') || isNew('place')),
              ],
            ),
          ),
          if (booking != null && _status != 'cancelled')
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _openSession(side, chat: true),
                      icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                      label: Text(l10n.swapChat, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                      style: chunky(OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: BorderSide(color: AppColors.primary.withValues(alpha: 0.4)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      )),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _openSession(side),
                      icon: const Icon(Icons.open_in_new_rounded, size: 16),
                      label: Text(l10n.swapOpenSession, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                      style: chunky(ElevatedButton.styleFrom(
                        backgroundColor: color,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      )),
                    ),
                  ),
                ],
              ),
            ),
          if (_canReport(booking))
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: TextButton.icon(
                onPressed: _busy ? null : () => _reportSession(side),
                style: TextButton.styleFrom(foregroundColor: Colors.red[700]),
                icon: Icon(side == _mine ? Icons.person_off_rounded : Icons.flag_outlined, size: 17),
                label: Text(
                  side == _mine ? l10n.swapReportNoShow(_theirFirst) : l10n.swapReportNotHappened,
                  style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ),
            ),
        ],
      ),
    );
  }

  IconData _placeIcon(String? t) => switch (t) {
        'online' => Icons.videocam_rounded,
        'meet' => Icons.place_rounded,
        'provider' || 'client' => Icons.home_rounded,
        _ => Icons.location_searching_rounded,
      };

  Widget _factRow(IconData icon, String text, bool fresh) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(icon, size: 17, color: Colors.grey[600]),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: GoogleFonts.poppins(fontSize: 13, color: Colors.black87))),
            if (fresh) _newBadge(AppLocalizations.of(context)),
          ],
        ),
      );

  Widget _newBadge(AppLocalizations l10n) => Container(
        margin: const EdgeInsets.only(left: 6),
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(color: _kGold, borderRadius: BorderRadius.circular(8)),
        child: Text(l10n.swapChangedBadge, style: GoogleFonts.poppins(fontSize: 9.5, color: Colors.white, fontWeight: FontWeight.w700)),
      );

  Widget _sessionPill(AppLocalizations l10n, String status) {
    final (text, color) = switch (status) {
      'completed' => (l10n.swapSessionDone, const Color(0xFF059669)),
      'cancelled' || 'late_cancelled' => (l10n.swapSessionCancelled, Colors.red),
      'disputed' => (l10n.swapSessionDisputed, Colors.deepOrange),
      _ => (l10n.swapSessionUpcoming, AppColors.primary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
      child: Text(text, style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
    );
  }

  Widget _thumb(Map? svc, double size) {
    final imgs = (svc?['image_urls'] as List?) ?? const [];
    final url = imgs.isNotEmpty ? '${imgs.first}' : null;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: size,
        height: size,
        child: url != null
            ? CachedNetworkImage(imageUrl: url, fit: BoxFit.cover, errorWidget: (_, _, _) => _thumbPh())
            : _thumbPh(),
      ),
    );
  }

  Widget _thumbPh() => Container(color: const Color(0xFFFFF4E0), child: const Icon(Icons.handyman_rounded, color: _kGold));

  Widget _tip(IconData icon, Color fg, Color bg, String text) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: fg),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: GoogleFonts.poppins(fontSize: 12.5, color: fg, height: 1.4))),
          ],
        ),
      );

  // ── The other person ─────────────────────────────────────────────────────
  Widget _personCard(AppLocalizations l10n) {
    final p = _themCard;
    final rating = p['rating'];
    final reviews = p['reviews'] ?? 0;
    final done = p['swaps_completed'] ?? 0;
    final wants = ((p['wants'] as List?) ?? []).map((e) => '$e').toList();
    final mySvcTitles = ((_meCard['services'] as List?) ?? []).map((s) => '${(s as Map)['title']}'.toLowerCase()).toList();
    final matching = wants.where((w) => mySvcTitles.any((t) => t.contains(w.toLowerCase()))).map((w) => w.toLowerCase()).toSet();
    final since = p['created_at'] != null ? DateFormat.yMMM(Localizations.localeOf(context).toLanguageTag()).format(parseApiDate(p['created_at'])) : null;
    final pic = p['profile_picture_url'] as String?;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 4))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: Colors.grey[200],
                backgroundImage: pic != null && pic.isNotEmpty ? CachedNetworkImageProvider(pic) : null,
                child: pic == null || pic.isEmpty ? Text(_theirFirst[0].toUpperCase(), style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.primary)) : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(child: Text('${p['full_name'] ?? ''}', style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700))),
                        if (p['phone_verified_at'] != null) ...[
                          const SizedBox(width: 4),
                          Icon(Icons.verified_rounded, size: 16, color: AppColors.primary),
                        ],
                      ],
                    ),
                    if ('${p['job_title'] ?? ''}'.isNotEmpty)
                      Text('${p['job_title']}', style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600])),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => ProviderProfileScreen(
                    providerId: '${p['id']}',
                    providerName: '${p['full_name'] ?? ''}',
                    providerPic: pic,
                  ),
                )),
                child: Text(l10n.swapViewProfile, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _stat(Icons.star_rounded, const Color(0xFFF59E0B), rating != null ? '$rating' : '—', l10n.swapReviewsN(reviews is int ? reviews : 0)),
              _stat(Icons.swap_horiz_rounded, _kGold, '$done', l10n.swapSwapsDone),
              if (since != null) _stat(Icons.calendar_month_rounded, _kBlue, since, l10n.swapMemberSince),
            ],
          ),
          if ('${p['bio'] ?? ''}'.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('${p['bio']}', maxLines: 3, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(fontSize: 12.5, color: Colors.grey[800], height: 1.4)),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(Icons.manage_search_rounded, size: 17, color: _kGold),
              const SizedBox(width: 6),
              Text(l10n.swapLookingFor(_theirFirst), style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 8),
          if (wants.isEmpty)
            Text(l10n.swapNoWantsYet(_theirFirst), style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600]))
          else
            SwapWantsChips(wants: wants, highlight: matching),
          if (matching.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(l10n.swapYouHaveWhatTheyWant, style: GoogleFonts.poppins(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w600)),
          ],
        ],
      ),
    );
  }

  Widget _stat(IconData icon, Color c, String value, String label) => Expanded(
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(color: c.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(14)),
          child: Column(
            children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, size: 15, color: c),
                const SizedBox(width: 4),
                Flexible(child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w700))),
              ]),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(fontSize: 10.5, color: Colors.grey[600])),
            ],
          ),
        ),
      );

  // ── Timeline ─────────────────────────────────────────────────────────────
  Widget _timeline(AppLocalizations l10n) {
    final events = ((_s['events'] as List?) ?? []).cast<Map>();
    final meId = _meCard['id'];
    // Older swaps have no events: show when it was sent.
    final items = events.isNotEmpty
        ? events
        : [
            {'kind': 'proposed', 'actor_id': _s['proposer_id'], 'created_at': _s['created_at'], 'note': _s['notes']},
          ];
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.swapTimeline, style: GoogleFonts.poppins(fontSize: 14.5, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          for (var i = 0; i < items.length; i++) _eventRow(l10n, items[i], meId, last: i == items.length - 1),
        ],
      ),
    );
  }

  Widget _eventRow(AppLocalizations l10n, Map e, Object? meId, {required bool last}) {
    final mine = e['actor_id'] == meId;
    final who = mine ? l10n.swapYou : _theirFirst;
    final kind = '${e['kind']}';
    final (icon, color, text) = switch (kind) {
      'proposed' => (Icons.send_rounded, _kBlue, l10n.swapEvProposed(who)),
      'countered' => (Icons.sync_alt_rounded, _kGold, l10n.swapEvCountered(who)),
      'asked_instead' => (Icons.lightbulb_outline_rounded, _kGold, l10n.swapEvAskedInstead(who)),
      'accepted' => (Icons.handshake_rounded, const Color(0xFF059669), l10n.swapEvAccepted(who)),
      'declined' => (Icons.do_not_disturb_alt_rounded, Colors.red, l10n.swapEvDeclined(who)),
      'cancelled' => (Icons.cancel_rounded, Colors.red, l10n.swapEvCancelled(who)),
      'expired' => (Icons.timer_off_rounded, Colors.grey, l10n.swapStatusExpired),
      'completed' => (Icons.verified_rounded, const Color(0xFF059669), l10n.swapStatusDone),
      'partial' => (Icons.incomplete_circle_rounded, const Color(0xFFB45309), l10n.swapStatusPartialLong),
      _ => (Icons.chat_bubble_rounded, Colors.grey[600]!, who),
    };
    final changes = (e['changes'] as Map?) ?? const {};
    final lines = <String>[for (final k in changes.keys) _describeChange(l10n, '$k', changes[k])].where((x) => x.isNotEmpty).toList();
    final note = '${e['note'] ?? ''}'.trim();

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
                child: Icon(icon, size: 14, color: color),
              ),
              if (!last) Expanded(child: Container(width: 2, color: Colors.grey.shade200)),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(text, style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600))),
                      Text(formatTimeAgoRaw(context, e['created_at']), style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey[500])),
                    ],
                  ),
                  for (final l in lines)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text('• $l', style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[700])),
                    ),
                  if (note.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: mine ? AppColors.primary.withValues(alpha: 0.08) : const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(4),
                          topRight: const Radius.circular(14),
                          bottomLeft: const Radius.circular(14),
                          bottomRight: const Radius.circular(14),
                        ),
                      ),
                      child: Text(note, style: GoogleFonts.poppins(fontSize: 12.5, height: 1.4)),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _describeChange(AppLocalizations l10n, String key, Object? change) {
    final to = change is Map ? change['to'] : null;
    final mineSide = key.startsWith('${_mine}_');
    final half = mineSide ? l10n.swapHalfYours : l10n.swapHalfTheirs(_theirFirst);
    final locale = Localizations.localeOf(context).toLanguageTag();
    if (key.endsWith('_service_id')) {
      final svc = _svc(mineSide ? _mine : _theirs);
      return mineSide ? l10n.swapChgYourService('${svc?['title'] ?? ''}') : l10n.swapChgTheirService(_theirFirst, '${svc?['title'] ?? ''}');
    }
    if (key.endsWith('_time') && to != null) return l10n.swapChgTime(half, DateFormat('EEE d MMM · HH:mm', locale).format(parseApiDate(to)));
    if (key.endsWith('_minutes') && to != null) return l10n.swapChgLength(half, swapMinutesLabel(l10n, (to as num).toInt()));
    if (key.endsWith('_place_type') || key.endsWith('_place')) return l10n.swapChgPlace(half);
    return '';
  }

  Widget _composer(AppLocalizations l10n) => Container(
        padding: const EdgeInsets.fromLTRB(14, 4, 6, 4),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.grey.shade200)),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _msg,
                minLines: 1,
                maxLines: 4,
                maxLength: 1000,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  counterText: '',
                  hintText: l10n.swapAskQuestion(_theirFirst),
                  hintStyle: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[500]),
                ),
              ),
            ),
            IconButton(
              onPressed: _sendingMsg ? null : _sendMessage,
              icon: _sendingMsg
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : Icon(Icons.send_rounded, color: AppColors.primary),
            ),
          ],
        ),
      );

  // ── Action areas ─────────────────────────────────────────────────────────
  Widget _turnBar(AppLocalizations l10n) => Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 16, offset: const Offset(0, -4))]),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextButton.icon(
                      onPressed: _busy ? null : () => _counter(askInstead: true),
                      icon: const Icon(Icons.lightbulb_outline_rounded, size: 18, color: _kGold),
                      label: Text(l10n.swapAskInstead, style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600, color: Colors.black87)),
                    ),
                  ),
                  Expanded(
                    child: TextButton.icon(
                      onPressed: _busy ? null : () => _counter(),
                      icon: const Icon(Icons.sync_alt_rounded, size: 18, color: _kBlue),
                      label: Text(l10n.swapCounter, style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600, color: Colors.black87)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _busy ? null : _decline,
                      style: chunky(OutlinedButton.styleFrom(
                        foregroundColor: Colors.red[700],
                        side: BorderSide(color: Colors.red.shade200),
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      )),
                      child: Text(l10n.swapDecline, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: _busy ? null : _accept,
                      icon: _busy
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.handshake_rounded, size: 20),
                      label: Text(l10n.swapAcceptCta, style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
                      style: chunky(ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      )),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );

  Widget _waitingActions(AppLocalizations l10n) => Column(
        children: [
          _tip(Icons.hourglass_top_rounded, const Color(0xFF1D4ED8), const Color(0xFFEFF6FF), l10n.swapWaitingHint(_theirFirst)),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _busy ? null : _cancel,
              icon: const Icon(Icons.close_rounded, size: 18),
              label: Text(l10n.swapCancelOffer),
              style: chunky(OutlinedButton.styleFrom(
                foregroundColor: Colors.red[700],
                side: BorderSide(color: Colors.red.shade200),
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              )),
            ),
          ),
        ],
      );

  Widget _acceptedActions(AppLocalizations l10n) => Column(
        children: [
          _tip(Icons.tips_and_updates_outlined, const Color(0xFF047857), const Color(0xFFECFDF5), l10n.swapOnHint),
          const SizedBox(height: 10),
          // After a session has taken place the swap can't be cancelled:
          // say why, and point to reporting the session instead.
          if (!_canCancel)
            _tip(Icons.lock_clock_rounded, Colors.grey.shade700, const Color(0xFFF3F4F6), l10n.swapCancelLocked)
          else
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _busy ? null : _cancel,
              icon: const Icon(Icons.close_rounded, size: 18),
              label: Text(l10n.swapCancelSwap),
              style: chunky(OutlinedButton.styleFrom(
                foregroundColor: Colors.red[700],
                side: BorderSide(color: Colors.red.shade200),
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              )),
            ),
          ),
        ],
      );
}
