import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/notification_center.dart';
import '../../../core/utils/store_rules.dart';
import '../../bookings/screens/booking_tracking_screen.dart';
import '../../bookings/screens/bookings_screen.dart';
import '../../provider/screens/my_services_list_screen.dart';
import '../../provider/screens/subscription_plans_screen.dart';
import '../../services/screens/skill_swap_dashboard_screen.dart';
import '../../services/screens/swap_detail_screen.dart';
import '../screens/chats_list_screen.dart';
import '../screens/feeds_screen.dart';
import '../screens/notifications_screen.dart';
import '../../admin/screens/admin_bookings_screen.dart' show AdminDisputesScreen;
import '../../admin/screens/admin_catalog_screen.dart';
import '../../admin/screens/admin_review_screens.dart';
import '../../admin/screens/admin_support_screen.dart';
import '../../profile/screens/verification_center_screen.dart';

/// Icon, colour and destination for each notification type. Shared by the
/// inbox, the live popup and push taps so they always agree.
class NotificationRouter {
  static ({IconData icon, Color color}) style(String type) {
    if (_adminTarget(type) != null) {
      return (icon: Icons.admin_panel_settings_rounded, color: AppColors.primary);
    }
    if (type == 'chat_message' || type == 'enquiry_message') {
      return (icon: Icons.chat_bubble_rounded, color: const Color(0xFF2F80ED));
    }
    if (type == 'dispute_resolved' || type == 'booking_dispute') {
      return (icon: Icons.gavel_rounded, color: const Color(0xFF7B4BB7));
    }
    if (type.startsWith('booking') || type == 'event_ticket') {
      return (icon: Icons.event_available_rounded, color: const Color(0xFFE8892B));
    }
    if (type == 'service_review') {
      return (icon: Icons.rate_review_rounded, color: AppColors.primaryBright);
    }
    if (type == 'post_comment' || type == 'event_comment' || type == 'group_comment') {
      return (icon: Icons.mode_comment_rounded, color: const Color(0xFF1A9E8F));
    }
    if (type.startsWith('ai_')) {
      return (icon: Icons.auto_awesome_rounded, color: AppColors.primary);
    }
    if (type == 'trial_expired') {
      return (icon: Icons.timer_off_rounded, color: const Color(0xFFE5603B));
    }
    if (type.startsWith('swap')) {
      return (icon: Icons.swap_horiz_rounded, color: const Color(0xFFE8A020));
    }
    if (type == 'earning' || type == 'payment' || type == 'refund' || type.contains('payout')) {
      return (icon: Icons.account_balance_wallet_rounded, color: const Color(0xFF27AE60));
    }
    return (icon: Icons.notifications_rounded, color: AppColors.primary);
  }

  /// Alerts sent to admins (backend notifyAdmins): which admin screen opens.
  static Widget? _adminTarget(String type) => switch (type) {
        'admin_listing' => const AdminListingsScreen(),
        'admin_verification' || 'admin_document' || 'admin_payout_account' => const AdminVerificationsScreen(),
        'admin_dispute' => const AdminDisputesScreen(),
        'admin_report' => const AdminModerationScreen(),
        'admin_request' => const AdminCatalogScreen(),
        'admin_support' => const AdminSupportScreen(),
        'admin_payment_alert' || 'admin_certificate' => const AdminAlertsScreen(),
        'admin_payout_batch' => const AdminPayoutsScreen(),
        _ => null,
      };

  /// True when tapping the notification leads somewhere.
  static bool isActionable(String type) =>
      !{'system', 'payment', 'earning', 'refund'}.contains(type);

  /// Opens the screen a notification is about.
  static Future<void> open(NavigatorState nav, Map<String, dynamic> n) async {
    final type = '${n['type'] ?? ''}';
    final ref = '${n['reference_id'] ?? ''}';
    Widget? target = _adminTarget(type);

    if (target != null) {
      // Admin queue alerts: handled above.
    } else if (type == 'chat_message' || type == 'enquiry_message') {
      target = const ChatsListScreen();
    } else if (type.startsWith('booking') ||
        type == 'event_ticket' ||
        type.contains('dispute')) {
      if (ref.isNotEmpty && type != 'event_ticket') {
        try {
          final api = ApiService();
          final booking = await api.getBookingById(ref);
          if (booking.isNotEmpty) {
            final me = ApiService.userIdFromToken(await api.currentAccessToken());
            target = BookingTrackingScreen(
              booking: booking,
              isClient: booking['client_id'] == me,
            );
          }
        } catch (_) {}
      }
      target ??= const BookingsScreen();
    } else if (type == 'service_review') {
      target = const MyServicesListScreen();
    } else if (type == 'identity_check' || type == 'provider_verification') {
      target = const VerificationCenterScreen();
    } else if (StoreRules.showPlans && type == 'trial_expired') {
      target = const SubscriptionPlansScreen();
    } else if (type == 'post_comment' ||
        type == 'event_comment' ||
        type == 'group_comment' ||
        type == 'ai_city_pulse') {
      target = const FeedsScreen();
    } else if (type.startsWith('swap')) {
      // Straight to that swap (details, counter, timeline); else the hub.
      target = ref.isNotEmpty ? SwapDetailScreen(swapId: ref) : const SkillSwapDashboardScreen();
    }

    if (target != null) {
      nav.push(MaterialPageRoute(builder: (_) => target!));
    }
  }
}

