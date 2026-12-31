import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/category_icons.dart' show LineGlyph;
import '../../../core/widgets/app_lottie.dart';
import '../../../core/widgets/lk_ui.dart';
import '../../../core/widgets/motion.dart';
import '../../../l10n/app_localizations.dart';
import '../../onboarding/get_started.dart';
import '../../profile/screens/edit_profile_screen.dart';
import '../../profile/screens/identity_verification_screen.dart';
import '../../profile/screens/verification_center_screen.dart';
import '../../provider/screens/my_services_list_screen.dart';
import '../../provider/screens/provider_onboarding_intro_screen.dart';
import '../../services/screens/categories_screen.dart';
import '../../services/screens/store_screen.dart';

/// Loads what the "Get started" list needs and opens the right screen for
/// each step. Shows nothing while loading, when hidden, or when it's done.
class GetStartedCard extends StatefulWidget {
  final Map<String, dynamic>? profile;

  /// Called after a step's screen closes, so Home can refresh the profile.
  final Future<void> Function() onChanged;

  const GetStartedCard({super.key, required this.profile, required this.onChanged});

  @override
  State<GetStartedCard> createState() => _GetStartedCardState();
}

class _GetStartedCardState extends State<GetStartedCard> {
  final _api = ApiService();
  GetStarted? _list;
  bool _celebrate = false;
  int _run = 0;

  String? get _uid => widget.profile?['id']?.toString();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(GetStartedCard old) {
    super.didUpdateWidget(old);
    // Home hands over a new map on every refresh.
    if (!identical(old.profile, widget.profile)) _load();
  }

  Future<void> _load() async {
    final uid = _uid;
    if (uid == null) return;
    final run = ++_run;
    final prefs = StartPrefs(uid);
    if (await prefs.flag(StartPrefs.hidden)) {
      if (mounted && run == _run) setState(() => _list = null);
      return;
    }
    final intent = await prefs.intent();
    final explored = await prefs.flag(StartPrefs.explored);
    GetStarted? build({bool booked = false, Map<String, dynamic>? checks, List<dynamic> services = const []}) =>
        GetStarted.build(
          profile: widget.profile,
          intent: intent,
          explored: explored,
          hasBooking: booked,
          checks: checks,
          services: services,
        );
    final first = build();
    if (first == null) {
      if (mounted && run == _run) setState(() => _list = null);
      return;
    }
    try {
      final needsBooking = first.items.any((i) => i.step == StartStep.book);
      final r = await Future.wait<dynamic>([
        needsBooking ? _api.getClientBookings() : Future.value(const []),
        first.forHelper ? _api.getAccountChecks() : Future.value(null),
        first.forHelper ? _api.getMyServices() : Future.value(const []),
      ]);
      if (!mounted || run != _run) return;
      final list = build(
        booked: (r[0] as List).isNotEmpty,
        checks: r[1] as Map<String, dynamic>?,
        services: r[2] as List,
      );
      final seen = await prefs.flag(StartPrefs.seen);
      if (!mounted || run != _run) return;
      if (list != null && !list.complete && !seen) await prefs.setFlag(StartPrefs.seen);
      if (!mounted || run != _run) return;
      setState(() {
        // Someone who had everything before the list existed needs no fanfare.
        _celebrate = list != null && list.complete && seen;
        _list = list != null && list.complete && !seen ? null : list;
      });
    } catch (_) {
      // Offline: keep what is on screen rather than showing wrong ticks.
    }
  }

  Future<void> _hide() async {
    HapticFeedback.selectionClick();
    setState(() => _list = null);
    final uid = _uid;
    if (uid != null) await StartPrefs(uid).setFlag(StartPrefs.hidden);
  }

