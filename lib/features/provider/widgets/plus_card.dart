import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/category_icons.dart' show LineGlyph;
import '../../../core/widgets/lk_ui.dart';
import '../../../core/widgets/motion.dart';
import '../../../l10n/app_localizations.dart';

/// LifeKit Plus on a client's profile. Members see their plan; others get an
/// invitation, but only where the store sells plans ([onSeePlans] set).
class PlusCard extends StatelessWidget {
  final bool active;
  final DateTime? until;
  final VoidCallback? onSeePlans;
  const PlusCard({super.key, required this.active, this.until, this.onSeePlans});

  /// Is there anything to show for this profile here?
  static bool visible({required bool active, required bool showPlans}) => active || showPlans;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final date = until == null
        ? null
        : DateFormat.yMMMd(Localizations.localeOf(context).languageCode).format(until!);

    final badge = Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(16)),
      child: LineGlyph(active ? Lk.gCheck : Lk.gSparkle, size: 25, stroke: active ? 2.8 : 1.9),
    );

    Widget card = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF5E1526), AppColors.primary, AppColors.primaryBright],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              badge.popIn(delay: 250.ms),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(active ? l10n.plusActive : l10n.plansNameLifekitPlus,
                        style: GoogleFonts.poppins(
                            fontSize: 16.5, fontWeight: FontWeight.w700, height: 1.25, color: Colors.white)),
                    const SizedBox(height: 2),
                    Text(active && date != null ? l10n.plusUntil(date) : l10n.plansTagLifekitPlus,
                        style: GoogleFonts.poppins(
                            fontSize: 12.5, height: 1.4, color: Colors.white.withValues(alpha: 0.88))),
                  ],
                ),
              ),
            ],
          ),
          if (!active) ...[
            const SizedBox(height: 14),
            _line(l10n.plansFeatGracyUnlimited),
            const SizedBox(height: 6),
            _line(l10n.plansFeatUnlimitedGroups),
            const SizedBox(height: 16),
            Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l10n.aiSeePlans,
                      style:
                          GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.primary)),
                  const SizedBox(width: 8),
                  const LineGlyph(Lk.gArrow, size: 18, stroke: 2.4, color: AppColors.primary),
                ],
              ),
            ),
          ],
        ],
      ),
    );
    // A slow gleam now and then; quiet enough to ignore.
    if (!active && !still) {
      card = card
          .animate(delay: 900.ms, onPlay: (c) => c.repeat())
          .shimmer(duration: 1500.ms, color: Colors.white.withValues(alpha: 0.16))
          .then(delay: 4500.ms);
    }
    return Pressable(
      key: const Key('plus_card'),
      onTap: onSeePlans,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(color: AppColors.primary.withValues(alpha: 0.28), blurRadius: 22, offset: const Offset(0, 10)),
          ],
        ),
        child: ClipRRect(borderRadius: BorderRadius.circular(24), child: card),
      ),
    );
  }

  Widget _line(String text) => Row(
        children: [
          const LineGlyph(Lk.gCheck, size: 16, stroke: 2.8),
          const SizedBox(width: 9),
          Expanded(child: Text(text, style: GoogleFonts.poppins(fontSize: 13, color: Colors.white))),
        ],
      );
}
