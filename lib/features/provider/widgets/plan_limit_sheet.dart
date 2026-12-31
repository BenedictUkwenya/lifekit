import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/category_icons.dart' show LineGlyph;
import '../../../core/utils/store_rules.dart';
import '../../../core/widgets/chunky.dart';
import '../../../core/widgets/lk_ui.dart';
import '../../../core/widgets/motion.dart';
import '../../../l10n/app_localizations.dart';
import '../../services/screens/store_screen.dart';
import '../screens/subscription_plans_screen.dart';

/// What the person was trying to do when their plan stopped them.
enum PlanLimit { gracy, groups, listings, writing, proTool }

/// One sheet for every "that's not in your plan" moment.
///
/// Where the store sells plans (iPhone) it explains the benefit and opens the
/// plans page. Elsewhere (Android) it only says, kindly, what isn't included
/// and what they can do instead: no plan names, prices or links, because
/// Google Play forbids pointing to other ways to pay.
Future<void> showPlanLimit(BuildContext context, PlanLimit limit) {
  HapticFeedback.mediumImpact();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => PlanLimitSheet(limit: limit, canBuy: StoreRules.showPlans, host: context),
  );
}

class PlanLimitSheet extends StatelessWidget {
  final PlanLimit limit;
  final bool canBuy;

  /// The screen underneath: the sheet closes before the next page opens.
  final BuildContext? host;
  const PlanLimitSheet({super.key, required this.limit, required this.canBuy, this.host});

  bool get _newcomer => limit == PlanLimit.gracy || limit == PlanLimit.groups;

  void _open(BuildContext context, Widget page) {
    final nav = Navigator.of(host ?? context);
    Navigator.pop(context);
    nav.push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (title, body) = canBuy
        ? switch (limit) {
            PlanLimit.gracy => (l10n.limGracyTitle, l10n.limGracyBody),
            PlanLimit.groups => (l10n.cgLimitTitle, l10n.limGroupsBody),
            PlanLimit.listings => (l10n.limListingsTitle, l10n.limListingsBody),
            PlanLimit.writing => (l10n.limWriteTitle, l10n.limWriteBody),
            PlanLimit.proTool => (l10n.limProTitle, l10n.limProBody),
          }
        : switch (limit) {
            PlanLimit.gracy => (l10n.limPlainTitle, l10n.limPlainGracy),
            PlanLimit.groups => (l10n.cgLimitTitle, l10n.limPlainGroups),
            PlanLimit.listings => (l10n.planLimitReached, l10n.limPlainListings),
            PlanLimit.writing => (l10n.limPlainTitle, l10n.limPlainWrite),
            PlanLimit.proTool => (l10n.limPlainTitle, l10n.limPlainPro),
          };
    // Only what the plans really include (see PlanCatalog).
    final benefits = !canBuy
        ? const <(String, String)>[]
        : _newcomer
            ? [
                (Lk.gSparkle, l10n.plansFeatGracyUnlimited),
                (Lk.gPlus, l10n.plansFeatUnlimitedGroups),
              ]
            : [
                (Lk.gSparkle, l10n.plansFeatGracyListings),
                (Lk.gGrid, '${l10n.plansNameHelperPro}: ${l10n.plansListingsUnlimited}'),
                (Lk.gStar, '${l10n.plansNameHelperPro}: ${l10n.plansFeatFeaturedSpot}'),
              ];
    final findService = !canBuy && limit == PlanLimit.gracy;

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.92),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 14),
              _Hero(limit: limit, lively: canBuy),
              const SizedBox(height: 14),
              Text(title, textAlign: TextAlign.center, style: Lk.title(21).copyWith(height: 1.25)).fadeSlideIn(index: 1),
              const SizedBox(height: 8),
              Text(body,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(fontSize: 13.5, height: 1.5, color: Lk.muted))
                  .fadeSlideIn(index: 2),
              if (benefits.isNotEmpty) ...[
                const SizedBox(height: 18),
                for (var i = 0; i < benefits.length; i++) _benefit(benefits[i].$1, benefits[i].$2).cascadeIn(i + 3),
              ],
              const SizedBox(height: 18),
              if (canBuy)
                _button(
                  key: const Key('limit_see_plans'),
                  label: l10n.aiSeePlans,
                  shine: true,
                  context: context,
                  onTap: () => _open(
                    context,
                    SubscriptionPlansScreen(initialSide: _newcomer ? PlanSide.newcomer : PlanSide.helper),
                  ),
                )
              else if (findService)
                _button(
                  key: const Key('limit_find_service'),
                  label: l10n.limFind,
                  context: context,
                  onTap: () => _open(context, const StoreScreen()),
                )
              else
                _button(
                  key: const Key('limit_ok'),
                  label: l10n.cgLimitOk,
                  context: context,
                  onTap: () => Navigator.pop(context),
                ),
              if (canBuy || findService)
                TextButton(
                  key: const Key('limit_later'),
                  onPressed: () => Navigator.pop(context),
                  child: Text(canBuy ? l10n.maybeLater : l10n.cgLimitOk,
                      style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w600, color: Lk.muted)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _benefit(String glyph, String text) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Lk.blush.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(18)),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: LineGlyph(glyph, size: 19, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(text, style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w600, color: Lk.ink)),
            ),
          ],
        ),
      );

  Widget _button({
    required Key key,
    required String label,
    required VoidCallback onTap,
    required BuildContext context,
    bool shine = false,
  }) {
    final b = SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        key: key,
        onPressed: onTap,
        style: chunky(ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        )),
        child: Text(label, style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700)),
      ),
    );
    if (!shine || (MediaQuery.maybeDisableAnimationsOf(context) ?? false)) return b;
    return b.animate(delay: 900.ms).shimmer(duration: 1200.ms, color: Colors.white.withValues(alpha: 0.35));
  }
}