  Future<void> _open(StartStep step) async {
    final uid = _uid;
    if (uid == null) return;
    Future<void> push(Widget s) => Navigator.push(context, MaterialPageRoute(builder: (_) => s));
    switch (step) {
      case StartStep.photo:
        await push(EditProfileScreen(profile: widget.profile!));
      case StartStep.explore:
        await StartPrefs(uid).setFlag(StartPrefs.explored);
        if (!mounted) return;
        await push(const StoreScreen());
      case StartStep.book:
        await push(const CategoriesScreen());
      case StartStep.helper:
        await push(const ProviderOnboardingIntroScreen());
      case StartStep.verify:
        await push(const IdentityVerificationScreen());
      case StartStep.service:
        await push(const MyServicesListScreen());
      case StartStep.review:
        await VerificationCenterScreen.open(context, provider: true);
    }
    if (!mounted) return;
    await widget.onChanged();
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final list = _list;
    return AnimatedSize(
      duration: Motion.slow,
      curve: Motion.curve,
      alignment: Alignment.topCenter,
      child: list == null
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: 18),
              child: list.complete && _celebrate
                  ? StartDoneView(forHelper: list.forHelper, onClose: _hide)
                  : GetStartedView(list: list, onOpen: _open, onHide: _hide),
            ),
    );
  }
}

/// The card itself: progress ring, then the steps joined by a line. The next
/// step is a full-width coloured row so there is always one obvious thing to do.
class GetStartedView extends StatelessWidget {
  final GetStarted list;
  final ValueChanged<StartStep> onOpen;
  final VoidCallback onHide;
  const GetStartedView({super.key, required this.list, required this.onOpen, required this.onHide});

  static const _green = Color(0xFF10B981);
  static const _amber = Color(0xFFF59E0B);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final next = list.next;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: Lk.card(radius: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Ring(value: list.total == 0 ? 0 : list.done / list.total, label: '${list.done}/${list.total}'),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.startTitle, style: Lk.title(18)),
                    Text(l10n.startProgress(list.done, list.total),
                        style: GoogleFonts.poppins(fontSize: 12, color: Lk.muted)),
                  ],
                ),
              ),
              TextButton(
                key: const Key('start_hide'),
                onPressed: onHide,
                style: TextButton.styleFrom(minimumSize: const Size(48, 40), padding: const EdgeInsets.symmetric(horizontal: 8)),
                child: Text(l10n.startHide,
                    style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: Lk.muted)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < list.items.length; i++)
            _row(l10n, list.items[i], i, isNext: list.items[i].step == next).fadeSlideIn(index: i + 1),
          if (!list.forHelper) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(color: _green.withValues(alpha: 0.09), borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  const LineGlyph(Lk.gCheck, size: 15, stroke: 2.8, color: Color(0xFF047857)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(l10n.startNoIdNote,
                        style: GoogleFonts.poppins(fontSize: 11.5, height: 1.4, color: const Color(0xFF065F46))),
                  ),
                ],
              ),
            ).fadeSlideIn(index: list.items.length + 1),
          ],
        ],
      ),
    );
  }

  Widget _row(AppLocalizations l10n, StartItem item, int i, {required bool isNext}) {
    final (title, sub) = switch (item.step) {
      StartStep.photo => (l10n.startPhoto, l10n.startPhotoSub),
      StartStep.explore => (l10n.startExplore, l10n.startExploreSub),
      StartStep.book => (l10n.startBook, l10n.startBookSub),
      StartStep.helper => (l10n.startHelper, l10n.startHelperSub),
      StartStep.verify => (l10n.startVerify, l10n.startVerifySub),
      StartStep.service => (l10n.startService, l10n.startServiceSub),
      StartStep.review => (l10n.startReview, l10n.startReviewSub),
    };
    final waiting = item.state == StartState.waiting;
    final done = item.state == StartState.done;
    final detail = item.needsFix
        ? l10n.startFix
        : waiting
            ? (item.step == StartStep.verify ? l10n.startWaitId : l10n.startWaitReview)
            : (isNext ? sub : null);

    final badge = AnimatedSwitcher(
      duration: Motion.slow,
      switchInCurve: Curves.elasticOut,
      transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
      child: Container(
        key: ValueKey('${item.state}-$isNext'),
        width: 30,
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done
              ? _green
              : waiting
                  ? _amber.withValues(alpha: 0.16)
                  : isNext
                      ? Colors.white
                      : Lk.blush,
        ),
        child: done
            ? const LineGlyph(Lk.gCheck, size: 16, stroke: 3, color: Colors.white)
            : waiting
                ? const LineGlyph('M12 3.5a8.5 8.5 0 1 0 0 17 8.5 8.5 0 0 0 0-17z M12 7.8v4.4l2.8 1.7', size: 20, stroke: 2, color: Color(0xFFB45309))
                : Text('${i + 1}',
                    style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
      ),
    );

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: GoogleFonts.poppins(
              fontSize: isNext ? 14.5 : 13.5,
              height: 1.3,
              fontWeight: isNext ? FontWeight.w700 : FontWeight.w600,
              color: isNext ? Colors.white : (done ? Colors.grey.shade500 : Lk.ink),
              decoration: done ? TextDecoration.lineThrough : null,
              decorationColor: Colors.grey.shade400,
            )),
        if (detail != null) ...[
          const SizedBox(height: 2),
          Text(detail,
              style: GoogleFonts.poppins(
                fontSize: 12,
                height: 1.4,
                color: isNext ? Colors.white.withValues(alpha: 0.9) : const Color(0xFFB45309),
              )),
        ],
      ],
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Pressable(
        key: Key('start_${item.step.name}'),
        pressedScale: 0.98,
        // Done steps stay put; everything else can be done in any order.
        onTap: done ? null : () => onOpen(item.step),
        child: AnimatedContainer(
          duration: Motion.medium,
          curve: Motion.curve,
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: isNext ? 13 : 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              colors: isNext
                  ? const [AppColors.primary, AppColors.primaryBright]
                  : [Colors.white.withValues(alpha: 0), Colors.white.withValues(alpha: 0)],
            ),
            boxShadow: isNext
                ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.28), blurRadius: 16, offset: const Offset(0, 8))]
                : const [],
          ),
          child: Row(
            children: [
              badge,
              const SizedBox(width: 12),
              Expanded(child: text),
              if (isNext) ...[const SizedBox(width: 8), const _NudgeArrow()],
            ],
          ),
        ),
      ),
    );
  }
}

