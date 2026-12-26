import 'package:flutter/material.dart';
import 'package:lifekit_frontend/core/widgets/motion.dart';
import 'package:lifekit_frontend/core/widgets/app_lottie.dart';
import '../../../core/utils/time_ago.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/widgets/skeleton.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/app_cache.dart';

import '../../../core/services/notification_center.dart';
import '../widgets/in_app_notification.dart';
import '../../../core/utils/dates.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final ApiService _apiService = ApiService();
  List<dynamic> notifications = [];
  bool isLoading = true;

  final NotificationCenter _center = NotificationCenter.instance;

  @override
  void initState() {
    super.initState();
    // New ones appear at the top of the list instead of as a popup.
    _center.inboxOpen = true;
    _center.addListener(_onLive);
    // Paint cached notifications instantly, then revalidate
    final cached = AppCache.instance.get<List<dynamic>>('notifications');
    if (cached != null) {
      notifications = cached;
      isLoading = false;
    }
    _fetchNotifications();
  }

  @override
  void dispose() {
    _center.inboxOpen = false;
    _center.removeListener(_onLive);
    super.dispose();
  }

  void _onLive() {
    final n = _center.latest;
    if (n == null || !mounted) return;
    if (notifications.any((x) => '${x['id']}' == '${n['id']}')) return;
    setState(() => notifications.insert(0, Map<String, dynamic>.from(n)));
  }

  Future<void> _fetchNotifications() async {
    try {
      final data = await _apiService.getNotifications();
      if (mounted) {
        setState(() {
          notifications = data;
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  // --- ACTIONS ---

  Future<void> _markAllRead() async {
    // 1. Optimistic UI Update
    setState(() {
      for (var n in notifications) {
        n['is_read'] = true;
      }
    });

    // 2. Call API
    try {
      await _apiService.markAllNotificationsRead();
      _center.markAllRead();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_outline, color: Colors.white),
              const SizedBox(width: 10),
              Text(
                AppLocalizations.of(context).txAllNotificationsMarkedAsRead,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(16),
          elevation: 4,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      // Handle error if needed
    }
  }

  Future<void> _deleteNotification(int index, String id) async {
    // 1. Remove from list immediately
    setState(() {
      notifications.removeAt(index);
    });

    // 2. Call API
    try {
      await _apiService.deleteNotification(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.delete_outline, color: Colors.white),
              const SizedBox(width: 10),
              Text(
                AppLocalizations.of(context).txNotificationDeleted,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(16),
          elevation: 4,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      // Ideally revert UI change here if fail, but for delete it's rare
      print("Delete failed: $e");
    }
  }

  Future<void> _handleTap(dynamic notif) async {
    // Mark as read
    if (notif['is_read'] == false) {
      setState(() {
        final index = notifications.indexOf(notif);
        if (index != -1) notifications[index]['is_read'] = true;
      });
      _apiService.markNotificationRead(notif['id']);
      _center.markOneRead();
    }

    final type = notif['type']?.toString() ?? '';
    if (NotificationRouter.isActionable(type)) {
      await NotificationRouter.open(
        Navigator.of(context),
        Map<String, dynamic>.from(notif),
      );
    }
    // system / payment / earning — no navigation, just marking read is enough
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Colors.black),
        title: Text(
          AppLocalizations.of(context).settingsNotifications,
          style: GoogleFonts.poppins(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          // MARK ALL READ BUTTON
          if (notifications.isNotEmpty)
            TextButton(
              onPressed: _markAllRead,
              child: Text(
                AppLocalizations.of(context).txMarkAllRead,
                style: GoogleFonts.poppins(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
      body: isLoading
          ? const SkeletonList(count: 8, thumbSize: 44)
          : notifications.isEmpty
          ? _buildEmptyState()
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () {
                AppCache.instance.invalidate('notifications');
                return _fetchNotifications();
              },
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                itemCount: notifications.length,
                itemBuilder: (context, index) => Builder(builder: (context) {
                  final notif = notifications[index];
                  return _buildDismissibleItem(notif, index);
                }).cascadeIn(index),
              ),
            ),
    );
  }

  // Wraps item in Dismissible to allow Swipe-to-Delete
  Widget _buildDismissibleItem(dynamic notif, int index) {
    return Dismissible(
      key: Key(notif['id']),
      direction: DismissDirection.endToStart, // Swipe left to delete
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.only(right: 20),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      onDismissed: (direction) {
        _deleteNotification(index, notif['id']);
      },
      child: _buildNotificationItem(notif),
    );
  }

  Widget _buildEmptyState() {
    return EmptyState(
      icon: Icons.notifications_none_rounded,
      anim: AppAnim.cat,
      title: AppLocalizations.of(context).txNoNotificationsYet,
    );
  }

  Widget _buildNotificationItem(dynamic notif) {
    final bool isRead = notif['is_read'] ?? false;
    final String type = notif['type'] ?? 'system';
    final DateTime created = parseApiDate(notif['created_at']);
    final String timeAgo = _getTimeAgo(created);

    // Types that navigate somewhere on tap
    final bool isActionable = NotificationRouter.isActionable(type);

    return GestureDetector(
      onTap: () => _handleTap(notif),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isRead ? Colors.white : const Color(0xFFFFF9FA),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isRead
                ? Colors.grey.shade200
                : AppColors.primary.withOpacity(0.3),
          ),
          boxShadow: isRead
              ? []
              : [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.05),
                    blurRadius: 5,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildIcon(type),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          notif['title'] ?? 'Notification',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: isRead ? Colors.black : AppColors.primary,
                          ),
                        ),
                      ),
                      if (!isRead)
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(left: 6),
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    notif['message'] ?? '',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        timeAgo,
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          color: Colors.grey[400],
                        ),
                      ),
                      if (isActionable) ...[
                        const SizedBox(width: 6),
                        Text(
                          AppLocalizations.of(context).hcTapToView,
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            color: AppColors.primary.withOpacity(0.6),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            if (isActionable)
              Padding(
                padding: const EdgeInsets.only(left: 4, top: 2),
                child: Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: Colors.grey[300],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildIcon(String type) {
    final st = NotificationRouter.style(type);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: st.color.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(st.icon, size: 20, color: st.color),
    );
  }

  String _getTimeAgo(DateTime date) => formatTimeAgo(context, date);
}