/// The round picture at the top: Gracy herself, or a glyph, with sparkles that
/// drift around it when there is something to look forward to.
class _Hero extends StatelessWidget {
  final PlanLimit limit;
  final bool lively;
  const _Hero({required this.limit, required this.lively});

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final glyph = switch (limit) {
      PlanLimit.groups => 'M9 11a3.2 3.2 0 1 0 0-6.4A3.2 3.2 0 0 0 9 11z M3 19.5c0-3.3 2.7-5.5 6-5.5s6 2.2 6 5.5 M16 5.2a3 3 0 0 1 0 5.6 M17.5 14.4c2.1.7 3.5 2.5 3.5 5.1',
      PlanLimit.listings => Lk.gGrid,
      PlanLimit.writing => 'M4 20l1-4L16.5 4.5a2 2 0 0 1 3 3L8 19z M14.5 6.5l3 3',
      _ => Lk.gSparkle,
    };
    Widget spark(double size, int ms) {
      final s = LineGlyph(Lk.gSparkle, size: size, color: const Color(0xFFE8A020));
      if (still) return s;
      return s
          .animate(delay: ms.ms, onPlay: (c) => c.repeat(reverse: true))
          .scaleXY(begin: 0.55, end: 1.1, duration: 1100.ms, curve: Curves.easeInOut)
          .moveY(begin: 3, end: -4, duration: 1100.ms, curve: Curves.easeInOut)
          .fade(begin: 0.35, end: 1, duration: 1100.ms);
    }

    return SizedBox(
      width: 160,
      height: 112,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 108,
            height: 108,
            decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.primary.withValues(alpha: 0.08)),
          ),
          Container(
            width: 84,
            height: 84,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryBright],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: Lk.shadow(2),
              image: limit == PlanLimit.gracy
                  ? const DecorationImage(
                      image: AssetImage('assets/ai/aihalfpic.jpg'), fit: BoxFit.cover, alignment: Alignment(0, -0.45))
                  : null,
            ),
            child: limit == PlanLimit.gracy ? null : LineGlyph(glyph, size: 38),
          ).popIn(),
          if (lively) ...[
            Positioned(left: 12, top: 14, child: spark(22, 0)),
            Positioned(right: 8, top: 30, child: spark(28, 350)),
            Positioned(right: 26, bottom: 2, child: spark(16, 700)),
          ],
        ],
      ),
    );
  }
}