/// The live popup: slides down from the top over any screen.
/// Tap opens it, swipe up dismisses, it hides itself after a few seconds.
class InAppNotification {
  static OverlayEntry? _current;

  static void show(GlobalKey<NavigatorState> navKey, Map<String, dynamic> n) {
    final overlay = navKey.currentState?.overlay;
    if (overlay == null) return;
    final title = '${n['title'] ?? ''}'.trim();
    final message = '${n['message'] ?? ''}'.trim();
    if (title.isEmpty && message.isEmpty) return;

    _current?.remove();
    HapticFeedback.mediumImpact();

    late OverlayEntry entry;
    void close() {
      if (_current == entry) _current = null;
      if (entry.mounted) entry.remove();
    }

    entry = OverlayEntry(
      builder: (_) => _Banner(
        title: title,
        message: message,
        type: '${n['type'] ?? ''}',
        onDismiss: close,
        onTap: () {
          close();
          final id = '${n['id'] ?? ''}';
          if (id.isNotEmpty) {
            ApiService().markNotificationRead(id).catchError((_) {});
            NotificationCenter.instance.markOneRead();
          }
          final nav = navKey.currentState;
          if (nav == null) return;
          final type = '${n['type'] ?? ''}';
          if (NotificationRouter.isActionable(type)) {
            NotificationRouter.open(nav, n);
          } else {
            nav.push(MaterialPageRoute(builder: (_) => const NotificationsScreen()));
          }
        },
      ),
    );
    _current = entry;
    overlay.insert(entry);
  }
}

class _Banner extends StatefulWidget {
  final String title;
  final String message;
  final String type;
  final VoidCallback onDismiss;
  final VoidCallback onTap;

  const _Banner({
    required this.title,
    required this.message,
    required this.type,
    required this.onDismiss,
    required this.onTap,
  });

  @override
  State<_Banner> createState() => _BannerState();
}

class _BannerState extends State<_Banner> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
    reverseDuration: const Duration(milliseconds: 220),
  );
  late final Animation<Offset> _slide = Tween(
    begin: const Offset(0, -1.4),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _c, curve: Curves.easeOutBack, reverseCurve: Curves.easeIn));
  Timer? _timer;
  double _drag = 0;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _c.forward();
    _timer = Timer(const Duration(milliseconds: 5000), _dismiss);
  }

  Future<void> _dismiss() async {
    if (_closing) return;
    _closing = true;
    _timer?.cancel();
    if (mounted) await _c.reverse();
    widget.onDismiss();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = NotificationRouter.style(widget.type);
    final top = MediaQuery.of(context).padding.top + 8;
    return Positioned(
      top: top,
      left: 12,
      right: 12,
      child: SlideTransition(
        position: _slide,
        child: Transform.translate(
          offset: Offset(0, _drag.clamp(-200, 0)),
          child: GestureDetector(
            onTap: widget.onTap,
            onVerticalDragUpdate: (d) => setState(() => _drag += d.delta.dy),
            onVerticalDragEnd: (d) {
              if (_drag < -24 || (d.primaryVelocity ?? 0) < -300) {
                _dismiss();
              } else {
                setState(() => _drag = 0);
              }
            },
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: s.color.withValues(alpha: 0.18)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.14),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [s.color, Color.lerp(s.color, Colors.white, 0.25)!],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(s.icon, color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (widget.title.isNotEmpty)
                            Text(
                              widget.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textDark,
                              ),
                            ),
                          if (widget.message.isNotEmpty)
                            Text(
                              widget.message,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: 12.5,
                                height: 1.35,
                                color: AppColors.textGrey,
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: _dismiss,
                      icon: Icon(Icons.close_rounded, size: 18, color: Colors.grey.shade500),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
