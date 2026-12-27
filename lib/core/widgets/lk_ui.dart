import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../constants/app_colors.dart';
import '../utils/category_icons.dart' show LineGlyph;
import 'motion.dart';

/// Shared pieces of the Home look (soft pink background, white pills, round
/// white buttons, bold section titles) so Explore, Feeds and Profile match.
class Lk {
  Lk._();

  static const ink = Color(0xFF1A1A1A);
  static const muted = Color(0xFF6B6B6B);
  static const blush = Color(0xFFF6E6EA);

  static List<BoxShadow> shadow([double strength = 1]) => [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: 0.07 * strength),
          blurRadius: 22,
          offset: const Offset(0, 10),
        ),
      ];

  static BoxDecoration card({double radius = 24}) => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: shadow(),
      );

  static TextStyle title([double size = 26]) => GoogleFonts.poppins(
        fontSize: size,
        fontWeight: FontWeight.w700,
        color: ink,
        letterSpacing: -0.3,
      );

  // Glyphs used by the pages (24 grid, stroke).
  static const gBell = 'M6 16V11a6 6 0 1 1 12 0v5l1.5 2h-15z M10 20a2 2 0 0 0 4 0';
  static const gCart = 'M3 4h2.5l2.2 10.5h10.6L20.5 7H6.2 M9 20.5a1.2 1.2 0 1 0 0-.01 M17 20.5a1.2 1.2 0 1 0 0-.01';
  static const gSearch = 'M11 4a7 7 0 1 0 0 14 7 7 0 0 0 0-14z M20 20l-4-4';
  static const gPin = 'M12 21s-7-6.2-7-11.5a7 7 0 1 1 14 0C19 14.8 12 21 12 21z M12 7.5a2.5 2.5 0 1 0 0 5 2.5 2.5 0 0 0 0-5z';
  static const gSwap = 'M7 7h12l-3-3 M17 17H5l3 3';
  static const gGrid = 'M4 4h6v6H4z M14 4h6v6h-6z M4 14h6v6H4z M14 14h6v6h-6z';
  static const gPlus = 'M12 5v14 M5 12h14';
  static const gChevron = 'M9 6l6 6-6 6';
  static const gArrow = 'M5 12h14 M13 6l6 6-6 6';
  static const gStar = 'M12 3.5l2.6 5.3 5.9.9-4.3 4.1 1 5.8-5.2-2.7-5.2 2.7 1-5.8L3.5 9.7l5.9-.9z';
  static const gCheck = 'M5 12.5l4.5 4.5L19 7.5';
  static const gSparkle = 'M12 3l1.8 5.2L19 10l-5.2 1.8L12 17l-1.8-5.2L5 10l5.2-1.8z';
  static const gSettings = 'M12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6z M19.4 15a1.7 1.7 0 0 0 .3 1.8l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.7 1.7 0 0 0-2.9 1.2V21a2 2 0 1 1-4 0v-.1a1.7 1.7 0 0 0-2.9-1.2l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.7 1.7 0 0 0-1.2-2.9H3a2 2 0 1 1 0-4h.1a1.7 1.7 0 0 0 1.2-2.9l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.7 1.7 0 0 0 2.9-1.2V3a2 2 0 1 1 4 0v.1a1.7 1.7 0 0 0 2.9 1.2l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.7 1.7 0 0 0 1.2 2.9H21a2 2 0 1 1 0 4h-.1a1.7 1.7 0 0 0-1.5 1z';
}

/// Home's background image behind a page.
class LkBackground extends StatelessWidget {
  final Widget child;
  const LkBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          color: Color(0xFFF7F5F6),
          image: DecorationImage(
            image: AssetImage('assets/images/home_bg.png'),
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
          ),
        ),
        child: child,
      );
}

/// 48 px round white button with a line glyph and an optional badge.
class LkRoundButton extends StatelessWidget {
  final String glyph;
  final VoidCallback onTap;
  final String? tooltip;
  final int badge;
  final bool dot;
  const LkRoundButton({
    super.key,
    required this.glyph,
    required this.onTap,
    this.tooltip,
    this.badge = 0,
    this.dot = false,
  });

  @override
  Widget build(BuildContext context) {
    final button = Pressable(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: Lk.shadow(1.4),
            ),
            alignment: Alignment.center,
            child: LineGlyph(glyph, size: 22, color: Lk.ink),
          ),
          if (badge > 0)
            Positioned(
              top: -2,
              right: -2,
              child: Container(
                constraints: const BoxConstraints(minWidth: 18),
                height: 18,
                padding: const EdgeInsets.symmetric(horizontal: 5),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: Colors.white, width: 2),
                ),
                alignment: Alignment.center,
                child: Text(
                  badge > 9 ? '9+' : '$badge',
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700, height: 1),
                ),
              ),
            )
          else if (dot)
            Positioned(
              top: 2,
              right: 2,
              child: Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
    return tooltip == null ? button : Semantics(button: true, label: tooltip, child: button);
  }
}

/// Bold section title with Home's white "See all" pill.
class LkSectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  const LkSectionHeader({super.key, required this.title, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 2, // Georgian headings are long
              overflow: TextOverflow.ellipsis,
              style: Lk.title(20).copyWith(height: 1.2),
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(width: 8),
            Pressable(
              onTap: onAction!,
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: Lk.shadow(0.8),
                ),
                child: Text(
                  actionLabel!,
                  maxLines: 1,
                  style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w500, color: Lk.ink),
                ),
              ),
            ),
          ],
        ],
      );
}

/// Pill chip with a glyph: burgundy when [selected], white otherwise.
class LkPill extends StatelessWidget {
  final String label;
  final String? glyph;
  final bool selected;
  final VoidCallback onTap;
  final double height;
  const LkPill({
    super.key,
    required this.label,
    this.glyph,
    this.selected = false,
    required this.onTap,
    this.height = 44,
  });

  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: height,
          padding: EdgeInsets.only(left: glyph == null ? 18 : 14, right: 18),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.white,
            borderRadius: BorderRadius.circular(height / 2),
            boxShadow: selected
                ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.28), blurRadius: 14, offset: const Offset(0, 6))]
                : Lk.shadow(0.9),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (glyph != null) ...[
                LineGlyph(glyph!, size: 18, color: selected ? Colors.white : AppColors.primary),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : Lk.ink,
                ),
              ),
            ],
          ),
        ),
      );
}
