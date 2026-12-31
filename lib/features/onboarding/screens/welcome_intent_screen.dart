import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/category_icons.dart' show LineGlyph;
import '../../../core/widgets/chunky.dart';
import '../../../core/widgets/lk_ui.dart';
import '../../../core/widgets/motion.dart';
import '../../../l10n/app_localizations.dart';
import '../../home/screens/home_screen.dart';
import '../../provider/screens/provider_onboarding_intro_screen.dart';
import '../get_started.dart';
import 'ai_onboarding_screen.dart';

/// First screen after sign-up: one question, one tap. The answer decides what
/// the "Get started" card on Home walks the person through.
class WelcomeIntentScreen extends StatefulWidget {
  const WelcomeIntentScreen({super.key});

  @override
  State<WelcomeIntentScreen> createState() => _WelcomeIntentScreenState();
}

class _WelcomeIntentScreenState extends State<WelcomeIntentScreen> {
  static const _gStore = 'M4 10l1.4-5h13.2L20 10 M5 10v9h14v-9 M4 10a2.7 2.7 0 0 0 5.3 0 2.7 2.7 0 0 0 5.4 0A2.7 2.7 0 0 0 20 10 M10 19v-4.5h4V19';

  StartIntent? _picked;
  bool _leaving = false;

  Future<void> _go({bool plan = false}) async {
    if (_leaving) return;
    setState(() => _leaving = true);
    final nav = Navigator.of(context);
    final picked = _picked;
    if (picked != null) {
      try {
        final id = await ApiService().getCurrentUserId();
        if (id != null) await StartPrefs(id).setIntent(picked);
      } catch (_) {
        // Only a preference: never keep someone out of the app for it.
      }
    }
    if (!mounted) return;
    if (plan) {
      nav.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const AIOnboardingScreen()), (_) => false);
      return;
    }
    nav.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const HomeScreen()), (_) => false);
    // Helpers go straight to setting up; Back brings them to Home.
    if (picked == StartIntent.offer) {
      nav.push(MaterialPageRoute(builder: (_) => const ProviderOnboardingIntroScreen()));
    }
  }

  void _pick(StartIntent i) {
    HapticFeedback.mediumImpact();
    setState(() => _picked = i);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: LkBackground(
        child: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  key: const Key('intent_skip'),
                  onPressed: _leaving ? null : () => _go(),
                  child: Text(l10n.skip,
                      style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600, color: Lk.muted)),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(22, 0, 22, 12),
                  children: [
                    const Center(child: _GracyHello()),
                    const SizedBox(height: 18),
                    Text(l10n.wiTitle, textAlign: TextAlign.center, style: Lk.title(27).copyWith(height: 1.2))
                        .fadeSlideIn(index: 1),
                    const SizedBox(height: 8),
                    Text(l10n.wiSub,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(fontSize: 13.5, height: 1.5, color: Lk.muted))
                        .fadeSlideIn(index: 2),
                    const SizedBox(height: 24),
                    _card(StartIntent.find, Lk.gSearch, l10n.wiFind, l10n.wiFindSub, l10n.wiFindNote).cascadeIn(3),
                    const SizedBox(height: 12),
                    _card(StartIntent.offer, _gStore, l10n.wiOffer, l10n.wiOfferSub, l10n.wiOfferNote).cascadeIn(5),
                    const SizedBox(height: 12),
                    _card(StartIntent.both, Lk.gSwap, l10n.wiBoth, l10n.wiBothSub, null).cascadeIn(7),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 6, 22, 0),
                child: SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    key: const Key('intent_continue'),
                    onPressed: _picked == null || _leaving ? null : () => _go(),
                    style: chunky(ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.18),
                      disabledForegroundColor: AppColors.primary.withValues(alpha: 0.55),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    )),
                    child: Text(l10n.checksContinue,
                        style: GoogleFonts.poppins(fontSize: 15.5, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
              TextButton(
                key: const Key('intent_plan'),
                onPressed: _leaving ? null : () => _go(plan: true),
                child: Text('✨ ${l10n.wiPlan}',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.primary)),
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(StartIntent intent, String glyph, String title, String sub, String? note) {
    final on = _picked == intent;
    final dim = _picked != null && !on;
    return Semantics(
      button: true,
      selected: on,
      child: Pressable(
        key: Key('intent_${intent.name}'),
        pressedScale: 0.97,
        haptic: false,
        onTap: () => _pick(intent),
        child: AnimatedOpacity(
          opacity: dim ? 0.62 : 1,
          duration: Motion.medium,
          child: AnimatedScale(
            scale: on ? 1.02 : 1,
            duration: Motion.slow,
            curve: Curves.easeOutBack,
            child: AnimatedContainer(
              duration: Motion.medium,
              curve: Motion.curve,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: on ? const [AppColors.primary, AppColors.primaryBright] : const [Colors.white, Colors.white],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: on
                    ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.32), blurRadius: 24, offset: const Offset(0, 12))]
                    : Lk.shadow(),
              ),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: Motion.medium,
                    width: 54,
                    height: 54,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: on ? Colors.white.withValues(alpha: 0.2) : Lk.blush,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: LineGlyph(glyph, size: 26, color: on ? Colors.white : AppColors.primary),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: GoogleFonts.poppins(
                                fontSize: 15.5, fontWeight: FontWeight.w700, height: 1.25, color: on ? Colors.white : Lk.ink)),
                        const SizedBox(height: 3),
                        Text(sub,
                            style: GoogleFonts.poppins(
                                fontSize: 12.5,
                                height: 1.4,
                                color: on ? Colors.white.withValues(alpha: 0.88) : Lk.muted)),
                        if (note != null) ...[
                          const SizedBox(height: 7),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: LineGlyph(Lk.gCheck,
                                    size: 13, stroke: 3, color: on ? Colors.white : const Color(0xFF047857)),
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(note,
                                    style: GoogleFonts.poppins(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: on ? Colors.white : const Color(0xFF047857))),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  AnimatedSwitcher(
                    duration: Motion.slow,
                    switchInCurve: Curves.elasticOut,
                    transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                    child: on
                        ? Container(
                            key: const ValueKey('on'),
                            width: 26,
                            height: 26,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                            child: const LineGlyph(Lk.gCheck, size: 15, stroke: 3, color: AppColors.primary),
                          )
                        : Container(
                            key: const ValueKey('off'),
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.primary.withValues(alpha: 0.22), width: 2),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Gracy's portrait with two soft rings that breathe behind it.
class _GracyHello extends StatelessWidget {
  const _GracyHello();

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    Widget ring(double size, double alpha, Duration delay) {
      final r = Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.primary.withValues(alpha: alpha)),
      );
      if (still) return r;
      return r
          .animate(delay: delay, onPlay: (c) => c.repeat(reverse: true))
          .scaleXY(begin: 0.9, end: 1.08, duration: 1800.ms, curve: Curves.easeInOut);
    }

    return SizedBox(
      width: 150,
      height: 150,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ring(142, 0.06, Duration.zero),
          ring(120, 0.10, 300.ms),
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 4),
              boxShadow: Lk.shadow(2),
              image: const DecorationImage(
                image: AssetImage('assets/ai/aihalfpic.jpg'),
                fit: BoxFit.cover,
                alignment: Alignment(0, -0.45),
              ),
            ),
          ).popIn(),
          Positioned(
            right: 16,
            top: 20,
            child: const Text('👋', style: TextStyle(fontSize: 28))
                .animate(delay: 500.ms)
                .fadeIn(duration: Motion.fast)
                .then()
                .shake(hz: 3, rotation: 0.18, duration: 1100.ms),
          ),
        ],
      ),
    );
  }
}