/// Arrow that keeps leaning forward: "this way".
class _NudgeArrow extends StatelessWidget {
  const _NudgeArrow();

  @override
  Widget build(BuildContext context) {
    const arrow = LineGlyph(Lk.gArrow, size: 22, stroke: 2.4);
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return arrow;
    return arrow
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .moveX(begin: -2, end: 4, duration: 700.ms, curve: Curves.easeInOut);
  }
}

class _Ring extends StatelessWidget {
  final double value;
  final String label;
  const _Ring({required this.value, required this.label});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value),
        duration: const Duration(milliseconds: 1000),
        curve: Curves.easeOutCubic,
        builder: (_, v, child) => CustomPaint(painter: _RingPainter(v), child: child),
        child: SizedBox(
          width: 52,
          height: 52,
          child: Center(
            child: Text(label,
                style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
          ),
        ),
      );
}

class _RingPainter extends CustomPainter {
  final double v;
  const _RingPainter(this.v);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(3);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.5
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, p..color = Lk.blush);
    if (v <= 0) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * v,
      false,
      p
        ..shader = const LinearGradient(colors: [AppColors.primary, AppColors.primaryBright]).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.v != v;
}

/// Shown once, when the last step gets its tick.
class StartDoneView extends StatelessWidget {
  final bool forHelper;
  final VoidCallback onClose;
  const StartDoneView({super.key, required this.forHelper, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF059669), Color(0xFF10B981)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            if (!still)
              const Positioned.fill(
                child: IgnorePointer(child: AppLottie(AppAnim.confetti, repeat: false, fit: BoxFit.cover)),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 10, 18),
              child: Row(
                children: [
                  const Text('🎉', style: TextStyle(fontSize: 38)).popIn(),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.startDoneTitle,
                            style: GoogleFonts.poppins(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white)),
                        const SizedBox(height: 3),
                        Text(forHelper ? l10n.startDoneHelper : l10n.startDoneClient,
                            style: GoogleFonts.poppins(
                                fontSize: 12.5, height: 1.4, color: Colors.white.withValues(alpha: 0.95))),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const Key('start_done_close'),
                    tooltip: l10n.startHide,
                    onPressed: onClose,
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ).fadeSlideIn();
  }
}
