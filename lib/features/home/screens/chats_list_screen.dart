import 'package:flutter/material.dart';
import 'package:lifekit_frontend/core/widgets/motion.dart';
import 'package:lifekit_frontend/core/widgets/app_lottie.dart';
import '../../../core/utils/system_messages.dart';
import '../../../core/widgets/skeleton.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/app_cache.dart';
import 'chat_detail_screen.dart';
import 'enquiry_chat_screen.dart';
import '../../../core/widgets/empty_state.dart';
import '../../services/screens/store_screen.dart';
import '../../../l10n/app_localizations.dart';

class ChatsListScreen extends StatefulWidget {
  const ChatsListScreen({super.key});

  @override
  State<ChatsListScreen> createState() => _ChatsListScreenState();
}

class _ChatsListScreenState extends State<ChatsListScreen>
    with SingleTickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();
  late TabController _tabController;

  List<dynamic> allConversations = [];
  List<dynamic> filteredConversations = [];
  /// "Ask a question" threads (before any booking).
  List<dynamic> enquiries = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    // SWR: paint cached data immediately, then revalidate
    final cached = AppCache.instance.get<List<dynamic>>('conversations');
    if (cached != null) {
      allConversations = cached;
      filteredConversations = cached;
      isLoading = false;
    }
    _fetchChats();
    _fetchEnquiries();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      filteredConversations = allConversations.where((chat) {
        final name = (chat['other_user']['full_name'] ?? '')
            .toString()
            .toLowerCase();
        final lastMessage = (chat['last_message'] ?? '')
            .toString()
            .toLowerCase();
        // Also search by service title
        final bookings = chat['bookings'] as List;
        bool serviceMatch = bookings.any(
          (b) => (b['services']['title'] ?? '')
              .toString()
              .toLowerCase()
              .contains(query),
        );

        return name.contains(query) ||
            serviceMatch ||
            lastMessage.contains(query);
      }).toList();
    });
  }

  List<dynamic> get _activeConversations =>
      filteredConversations.where((chat) => chat['is_active'] == true).toList();

  List<dynamic> get _finishedConversations =>
      filteredConversations.where((chat) => chat['is_active'] != true).toList();

  String _formatRelativeTime(dynamic rawTime) {
    if (rawTime == null) return '';
    final parsed = DateTime.tryParse(rawTime.toString());
    if (parsed == null) return '';

    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    final localTime = parsed.toLocal();
    final diff = now.difference(localTime);

    if (diff.inSeconds < 60) return l10n.chatsJustNow;
    if (diff.inMinutes < 60) return l10n.timeShortMin(diff.inMinutes);
    if (diff.inHours < 24) return l10n.timeShortHour(diff.inHours);
    if (diff.inHours < 48) return l10n.chatsYesterday;
    if (diff.inDays < 7) return l10n.timeShortDay(diff.inDays);
    return '${localTime.day}/${localTime.month}';
  }

  Future<void> _fetchChats() async {
    try {
      final data = await _apiService.getConversations();
      if (mounted) {
        setState(() {
          allConversations = data;
          filteredConversations = data;
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
      print("Error fetching chats: $e");
    }
  }

  Future<void> _fetchEnquiries() async {
    try {
      final data = await _apiService.getEnquiries();
      if (mounted) setState(() => enquiries = data);
    } catch (_) {
      // Questions are optional here; bookings chats still load.
    }
  }

  Future<void> _openEnquiry(dynamic enquiry) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EnquiryChatScreen(enquiry: Map<String, dynamic>.from(enquiry)),
      ),
    );
    if (mounted) _fetchEnquiries();
  }

  Future<void> _navigateToDetail(dynamic otherUser, List bookings) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ChatDetailScreen(otherUser: otherUser, bookings: bookings),
      ),
    );
    // Back from the chat: refresh so read chats lose their unread badge.
    if (mounted) _fetchChats();
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFFFAFAFA),
        body: const SkeletonList(count: 8, thumbSize: 52),
      );
    }

    final l10n = AppLocalizations.of(context);
    final currentList = _tabController.index == 0
        ? _activeConversations
        : _finishedConversations;
    final isActiveTab = _tabController.index == 0;

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAFAFA),
        elevation: 0,
        centerTitle: false,
        // Back arrow only when pushed (from a notification), not as a tab.
        automaticallyImplyLeading: Navigator.canPop(context),
        title: Padding(
          padding: const EdgeInsets.only(left: 8.0),
          child: Text(
            l10n.chatsTitle,
            style: GoogleFonts.poppins(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: 24,
            ),
          ),
        ),
        actions: [
          const SizedBox(width: 20),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () {
        AppCache.instance.clear(); // a pull means fresh data
        _fetchEnquiries();
        return _fetchChats();
      },
        color: AppColors.primary,
        child: ListView(
          padding: const EdgeInsets.all(20),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search, color: Colors.grey),
                  hintText: l10n.chatsSearchHint,
                  hintStyle: GoogleFonts.poppins(
                    color: Colors.grey,
                    fontSize: 13,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            const SizedBox(height: 24),
            if (allConversations.isNotEmpty) ...[
              Text(
                l10n.chatsRecentContacts,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[700],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 90,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: allConversations.length,
                  itemBuilder: (context, index) => Builder(builder: (context) {
                    return _buildActiveAvatar(allConversations[index]);
                  }).cascadeIn(index),
                ),
              ),
              const SizedBox(height: 18),
            ],
            if (enquiries.isNotEmpty) ...[
              Text(
                l10n.enqSectionTitle,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[700],
                ),
              ),
              const SizedBox(height: 10),
              ...enquiries.map(_buildEnquiryTile),
              const SizedBox(height: 18),
            ],
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: TabBar(
                controller: _tabController,
                labelColor: AppColors.primary,
                unselectedLabelColor: Colors.grey[600],
                indicatorColor: AppColors.primary,
                labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w700),
                unselectedLabelStyle: GoogleFonts.poppins(
                  fontWeight: FontWeight.w500,
                ),
                tabs: [
                  Tab(text: l10n.chatsTabActive),
                  Tab(text: l10n.chatsTabFinished),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (currentList.isEmpty)
              _buildTabEmptyState(isActiveTab)
            else
              ...currentList.map((chat) => _buildModernChatTile(chat)),
          ],
        ),
      ),
    );
  }

  Widget _buildEnquiryTile(dynamic e) {
    final l10n = AppLocalizations.of(context);
    final other = (e['other_user'] as Map?) ?? const {};
    final name = (other['full_name'] ?? '').toString();
    final pic = (other['profile_picture_url'] ?? '').toString();
    final service = (e['service'] as Map?)?['title']?.toString();
    final last = (e['last_message'] as Map?)?['content']?.toString() ?? '';
    final unread = (e['unread_count'] as num?)?.toInt() ?? 0;
    return Pressable(
      pressedScale: 0.98,
      onTap: () => _openEnquiry(e),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: unread > 0 ? AppColors.primary.withValues(alpha: 0.25) : Colors.black.withValues(alpha: 0.04),
          ),
        ),
        child: Row(children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.primary.withValues(alpha: 0.08),
            backgroundImage: pic.isNotEmpty ? CachedNetworkImageProvider(pic) : null,
            child: pic.isEmpty
                ? Text(name.isNotEmpty ? name[0].toUpperCase() : '?',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.primary))
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600)),
                ),
                Text(_formatRelativeTime(e['last_message_at']),
                    style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey[500])),
              ]),
              const SizedBox(height: 2),
              Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(l10n.enqLabel,
                      style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.primary)),
                ),
                if (service != null && service.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(service,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey[600])),
                  ),
                ],
              ]),
              const SizedBox(height: 4),
              Text(last,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 12.5,
                    color: unread > 0 ? Colors.black87 : Colors.grey[600],
                    fontWeight: unread > 0 ? FontWeight.w600 : FontWeight.w400,
                  )),
            ]),
          ),
          if (unread > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: const BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.all(Radius.circular(20))),
              child: Text('$unread',
                  style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _buildTabEmptyState(bool isActiveTab) {
    final l10n = AppLocalizations.of(context);
    // Active tab: explain how chats start and offer the next step.
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: EmptyState(
        icon: Icons.chat_bubble_outline_rounded,
        anim: AppAnim.chat,
        title: isActiveTab ? l10n.chatsNoActive : l10n.chatsPastWillAppear,
        message: isActiveTab ? l10n.chatsEmptyHint : null,
        actionLabel: isActiveTab ? l10n.cartBrowseServices : null,
        onAction: isActiveTab
            ? () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const StoreScreen()),
                )
            : null,
      ),
    );
  }

  Widget _buildActiveAvatar(dynamic chat) {
    final otherUser = chat['other_user'];
    final pic = otherUser['profile_picture_url'];
    final bookings = chat['bookings'] as List;

    return GestureDetector(
      onTap: () => _navigateToDetail(otherUser, bookings),
      child: Container(
        margin: const EdgeInsets.only(right: 16),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(2), // Border width
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primary.withOpacity(0.5),
                  width: 2,
                ), // The "Ring"
              ),
              child: CircleAvatar(
                radius: 28,
                backgroundColor: Colors.grey[200],
                backgroundImage: pic != null
                    ? CachedNetworkImageProvider(pic)
                    : null,
                child: pic == null
                    ? Text(
                        (otherUser['full_name'] ?? 'U')[0].toUpperCase(),
                        style: const TextStyle(color: Colors.black54),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              (otherUser['full_name'] ?? 'User').split(' ')[0],
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModernChatTile(dynamic chat) {
    final l10n = AppLocalizations.of(context);
    final otherUser = chat['other_user'];
    final bookings = chat['bookings'] as List;
    final unreadCount = int.tryParse('${chat['unread_count'] ?? 0}') ?? 0;
    final hasUnread = unreadCount > 0;
    final String lastActive = _formatRelativeTime(chat['last_message_time']);
    final String lastMessage =
        (chat['last_message'] ?? '').toString().trim().isEmpty
        ? l10n.chatsNoMessagesYet
        : localisedSystemMessage(chat['last_message'].toString(), l10n);

    String serviceContext = l10n.chatsGeneral;
    if (bookings.isNotEmpty) {
      serviceContext = bookings[0]['services']['title'];
      if (bookings.length > 1) serviceContext += " +${bookings.length - 1}";
    }

    return GestureDetector(
      onTap: () => _navigateToDetail(otherUser, bookings),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Avatar
            Stack(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: Colors.grey[100],
                  backgroundImage: otherUser['profile_picture_url'] != null
                      ? CachedNetworkImageProvider(
                          otherUser['profile_picture_url'],
                        )
                      : null,
                  child: otherUser['profile_picture_url'] == null
                      ? const Icon(Icons.person, color: Colors.grey)
                      : null,
                ),
                // Online Dot
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: chat['is_active'] == true
                          ? Colors.green
                          : Colors.grey.shade400,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 16),

            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          otherUser['full_name'] ?? 'User',
                          style: GoogleFonts.poppins(
                            fontWeight: hasUnread
                                ? FontWeight.w700
                                : FontWeight.w600,
                            fontSize: 15,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      // Wrap in Flexible so this side can never push
                      // the name text off-screen.
                      Flexible(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (lastActive.isNotEmpty)
                              Text(
                                lastActive,
                                style: GoogleFonts.poppins(
                                  fontSize: 10,
                                  color: Colors.grey,
                                ),
                              ),
                            if (lastActive.isNotEmpty) const SizedBox(width: 6),
                            // Hard cap so a long title can't overflow, and
                            // shrinks further when the row is tight.
                            Flexible(
                              child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 90),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF5F7FA),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  serviceContext,
                                  style: GoogleFonts.poppins(
                                    fontSize: 10,
                                    color: Colors.grey[800],
                                    fontWeight: FontWeight.w500,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                              ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    lastMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 12.5,
                      color: Colors.grey[700],
                      fontWeight: hasUnread ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            hasUnread
                ? Container(
                    width: 24,
                    height: 24,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      unreadCount > 99 ? '99+' : '$unreadCount',
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: unreadCount > 99 ? 8 : 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                : const Icon(Icons.chevron_right, size: 18, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}
