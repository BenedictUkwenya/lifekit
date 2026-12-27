import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import '../../../core/utils/booking_status_label.dart';
import '../../../core/utils/system_messages.dart';
import '../../../core/utils/tbilisi_time.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/booking_status.dart';
import 'package:lifekit_frontend/core/widgets/chunky.dart';
import 'package:lifekit_frontend/core/widgets/app_lottie.dart';
import '../../../core/widgets/lifekit_loader.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/utils/error_handler.dart';
import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/notification_center.dart';
import '../../../core/utils/store_rules.dart';
import '../../provider/screens/subscription_plans_screen.dart';
import 'report_user_screen.dart';

class ChatDetailScreen extends StatefulWidget {
  final dynamic otherUser;
  final List
  bookings; // Passed to contextually switch, though usually 1-on-1 per booking now

  const ChatDetailScreen({
    super.key,
    required this.otherUser,
    required this.bookings,
  });

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen>
    with WidgetsBindingObserver {
  final ApiService _apiService = ApiService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final SupabaseClient _supabase = Supabase.instance.client;
  RealtimeChannel? _messagesChannel;
  RealtimeChannel? _typingChannel;
  Timer? _typingDebounceTimer;
  Timer? _typingVisibilityTimer;
  bool _hasBooking = false;

  List<dynamic> messages = [];
  bool isLoading = true;
  bool isSending = false;
  bool _sendingPhoto = false;
  bool _isOtherUserTyping = false;
  bool _isTypingBroadcastActive = false;
  String _subscriptionTier = 'free';
  bool _isLoadingTier = false;
  bool _hasLoadedTier = false;
  List<String> get _savedReplies {
    final l10n = AppLocalizations.of(context);
    return [l10n.chatReplyOnWay, l10n.chatReplyPricing, l10n.chatReplyToday, l10n.chatReplyUpdate];
  }

  // Current Booking Context
  late dynamic currentBooking;
  bool isChatLocked = false;

  // Email sign-ins have no Supabase client session, so the id comes from
  // our own access token (auth.currentUser was always null for them).
  String? _myId;

  bool get _isProviderForCurrentBooking {
    if (!_hasBooking) return false;
    final currentUserId = _myId;
    if (currentUserId == null) return false;
    return currentBooking['provider_id'] == currentUserId;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _messageController.addListener(_onMessageInputChanged);
    _loadSubscriptionTier();
    _apiService.currentAccessToken().then((t) {
      final id = ApiService.userIdFromToken(t);
      if (mounted && id != null) setState(() => _myId = id);
    });
    // Open the booking that has unread messages (or the newest message):
    // several bookings with one person share a chat row, and opening a
    // different, empty booking looked like the messages had vanished.
    if (widget.bookings.isNotEmpty) {
      _selectBooking(_bookingToOpen(widget.bookings));
    }
  }

  static int _unreadOf(dynamic b) => int.tryParse('${b['unread_count'] ?? 0}') ?? 0;

  static dynamic _bookingToOpen(List<dynamic> bookings) {
    DateTime at(dynamic b) =>
        DateTime.tryParse('${b['last_message_at'] ?? ''}') ?? DateTime(1970);
    final sorted = List<dynamic>.from(bookings)
      ..sort((a, b) {
        final unread = (_unreadOf(b) > 0 ? 1 : 0) - (_unreadOf(a) > 0 ? 1 : 0);
        if (unread != 0) return unread;
        return at(b).compareTo(at(a));
      });
    return sorted.first;
  }

  void _selectBooking(dynamic booking) {
    setState(() {
      currentBooking = booking;
      _hasBooking = true;
      // Check Status for Locking
      String status = BookingStatus.normalize(booking['status']);
      isChatLocked = BookingStatus.isClosed(status);
    });
    // Messages for the open chat don't pop up as notifications.
    NotificationCenter.instance.openChatBookingId = booking['id'].toString();
    _fetchMessages();
    _subscribeToMessages(booking['id'].toString());
    _subscribeToTyping(booking['id'].toString());
  }

  Future<void> _subscribeToMessages(String bookingId) async {
    if (_messagesChannel != null) {
      await _supabase.removeChannel(_messagesChannel!);
    }

    _messagesChannel = _supabase.channel('public:messages:booking:$bookingId');
    _messagesChannel!.onPostgresChanges(
      event: PostgresChangeEvent.insert,
      schema: 'public',
      table: 'messages',
      filter: PostgresChangeFilter(
        type: PostgresChangeFilterType.eq,
        column: 'booking_id',
        value: bookingId,
      ),
      callback: (payload) {
        final record = payload.newRecord;
        if (!mounted) return;
        final recordId = record['id'];
        if (recordId != null && messages.any((m) => m['id'] == recordId)) {
          return;
        }
        setState(() => messages.add(record));
        _scrollToBottom();
      },
    );

    _messagesChannel!.subscribe();
  }

  Future<void> _subscribeToTyping(String bookingId) async {
    if (_typingChannel != null) {
      await _supabase.removeChannel(_typingChannel!);
    }

    _typingChannel = _supabase.channel('public:typing:booking:$bookingId');
    _typingChannel!.onBroadcast(
      event: 'typing',
      callback: (payload) {
        if (!mounted) return;
        final currentUserId = _myId;
        final senderId = payload['sender_id']?.toString();
        if (currentUserId != null && senderId == currentUserId) return;

        final isTyping = payload['is_typing'] == true;
        _typingVisibilityTimer?.cancel();

        if (isTyping) {
          setState(() => _isOtherUserTyping = true);
          _typingVisibilityTimer = Timer(const Duration(seconds: 3), () {
            if (!mounted) return;
            setState(() => _isOtherUserTyping = false);
          });
        } else {
          setState(() => _isOtherUserTyping = false);
        }
      },
    );

    _typingChannel!.subscribe();
  }

  Future<void> _fetchMessages({bool isPolling = false}) async {
    try {
      final data = await _apiService.getMessages(currentBooking['id']);
      if (mounted) {
        setState(() {
          messages = data;
          if (!isPolling) isLoading = false;
        });
        if (!isPolling) _scrollToBottom();
      }
      try {
        await _apiService.markChatAsRead(currentBooking['id'].toString());
      } catch (_) {}
    } catch (e) {
      if (!isPolling) setState(() => isLoading = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty || isChatLocked) return;

    final content = _messageController.text;
    _messageController.clear();
    _broadcastTyping(isTyping: false);
    setState(() => isSending = true);

    try {
      final masked = await _apiService.sendMessage(currentBooking['id'], content);
      if (!mounted) return;
      setState(() => isSending = false);
      // Before the provider confirms, contact details are hidden.
      if (masked) AppToast.info(context, AppLocalizations.of(context).enqContactHidden);
      _fetchMessages(isPolling: true);
      _scrollToBottom();
    } catch (e) {
      setState(() => isSending = false);
      if (!mounted) return;
      AppToast.info(context, appErrorMessage(context, e));
    }
  }

  /// Pick a photo, upload it, and send it (with any typed text as caption).
  Future<void> _sendPhoto() async {
    if (isChatLocked || _sendingPhoto) return;
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1280,
      imageQuality: 75,
    );
    if (picked == null || !mounted) return;
    HapticFeedback.selectionClick();
    final caption = _messageController.text.trim();
    setState(() => _sendingPhoto = true);
    try {
      final url = await _apiService.uploadChatImage(File(picked.path));
      await _apiService.sendMessage(currentBooking['id'], caption, imageUrl: url);
      if (!mounted) return;
      _messageController.clear();
      _fetchMessages(isPolling: true);
      _scrollToBottom();
    } catch (e) {
      if (mounted) AppToast.error(context, appErrorMessage(context, e));
    } finally {
      if (mounted) setState(() => _sendingPhoto = false);
    }
  }

  void _openPhoto(String url) {
    Navigator.push(
      context,
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black,
        pageBuilder: (_, _, _) => _PhotoViewer(url: url),
        transitionsBuilder: (_, anim, _, child) => FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  void _onMessageInputChanged() {
    if (!_hasBooking || isChatLocked) return;
    _typingDebounceTimer?.cancel();

    final hasText = _messageController.text.trim().isNotEmpty;
    if (!hasText) {
      _broadcastTyping(isTyping: false);
      return;
    }

    _typingDebounceTimer = Timer(const Duration(milliseconds: 650), () {
      _broadcastTyping(isTyping: true);
    });
  }

  Future<void> _broadcastTyping({required bool isTyping}) async {
    if (_typingChannel == null || !_hasBooking) return;
    if (!isTyping && !_isTypingBroadcastActive) return;

    final userId = _myId;
    try {
      await _typingChannel!.sendBroadcastMessage(
        event: 'typing',
        payload: {
          'booking_id': currentBooking['id'],
          'sender_id': userId,
          'is_typing': isTyping,
          'ts': DateTime.now().millisecondsSinceEpoch,
        },
      );
      _isTypingBroadcastActive = isTyping;
    } catch (_) {}
  }

  Future<void> _loadSubscriptionTier() async {
    if (_isLoadingTier) return;
    _isLoadingTier = true;
    try {
      final tier = await _apiService.getCurrentSubscriptionTier();
      setState(() {
        _subscriptionTier = tier.toLowerCase();
        _hasLoadedTier = true;
        _hasLoadedTier = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _subscriptionTier = 'free';
        _hasLoadedTier = true;
      });
    } finally {
      _isLoadingTier = false;
    }
  }

  Future<void> _onSavedRepliesTap() async {
    if (_isLoadingTier) return;
    if (!_hasLoadedTier) await _loadSubscriptionTier();

    final tier = _subscriptionTier.toLowerCase();
    final hasAccess = tier == 'pro' || tier == 'business';
    if (!mounted) return;
    if (hasAccess) {
      _showSavedRepliesSheet();
    } else {
      _showUpgradeToProSheet();
    }
  }

  void _showUpgradeToProSheet() {
    // iOS: no upgrade prompts until Apple In-App Purchase exists (see StoreRules).
    if (!StoreRules.showUpgrades) {
      AppToast.info(context, AppLocalizations.of(context).featureNotAvailable);
      return;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 26),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 50,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.18),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.bolt_rounded,
                    color: AppColors.primary,
                    size: 30,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  AppLocalizations.of(context).txUpgradeToProToUseSaved,
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1A1C1E),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  AppLocalizations.of(context).txSaveTimeByInsertingPreWritten,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    height: 1.45,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.push(
                        this.context,
                        MaterialPageRoute(
                          builder: (_) => const SubscriptionPlansScreen(),
                        ),
                      );
                    },
                    style: chunky(ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      shadowColor: AppColors.primary.withOpacity(0.35),
                    )),
                    child: Text(
                      AppLocalizations.of(context).txUpgradeNow,
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showSavedRepliesSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 20),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 50,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  AppLocalizations.of(context).txSavedReplies,
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1A1C1E),
                  ),
                ),
                const SizedBox(height: 12),
                ..._savedReplies.map((reply) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8F9FC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: ListTile(
                      onTap: () {
                        Navigator.pop(context);
                        _messageController.text = reply;
                        _messageController.selection =
                            TextSelection.fromPosition(
                              TextPosition(offset: reply.length),
                            );
                      },
                      title: Text(
                        reply,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.north_west_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatMessageTime(dynamic rawTime) {
    final parsed = DateTime.tryParse(rawTime?.toString() ?? '');
    if (parsed == null) return '';
    final local = parsed.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final period = local.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  @override
  void dispose() {
    NotificationCenter.instance.openChatBookingId = null;
    WidgetsBinding.instance.removeObserver(this);
    _broadcastTyping(isTyping: false);
    if (_messagesChannel != null) {
      _supabase.removeChannel(_messagesChannel!);
    }
    if (_typingChannel != null) {
      _supabase.removeChannel(_typingChannel!);
    }
    _typingDebounceTimer?.cancel();
    _typingVisibilityTimer?.cancel();
    _messageController.removeListener(_onMessageInputChanged);
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _hasBooking) {
      _subscribeToMessages(currentBooking['id'].toString());
      _subscribeToTyping(currentBooking['id'].toString());
      _fetchMessages(isPolling: true);
    } else if (state == AppLifecycleState.paused) {
      _broadcastTyping(isTyping: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA), // Light grey background
      appBar: _buildModernAppBar(),
      body: Column(
        children: [
          // 1. UNIQUE: Service Context Ticket
          _buildServiceTicket(),

          // 1b. Swap Contract banner (swap bookings only)
          _buildSwapContractBanner(),

          // 1c. Sticky deadline banner (confirmed bookings only)
          _buildDeadlineBanner(),

          // 2. Chat Area
          Expanded(
            child: isLoading
                ? const Center(child: LifeKitLoader(showSlowHint: false))
                : messages.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 20,
                    ),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages[index];
                      // null sender_id = system message (handled inside
                      // _buildMessageBubble). A non-null id that is NOT the
                      // other user's id means the current user sent it.
                      final senderId = msg['sender_id'];
                      final bool isMe =
                          senderId != null &&
                          senderId != widget.otherUser['id'];
                      return _buildMessageBubble(msg, isMe);
                    },
                  ),
          ),

          // 3. Input Area OR Locked Message
          if (isChatLocked)
            _buildLockedFooter()
          else
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_isProviderForCurrentBooking) _buildQuickActionBar(),
                _buildTypingIndicator(),
                _buildInputArea(),
              ],
            ),
        ],
      ),
    );
  }

  // --- WIDGETS ---

  AppBar _buildModernAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      leading: const BackButton(color: Colors.black),
      titleSpacing: 0,
      title: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: Colors.grey[200],
            backgroundImage: widget.otherUser['profile_picture_url'] != null
                ? CachedNetworkImageProvider(
                    widget.otherUser['profile_picture_url'],
                  )
                : null,
            child: widget.otherUser['profile_picture_url'] == null
                ? const Icon(Icons.person, size: 20, color: Colors.grey)
                : null,
          ),
          const SizedBox(width: 12),
          // Expanded lets the Column take remaining space and prevents
          // long names from overflowing into the action icons.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.otherUser['full_name'] ?? 'User',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        if (_hasBooking &&
            BookingStatus.normalize(currentBooking['status']) ==
                BookingStatus.booked &&
            !parseApiDate(currentBooking['scheduled_time']).isAfter(DateTime.now()))
          IconButton(
            icon: const Icon(
              Icons.check_circle_outline_rounded,
              color: Color(0xFF22C55E),
            ),
            tooltip: AppLocalizations.of(context).txMarkAsDone,
            onPressed: _markAsDone,
          ),
        IconButton(
          icon: const Icon(Icons.report_outlined, color: Colors.black),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    ReportUserScreen(targetUserId: widget.otherUser['id']),
              ),
            );
          },
        ),
        const SizedBox(width: 10),
      ],
    );
  }

  // ── Swap Contract Banner ───────────────────────────────────────────────
  Widget _buildSwapContractBanner() {
    if (currentBooking == null) return const SizedBox.shrink();
    final price = currentBooking!['total_price'] ?? 0;
    if (price != 0) return const SizedBox.shrink(); // not a swap

    final String status = BookingStatus.normalize(currentBooking!['status']);
    Color statusColor;
    String statusLabel;
    IconData statusIcon;
    switch (status) {
      case BookingStatus.booked:
        statusColor = Colors.green.shade600;
        statusLabel = AppLocalizations.of(context).bookingStatusBooked;
        statusIcon = Icons.check_circle_outline;
        break;
      case BookingStatus.completed:
        statusColor = const Color(0xFF3B82F6);
        statusLabel = AppLocalizations.of(context).bookingStatusCompleted;
        statusIcon = Icons.verified_outlined;
        break;
      case BookingStatus.cancelled:
      case BookingStatus.lateCancelled:
        statusColor = Colors.red.shade400;
        statusLabel = AppLocalizations.of(context).bookingStatusCancelled;
        statusIcon = Icons.cancel_outlined;
        break;
      default:
        statusColor = AppColors.primary;
        statusLabel = AppLocalizations.of(context).bookingStatusAwaitingConfirmation;
        statusIcon = Icons.hourglass_empty_rounded;
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withOpacity(0.07),
            const Color(0xFF3B82F6).withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.swap_horiz,
              color: AppColors.primary,
              size: 16,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context).txSkillSwapContract,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                  ),
                ),
                if (status == BookingStatus.requested)
                  Text(
                    AppLocalizations.of(context).txWaitingForTheOtherPartyTo,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: Colors.black45,
                    ),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(statusIcon, size: 11, color: statusColor),
                const SizedBox(width: 4),
                Text(
                  statusLabel,
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // The "Ticket" at the top showing what we are talking about
  // ── Deadline sticky banner ────────────────────────────────────────────────
  Widget _buildDeadlineBanner() {
    if (currentBooking == null) return const SizedBox.shrink();
    final String status = BookingStatus.normalize(currentBooking['status']);
    if (status != BookingStatus.booked) return const SizedBox.shrink();

    final DateTime? scheduledTime = DateTime.tryParse(
      currentBooking['scheduled_time'] ?? '',
    )?.toLocal();
    if (scheduledTime == null) return const SizedBox.shrink();

    final now = DateTime.now();
    final diff = scheduledTime.difference(now);

    // Grace: show up to 30 min past start
    if (diff.inMinutes < -30) return const SizedBox.shrink();

    final at = toTbilisi(scheduledTime);
    final today = tbilisiNow();
    final todayMidnight = DateTime.utc(today.year, today.month, today.day);
    final scheduledMidnight = DateTime.utc(at.year, at.month, at.day);
    final dayDiff = scheduledMidnight.difference(todayMidnight).inDays;

    String bannerText;
    Color bannerColor;
    IconData bannerIcon;

    if (diff.inMinutes <= 120) {
      bannerText = AppLocalizations.of(context).chatBannerNow;
      bannerColor = Colors.red.shade600;
      bannerIcon = Icons.alarm_on_rounded;
    } else if (dayDiff == 0) {
      bannerText = AppLocalizations.of(context).chatBannerTodayAt(DateFormat.Hm(Localizations.localeOf(context).toLanguageTag()).format(at));
      bannerColor = AppColors.primary;
      bannerIcon = Icons.today_rounded;
    } else if (dayDiff == 1) {
      bannerText = AppLocalizations.of(context).chatBannerTomorrow;
      bannerColor = Colors.orange.shade700;
      bannerIcon = Icons.event_rounded;
    } else if (dayDiff == 2) {
      bannerText = AppLocalizations.of(context).chatBannerInTwoDays;
      bannerColor = Colors.blue.shade600;
      bannerIcon = Icons.calendar_today_rounded;
    } else {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      color: bannerColor.withOpacity(0.1),
      child: Row(
        children: [
          Icon(bannerIcon, color: bannerColor, size: 15),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              bannerText,
              style: TextStyle(
                color: bannerColor,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceTicket() {
    if (currentBooking == null) return const SizedBox();

    final serviceName = currentBooking['services']?['title'] ?? 'Service';
    final price = currentBooking['total_price'] ?? 0;
    bool isSwap = price == 0;
    String status = BookingStatus.normalize(currentBooking['status']);
    // Unread messages in the *other* bookings with this person.
    final otherUnread = widget.bookings
        .where((b) => b['id'] != currentBooking['id'])
        .fold<int>(0, (sum, b) => sum + _unreadOf(b));

    return GestureDetector(
      key: const Key('chat_booking_switcher'),
      behavior: HitTestBehavior.opaque,
      onTap: widget.bookings.length > 1 ? _showBookingSwitcher : null,
      child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              isSwap ? Icons.swap_horiz : Icons.receipt_long,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  serviceName,
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                Text(
                  bookingStatusLabel(status, AppLocalizations.of(context)),
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: _getStatusColor(status),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          if (widget.bookings.length > 1) ...[
            if (otherUnread > 0) _unreadBadge(otherUnread),
            const Icon(
              Icons.keyboard_arrow_down,
              color: Colors.grey,
            ), // Tap to switch booking
          ],
        ],
      ),
      ),
    );
  }

  Widget _unreadBadge(int n) => Container(
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(10)),
        child: Text(n > 99 ? '99+' : '$n',
            style: GoogleFonts.poppins(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
      );

  /// All bookings with this person; picking one switches the chat to it.
  void _showBookingSwitcher() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44, height: 5,
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(99)),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final b in widget.bookings)
                      ListTile(
                        key: Key('chat_booking_${b['id']}'),
                        selected: b['id'] == currentBooking?['id'],
                        selectedTileColor: AppColors.primary.withOpacity(0.06),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        leading: Icon(
                          (num.tryParse('${b['total_price']}') ?? 0) == 0
                              ? Icons.swap_horiz
                              : Icons.receipt_long,
                          color: AppColors.primary,
                        ),
                        title: Text(
                          '${b['services']?['title'] ?? 'Service'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${b['status'] ?? ''}'.toUpperCase(),
                          style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey[600]),
                        ),
                        trailing: _unreadOf(b) > 0 ? _unreadBadge(_unreadOf(b)) : null,
                        onTap: () {
                          Navigator.pop(ctx);
                          b['unread_count'] = 0; // reading it now
                          _selectBooking(b);
                        },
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

  /// Photo messages store "📷 Photo" as text for chat-list previews; the
  /// bubble shows the photo instead of that placeholder.
  bool _isPhotoPlaceholder(dynamic msg) =>
      (msg['image_url'] ?? '').toString().isNotEmpty &&
      (msg['content'] ?? '').toString().trim() == '📷 Photo';

  Widget _buildMessageBubble(dynamic msg, bool isMe) {
    // null sender_id = system-generated pill (booking confirmed, disputed, etc.)
    // The legacy 'SYSTEM' string check keeps old database rows rendering correctly.
    final bool isSystemMessage =
        msg['sender_id'] == null ||
        (msg['sender_id']?.toString().toUpperCase() == 'SYSTEM') ||
        (msg['type']?.toString().toLowerCase() == 'system');

    if (isSystemMessage) {
      return Center(
        child: Container(
          margin: const EdgeInsets.only(bottom: 10, top: 2),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          // Cap width so very long system messages wrap instead of overflow.
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.78,
          ),
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            localisedSystemMessage((msg['content'] ?? '').toString(), AppLocalizations.of(context)),
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final messageTime = _formatMessageTime(msg['created_at']);
    final isRead = msg['is_read'] == true;

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: isMe ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: isMe ? const Radius.circular(16) : Radius.zero,
            bottomRight: isMe ? Radius.zero : const Radius.circular(16),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: isMe
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            if ((msg['image_url'] ?? '').toString().startsWith('http')) ...[
              GestureDetector(
                onTap: () => _openPhoto(msg['image_url'].toString()),
                child: Hero(
                  tag: 'chat-img-${msg['id'] ?? msg['image_url']}',
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: CachedNetworkImage(
                      imageUrl: msg['image_url'].toString(),
                      width: 220,
                      height: 220,
                      fit: BoxFit.cover,
                      fadeInDuration: const Duration(milliseconds: 250),
                      placeholder: (_, _) => Container(
                        width: 220,
                        height: 220,
                        color: isMe ? Colors.white24 : Colors.grey.shade200,
                      ),
                      errorWidget: (_, _, _) => const SizedBox(
                        width: 220,
                        height: 120,
                        child: Icon(Icons.broken_image_outlined),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            if (!_isPhotoPlaceholder(msg))
              Padding(
                padding: EdgeInsets.only(top: (msg['image_url'] ?? '').toString().isNotEmpty ? 8 : 0),
                child: Text(
                  (msg['content'] ?? '').toString(),
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: isMe ? Colors.white : Colors.black87,
                  ),
                ),
              ),
            if (messageTime.isNotEmpty) const SizedBox(height: 6),
            if (messageTime.isNotEmpty)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    messageTime,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: isMe
                          ? Colors.white.withOpacity(0.85)
                          : Colors.grey.shade600,
                    ),
                  ),
                  if (isMe) ...[
                    const SizedBox(width: 4),
                    Icon(
                      isRead ? Icons.done_all_rounded : Icons.done_rounded,
                      size: 14,
                      color: isRead
                          ? const Color(0xFF59B8FF)
                          : Colors.grey.shade300,
                    ),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypingIndicator() {
    final typingName = (widget.otherUser['full_name'] ?? 'User').toString();
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: !_isOtherUserTyping
          ? const SizedBox.shrink()
          : Container(
              key: const ValueKey('typing-indicator'),
              margin: const EdgeInsets.only(left: 18, right: 18, bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '...',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    AppLocalizations.of(context).hcTyping('$typingName'),
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Colors.grey.shade700,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  void _applyQuickActionText(String text) {
    _messageController.text = text;
    _messageController.selection = TextSelection.fromPosition(
      TextPosition(offset: _messageController.text.length),
    );
  }

  Future<void> _markAsDone() async {
    if (!_hasBooking) return;
    final bookingId = currentBooking['id']?.toString();
    if (bookingId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          AppLocalizations.of(context).txMarkAsDone,
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
        ),
        content: Text(
          AppLocalizations.of(context).txThisWillMarkTheBookingAs,
          style: GoogleFonts.poppins(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppLocalizations.of(context).cancel, style: GoogleFonts.poppins()),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: chunky(ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF22C55E),
            )),
            child: Text(
              AppLocalizations.of(context).markDone,
              style: GoogleFonts.poppins(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _apiService.completeBooking(bookingId);
      if (!mounted) return;
      AppToast.success(context, AppLocalizations.of(context).chatMarkedDone);
      _fetchMessages(isPolling: true); // refreshes booking status
    } catch (e) {
      if (!mounted) return;
      AppToast.info(context, appErrorMessage(context, e));
    }
  }

  Widget _buildQuickActionBar() {
    final l10n = AppLocalizations.of(context);
    // Ready-made replies (the old chips typed "Mark Complete" etc. as text).
    final actions = [l10n.chatQuickWhere, l10n.chatQuickOnMyWay, l10n.chatQuickSeeYou];

    return SizedBox(
      height: 50,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemBuilder: (context, index) {
          final label = actions[index];
          return ActionChip(
            label: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
            backgroundColor: AppColors.primary.withOpacity(0.1),
            shape: StadiumBorder(
              side: BorderSide(color: AppColors.primary.withOpacity(0.25)),
            ),
            onPressed: () => _applyQuickActionText(label),
          );
        },
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemCount: actions.length,
      ),
    );
  }

  // The "Beautiful" Floating Input
  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      color: Colors.transparent, // Floating feel
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      decoration: InputDecoration(
                        hintText: AppLocalizations.of(context).chatTypeMessage,
                        hintStyle: GoogleFonts.poppins(color: Colors.grey[400]),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: AppLocalizations.of(context).chatSendPhoto,
                    icon: _sendingPhoto
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(Icons.image_outlined, color: Colors.grey[600]),
                    onPressed: _sendingPhoto ? null : _sendPhoto,
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.bolt_rounded,
                      color: AppColors.primary.withOpacity(0.9),
                    ),
                    onPressed: _onSavedRepliesTap,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: isSending ? null : _sendMessage,
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.4),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: isSending
                  ? const Padding(
                      padding: EdgeInsets.all(15),
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(
                      Icons.send_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // The "Chat Locked" Footer
  Widget _buildLockedFooter() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20),
        ],
      ),
      child: Column(
        children: [
          const Icon(Icons.lock_outline, color: Colors.grey, size: 30),
          const SizedBox(height: 8),
          Text(
            bookingStatusLabel('${currentBooking['status']}', AppLocalizations.of(context)),
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          Text(
            AppLocalizations.of(context).txMessagingIsDisabledForCompletedOr,
            style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const AppLottie(AppAnim.chat, size: 130),
          const SizedBox(height: 16),
          Text(
            AppLocalizations.of(context).txSayHello,
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          Text(
            AppLocalizations.of(context).txStartTheConversationToDiscussDetails,
            style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[400]),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    final normalized = BookingStatus.normalize(status);
    if (normalized == BookingStatus.booked) return Colors.green;
    if (normalized == BookingStatus.awaitingConfirmation) {
      return const Color(0xFFE08A00);
    }
    if (normalized == BookingStatus.completed) return AppColors.primary;
    if (normalized == BookingStatus.cancelled ||
        normalized == BookingStatus.lateCancelled) {
      return Colors.red;
    }
    return Colors.orange;
  }
}

/// Full-screen photo with pinch-to-zoom; tap or swipe back to close.
class _PhotoViewer extends StatelessWidget {
  final String url;
  const _PhotoViewer({required this.url});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        systemOverlayStyle: SystemUiOverlayStyle.light,
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Center(
          child: InteractiveViewer(
            minScale: 1,
            maxScale: 4,
            child: CachedNetworkImage(imageUrl: url, fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }
}
