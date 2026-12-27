import 'package:flutter_animate/flutter_animate.dart';
import 'dart:io';
import 'package:lifekit_frontend/core/widgets/chunky.dart';
import '../../../core/utils/error_handler.dart';
import 'package:flutter/material.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/app_toast.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';
import '../../../core/utils/share_text.dart';
import '../../../core/widgets/app_lottie.dart';
import '../widgets/photo_viewer.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/app_cache.dart';
import '../widgets/comments_sheet.dart';
import 'event_detail_screen.dart';
import 'feed_detail_screen.dart';
import 'notifications_screen.dart';
import 'saved_posts_screen.dart';

import '../../services/screens/service_booking_detail_screen.dart';
import '../../services/screens/skill_swap_dashboard_screen.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/utils/dates.dart';
import '../../groups/widgets/all_groups_tab.dart';
import '../../groups/screens/create_group_screen.dart';
import '../../profile/screens/provider_profile_screen.dart';
import '../../../core/utils/category_icons.dart' show LineGlyph;
import '../../../core/widgets/lk_ui.dart';

// ─────────────────────────────────────────────
// FEEDS SCREEN
// ─────────────────────────────────────────────
/// Which tabs a FeedsScreen shows: the bottom bar has separate Feed and
/// Communities (events + groups) tabs; pushed screens show all three.
enum FeedsSection { all, feed, community }

class FeedsScreen extends StatefulWidget {
  final FeedsSection section;
  const FeedsScreen({super.key, this.section = FeedsSection.all});

  @override
  State<FeedsScreen> createState() => _FeedsScreenState();
}

class _FeedsScreenState extends State<FeedsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ApiService _apiService = ApiService();

  // 0 = posts, 1 = events, 2 = groups.
  late final List<int> _tabs = switch (widget.section) {
    FeedsSection.feed => const [0],
    FeedsSection.community => const [1, 2],
    FeedsSection.all => const [0, 1, 2],
  };

  List<dynamic> posts = [];
  List<dynamic> events = [];
  bool isLoading = true;
  int unreadNotifications = 0;

  // Infinite scroll
  bool _hasMorePosts = true;
  bool _loadingMorePosts = false;

  // Event filtering + search state (persists across tab switches)
  String _selectedCategory = 'All';
  String _eventSearchQuery = '';
  final TextEditingController _eventSearchController = TextEditingController();

  List<Map<String, dynamic>> _buildCategories(AppLocalizations l10n) => [
    {'key': 'All', 'label': l10n.eventsCatAll, 'emoji': '🌟'},
    {'key': 'Theatre', 'label': l10n.eventsCatTheatre, 'emoji': '🎭'},
    {'key': 'Sport', 'label': l10n.eventsCatSport, 'emoji': '🏀'},
    {'key': 'Festival', 'label': l10n.eventsCatFestival, 'emoji': '🎉'},
    {'key': 'Tourism', 'label': l10n.eventsCatTourism, 'emoji': '🏛️'},
    {'key': 'Music', 'label': l10n.eventsCatMusic, 'emoji': '🎵'},
    {'key': 'Food', 'label': l10n.eventsCatFood, 'emoji': '🍽️'},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    // SWR: paint from cache immediately, then revalidate in background
    _loadFromCache();
    _fetchData();
    _loadMyPic();
  }

  // The composer shows the user's own photo (it was always a placeholder).
  String? _myPic;
  Future<void> _loadMyPic() async {
    try {
      final p = (await ApiService().getUserProfile())['profile'];
      final url = p is Map ? '${p['profile_picture_url'] ?? ''}' : '';
      if (mounted && url.isNotEmpty) setState(() => _myPic = url);
    } catch (_) {}
  }

  void _loadFromCache() {
    final cachedPosts = AppCache.instance.get<List<dynamic>>('feeds');
    final cachedEvents = AppCache.instance.get<List<dynamic>>('events');
    if ((cachedPosts != null || cachedEvents != null) && mounted) {
      setState(() {
        if (cachedPosts != null) posts = cachedPosts;
        if (cachedEvents != null) events = cachedEvents;
        isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _eventSearchController.dispose();
    super.dispose();
  }

  /// Topic chip in use (null = everything / Trending).
  String? _topic;
  bool _topicLoading = false;

  Future<void> _selectTopic(String? topic) async {
    if (topic == _topic) return;
    HapticFeedback.selectionClick();
    setState(() {
      _topic = topic;
      _topicLoading = true;
    });
    try {
      final page = await _apiService.getFeeds(tag: topic);
      if (!mounted || _topic != topic) return;
      setState(() {
        posts = page;
        _hasMorePosts = page.length >= ApiService.feedPageSize;
      });
    } catch (e) {
      if (mounted) AppToast.error(context, appErrorMessage(context, e));
    } finally {
      if (mounted && _topic == topic) setState(() => _topicLoading = false);
    }
  }

  Future<void> _fetchData({bool force = false}) async {
    try {
      final postsData = await _apiService.getFeeds(force: force, tag: _topic);
      final eventsData = await _apiService.getEvents();
      final counts = await _apiService.getUnreadCounts();

      if (mounted) {
        setState(() {
          posts = postsData;
          _hasMorePosts = postsData.length >= ApiService.feedPageSize;
          events = eventsData;
          unreadNotifications = counts['notifications'] ?? 0;
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  List<dynamic> get _featuredEvents =>
      events.where((e) => e['is_featured'] == true).toList();

  List<dynamic> get _filteredEvents {
    var list = events;
    if (_selectedCategory != 'All') {
      list = list
          .where(
            (e) =>
                (e['category'] ?? '').toString().toLowerCase() ==
                _selectedCategory.toLowerCase(),
          )
          .toList();
    }
    if (_eventSearchQuery.isNotEmpty) {
      list = list
          .where(
            (e) => (e['title'] ?? '').toString().toLowerCase().contains(
              _eventSearchQuery.toLowerCase(),
            ),
          )
          .toList();
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LkBackground(
        child: SafeArea(
          bottom: false,
          child: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) => [
              SliverAppBar(
                // Solid: the header slides back over the posts when scrolling
                // up, and a see-through one made "Feeds" overlap the cards.
                backgroundColor: const Color(0xFFF3E3E7),
                surfaceTintColor: Colors.transparent,
                scrolledUnderElevation: 0,
                elevation: 0,
                floating: true,
                snap: true,
                centerTitle: false,
                toolbarHeight: 72,
                titleSpacing: 20,
                // Back arrow only when pushed (e.g. from a notification), not as a tab.
                automaticallyImplyLeading: Navigator.canPop(context),
                title: Text(widget.section == FeedsSection.community ? l10n.communities : l10n.navFeeds,
                    style: Lk.title()),
                actions: [
                  LkRoundButton(
                    glyph: 'M6 3h12v18l-6-4-6 4z',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SavedPostsScreen()),
                    ),
                  ),
                  const SizedBox(width: 10),
                  LkRoundButton(
                    glyph: Lk.gBell,
                    tooltip: l10n.notificationsTitle,
                    dot: unreadNotifications > 0,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                    ).then((_) => _fetchData()),
                  ),
                  const SizedBox(width: 20),
                ],
                bottom: _tabs.length < 2 ? null : PreferredSize(
                  preferredSize: const Size.fromHeight(64),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                    child: Container(
                      height: 52,
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(26),
                        boxShadow: Lk.shadow(),
                      ),
                      child: Row(
                        children: List.generate(_tabs.length, (pos) {
                          final i = _tabs[pos];
                          final labels = [l10n.feedsTabFeeds, l10n.feedsTabEvents, l10n.homeTabGroups];
                          final glyphs = [
                            Lk.gGrid,
                            'M4 6h16v14H4z M4 10h16 M8 3v4 M16 3v4',
                            'M8.5 11a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7z M2 20c0-3.6 2.9-6 6.5-6s6.5 2.4 6.5 6 M16 4.3a3.5 3.5 0 0 1 0 6.4 M18 14.5c2.4.8 4 2.8 4 5.5',
                          ];
                          final isSelected = _tabController.index == pos;
                          return Expanded(
                            child: Pressable(
                              onTap: () {
                                _tabController.animateTo(pos);
                                setState(() {});
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOut,
                                decoration: BoxDecoration(
                                  color: isSelected ? AppColors.primary : Colors.transparent,
                                  borderRadius: BorderRadius.circular(21),
                                ),
                                alignment: Alignment.center,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    LineGlyph(
                                      glyphs[i],
                                      size: 17,
                                      color: isSelected ? Colors.white : Lk.muted,
                                    ),
                                    const SizedBox(width: 7),
                                    Text(
                                      labels[i],
                                      style: GoogleFonts.poppins(
                                        color: isSelected ? Colors.white : Lk.muted,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            body: isLoading
                ? const _FeedSkeleton()
                : TabBarView(
                    controller: _tabController,
                    children: [
                      for (final i in _tabs)
                        [_buildFeedsList, _buildEventsTab, _buildGroupsTab][i](),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  // ─── TAB 1: FEEDS ───────────────────────────
  void _openComposeSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ComposePostSheet(
        onPosted: (newPost) {
          HapticFeedback.mediumImpact();
          setState(() => posts.insert(0, newPost));
          AppToast.success(context, AppLocalizations.of(context).feedsPosted);
        },
      ),
    );
  }

  /// Loads the next page when the user reaches the end of the feed.
  Future<void> _loadMorePosts() async {
    if (_loadingMorePosts || !_hasMorePosts) return;
    _loadingMorePosts = true;
    try {
      final page = await _apiService.getFeeds(offset: posts.length, tag: _topic);
      if (!mounted) return;
      final known = posts.map((p) => p['id']).toSet();
      setState(() {
        // Ranking can shift between requests; skip anything already shown.
        posts = [...posts, ...page.where((p) => !known.contains(p['id']))];
        _hasMorePosts = page.length >= ApiService.feedPageSize;
      });
    } catch (_) {
      // Leave _hasMorePosts as-is so scrolling back down retries.
    } finally {
      _loadingMorePosts = false;
    }
  }

  // Start downloading the next few posts' first photo before they scroll into
  // view, so slow connections show photos sooner. Each URL only once.
  final Set<String> _prefetched = {};
  void _prefetchAfter(BuildContext context, int i) {
    for (var j = i + 1; j <= i + 3 && j < posts.length; j++) {
      final urls = posts[j]['image_urls'];
      if (urls is List && urls.isNotEmpty && urls.first is String) {
        final url = urls.first as String;
        if (_prefetched.add(url)) {
          precacheImage(CachedNetworkImageProvider(url), context).catchError((_) {});
        }
      }
    }
  }

  Widget _buildFeedsList() {
    return RefreshIndicator(
      onRefresh: () => _fetchData(force: true),
      color: AppColors.primary,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
        itemCount: posts.length + 2 + (_hasMorePosts && posts.isNotEmpty ? 1 : 0),
        itemBuilder: (context, index) => Builder(builder: (context) {
          // index 0 = compose box
          if (index == 0) return _buildComposeBox();
          // index 1 = trending tags strip (+ empty state when there are no posts)
          if (index == 1) {
            if (posts.isEmpty) {
              return Column(children: [
                _buildTrendingStrip(),
                const SizedBox(height: 24),
                const AppLottie(AppAnim.chat, size: 140),
                const SizedBox(height: 8),
                Text(AppLocalizations.of(context).feedsEmptyTitle,
                    style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(AppLocalizations.of(context).feedsEmptyBody,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[600])),
              ]);
            }
            return _buildTrendingStrip();
          }
          // Last row: reaching it loads the next page.
          if (index == posts.length + 2) {
            WidgetsBinding.instance.addPostFrameCallback((_) => _loadMorePosts());
            return const SizedBox(height: 120, child: SkeletonList(count: 1, thumbSize: 44, padding: EdgeInsets.zero));
          }
          final post = posts[index - 2];
          _prefetchAfter(context, index - 2);
          return _FeedCard(
            key: ValueKey(post['id']),
            post: post,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => FeedDetailScreen(post: post)),
            ),
            onDeleted: () {
              final deletedId = post['id'];
              setState(() => posts.removeWhere((p) => p['id'] == deletedId));
            },
          );
        }).cascadeIn(index),
      ),
    );
  }

  Widget _buildComposeBox() {
    final l10n = AppLocalizations.of(context);
    return Pressable(
      onTap: _openComposeSheet,
      pressedScale: 0.98,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: Lk.card(radius: 28),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(color: Lk.blush, shape: BoxShape.circle),
                  child: CircleAvatar(
                    radius: 20,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.10),
                    backgroundImage: _myPic != null ? CachedNetworkImageProvider(_myPic!) : null,
                    child: _myPic != null
                        ? null
                        : const LineGlyph(
                            'M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8z M4 21c0-4 3.6-7 8-7s8 3 8 7',
                            size: 20,
                            color: AppColors.primary,
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.feedsWhatsOnYourMind,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(color: Colors.grey[500], fontSize: 13.5),
                  ),
                ),
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: const LineGlyph(Lk.gPlus, size: 20, stroke: 2.2),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                _ComposeQuickBtn(
                  glyph: 'M3 5h18v14H3z M3 16l5-5 4 4 3-3 6 6 M15.5 9.5a1.5 1.5 0 1 0 0-.01',
                  label: l10n.feedsPhoto,
                  color: const Color(0xFF8DC7A0),
                ),
                _ComposeQuickBtn(
                  glyph: 'M3 12V3h9l9 9-9 9z M7.5 7.5h.01',
                  label: l10n.feedsTag,
                  color: const Color(0xFF8FB1E6),
                ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    l10n.feedsPost,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Topic chips: tap to see only that kind of post; "Trending" shows all.
  Widget _buildTrendingStrip() {
    final l10n = AppLocalizations.of(context);
    final topics = <(String?, String, String, Color)>[
      (null, _TagChip.glyphs['trending']!, l10n.feedsTrending, AppColors.primary),
      ('skill_offer', _TagChip.glyphs['skill_offer']!, l10n.feedsTrendingSkillOffer, _TagChip.colors['skill_offer']!),
      ('tip', _TagChip.glyphs['tip']!, l10n.feedsTrendingTips, _TagChip.colors['tip']!),
      ('swap', _TagChip.glyphs['swap']!, l10n.feedsTrendingSwap, _TagChip.colors['swap']!),
      ('looking_for', _TagChip.glyphs['looking_for']!, l10n.feedsTrendingLookingFor, _TagChip.colors['looking_for']!),
      ('service', _TagChip.glyphs['service']!, l10n.feedsTrendingServices, _TagChip.colors['service']!),
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(
              children: [
                for (final t in topics)
                  Pressable(
                    key: Key('feed_topic_${t.$1 ?? 'all'}'),
                    onTap: () => _selectTopic(t.$1),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.only(right: 8),
                      height: 40,
                      padding: const EdgeInsets.only(left: 5, right: 14),
                      decoration: BoxDecoration(
                        color: _topic == t.$1 ? AppColors.primary : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: _topic == t.$1
                            ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.28), blurRadius: 12, offset: const Offset(0, 5))]
                            : Lk.shadow(0.7),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: _topic == t.$1 ? Colors.white.withValues(alpha: 0.22) : t.$4,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: LineGlyph(t.$2, size: 15, stroke: 2),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            t.$3,
                            style: GoogleFonts.poppins(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: _topic == t.$1 ? Colors.white : Lk.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            child: _topicLoading
                ? const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: LinearProgressIndicator(minHeight: 3, color: AppColors.primary, backgroundColor: Lk.blush),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  // ─── TAB 2: EVENTS ──────────────────────────
  // ─── TAB 3: GROUPS (Communities) ────────────
  List<dynamic>? _groups;

  Future<void> _loadGroups() async {
    try {
      final data = await _apiService.getGroups();
      if (mounted) setState(() => _groups = data);
    } catch (_) {
      if (mounted) setState(() => _groups ??= []);
    }
  }

  Widget _buildGroupsTab() {
    if (_groups == null) {
      // Paint cached groups at once, refresh behind them.
      _groups = AppCache.instance.get<List<dynamic>>('groups');
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadGroups());
      if (_groups == null) return const SkeletonList(count: 4);
    }
    final l10n = AppLocalizations.of(context);
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () {
        AppCache.instance.invalidatePrefix('groups');
        return _loadGroups();
      },
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Pressable(
              onTap: () async {
                final created = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => const CreateGroupScreen()),
                );
                if (created == true) _loadGroups();
              },
              child: Container(
                height: 52,
                decoration: Lk.card(radius: 26),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                      child: const Icon(Icons.add_rounded, color: Colors.white, size: 19),
                    ),
                    const SizedBox(width: 10),
                    Text(l10n.groupsCreateGroup,
                        style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600, color: Lk.ink)),
                  ],
                ),
              ),
            ),
          ),
          Expanded(child: AllGroupsTab(groups: _groups!, onRefresh: _loadGroups)),
        ],
      ),
    );
  }

  Widget _buildEventsTab() {
    return RefreshIndicator(
      onRefresh: () {
        AppCache.instance.clear(); // a pull means fresh data
        return _fetchData();
      },
      color: AppColors.primary,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          // 0. Search bar
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF2F2F7),
                borderRadius: BorderRadius.circular(14),
              ),
              child: TextField(
                controller: _eventSearchController,
                onChanged: (v) => setState(() => _eventSearchQuery = v),
                decoration: InputDecoration(
                  hintText: AppLocalizations.of(context).eventsSearchHint,
                  hintStyle: GoogleFonts.poppins(
                    color: Colors.grey,
                    fontSize: 13,
                  ),
                  prefixIcon: const Icon(
                    Icons.search,
                    color: Colors.grey,
                    size: 20,
                  ),
                  suffixIcon: _eventSearchQuery.isNotEmpty
                      ? GestureDetector(
                          onTap: () {
                            _eventSearchController.clear();
                            setState(() => _eventSearchQuery = '');
                          },
                          child: const Icon(
                            Icons.close,
                            color: Colors.grey,
                            size: 18,
                          ),
                        )
                      : null,
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),

          // 1. Hero Carousel (hide when searching)
          // (and when there are no events at all: it was an empty grey block)
          if (_eventSearchQuery.isEmpty &&
              (_featuredEvents.isNotEmpty || events.isNotEmpty)) ...[
            if (_featuredEvents.isNotEmpty)
              _EventCarousel(events: _featuredEvents)
            else
              _EventCarousel(events: events.take(4).toList()),
            const SizedBox(height: 12),
          ],

          // 2. Category chips (hide when searching)
          if (_eventSearchQuery.isEmpty)
            _CategoriesRow(
              categories: _buildCategories(AppLocalizations.of(context)),
              selected: _selectedCategory,
              onSelect: (cat) => setState(() => _selectedCategory = cat),
            ),

          const SizedBox(height: 12),

          // 3. Popular Today heading
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _eventSearchQuery.isNotEmpty
                      ? AppLocalizations.of(context).eventsSearchResults
                      : AppLocalizations.of(context).eventsPopularToday,
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Icon(Icons.sort, color: Colors.black87),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // 4. Events grid
          if (_filteredEvents.isEmpty)
            Padding(
              padding: const EdgeInsets.all(40),
              child: Center(
                child: Builder(builder: (context) {
                  final l10n = AppLocalizations.of(context);
                  // Nothing at all coming up (not just an empty filter):
                  // say so warmly instead of blaming the category.
                  final nothingAtAll = _eventSearchQuery.isEmpty && _selectedCategory == 'All';
                  return Column(
                    children: [
                      Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.08),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          nothingAtAll ? Icons.celebration_outlined : Icons.event_busy_outlined,
                          size: 36,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        _eventSearchQuery.isNotEmpty
                            ? l10n.eventsNoFoundFor(_eventSearchQuery)
                            : nothingAtAll
                                ? l10n.eventsNoneUpcomingTitle
                                : l10n.eventsNoInCategory,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          color: Colors.black87,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      if (nothingAtAll) ...[
                        const SizedBox(height: 6),
                        Text(
                          l10n.eventsNoneUpcomingBody,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(color: Colors.grey[600], fontSize: 13, height: 1.4),
                        ),
                      ],
                    ],
                  );
                }),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.78,
                ),
                itemCount: _filteredEvents.length,
                itemBuilder: (context, index) =>
                    _EventGridCard(event: _filteredEvents[index]),
              ),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ─── TAB 3: GROUPS ──────────────────────────
}

// ─────────────────────────────────────────────
// FEED CARD  (thumbnail left, text right)
// ─────────────────────────────────────────────
class _FeedCard extends StatefulWidget {
  final dynamic post;
  final VoidCallback? onTap;
  final VoidCallback? onDeleted;
  const _FeedCard({super.key, required this.post, this.onTap, this.onDeleted});

  @override
  State<_FeedCard> createState() => _FeedCardState();
}

class _FeedCardState extends State<_FeedCard> with TickerProviderStateMixin {
  void _openAuthor(String name, String? pic) {
    final id = '${widget.post['user_id'] ?? ''}';
    if (id.isEmpty) return;
    HapticFeedback.selectionClick();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProviderProfileScreen(providerId: id, providerName: name, providerPic: pic),
      ),
    );
  }

  final ApiService _apiService = ApiService();
  bool isLiked = false;
  int likeCount = 0;
  int commentsCount = 0;
  bool isBookmarked = false;
  String? myId;
  late AnimationController _heartController;
  late Animation<double> _heartScale;
  bool _showHeart = false;

  // Entrance animation
  late AnimationController _entranceController;
  late Animation<double> _entranceFade;
  late Animation<Offset> _entranceSlide;

  @override
  void initState() {
    super.initState();
    likeCount = widget.post['likes_count'] ?? 0;
    isLiked = widget.post['is_liked_by_me'] ?? false;
    commentsCount = widget.post['comments_count'] ?? 0;
    isBookmarked = widget.post['is_saved_by_me'] == true;
    _heartController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _heartScale = CurvedAnimation(
      parent: _heartController,
      curve: Curves.easeOutBack,
    );
    // Entrance
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _entranceFade = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOut,
    );
    _entranceSlide =
        Tween<Offset>(begin: const Offset(0, 0.12), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _entranceController,
            curve: Curves.easeOutCubic,
          ),
        );
    _entranceController.forward();
    _loadMyId();
  }

  @override
  void dispose() {
    _heartController.dispose();
    _entranceController.dispose();
    super.dispose();
  }

  Future<void> _loadMyId() async {
    final id = await _apiService.getCurrentUserId();
    if (mounted) {
      setState(() {
        myId = id;
      });
    }
  }

  // Taps update the UI instantly; the server is told the wanted state. Only
  // the newest tap's reply is applied, so a late reply can't flip it back.
  int _likeSeq = 0;
  int _saveSeq = 0;

  void _setLiked(bool liked, int count) {
    isLiked = liked;
    likeCount = count < 0 ? 0 : count;
    // Keep the shared post map in sync so a list rebuild shows the same state.
    widget.post['is_liked_by_me'] = isLiked;
    widget.post['likes_count'] = likeCount;
  }

  void _handleLike() {
    HapticFeedback.lightImpact();
    final want = !isLiked;
    final prevLiked = isLiked;
    final prevCount = likeCount;
    setState(() => _setLiked(want, likeCount + (want ? 1 : -1)));
    final seq = ++_likeSeq;
    _apiService.toggleLike(widget.post['id'], liked: want).then((r) {
      if (!mounted || seq != _likeSeq) return;
      setState(() => _setLiked(r['is_liked_by_me'] ?? want, r['likes_count'] ?? likeCount));
    }).catchError((Object e) {
      if (!mounted || seq != _likeSeq) return;
      setState(() => _setLiked(prevLiked, prevCount));
      AppToast.error(context, AppLocalizations.of(context).feedsLikeFailed(appErrorMessage(context, e)));
    });
  }

  Future<void> _handleImageDoubleTapLike() async {
    setState(() => _showHeart = true);
    _heartController.forward(from: 0);
    Future.delayed(const Duration(milliseconds: 650), () {
      if (mounted) {
        setState(() => _showHeart = false);
      }
    });

    if (!isLiked) _handleLike();
  }

  void _handleBookmark() {
    HapticFeedback.selectionClick();
    final l10n = AppLocalizations.of(context);
    final want = !isBookmarked;
    setState(() {
      isBookmarked = want;
      widget.post['is_saved_by_me'] = want;
    });
    AppToast.success(context, want ? l10n.feedsSavedToBookmarks : l10n.feedsRemovedFromBookmarks);
    final seq = ++_saveSeq;
    _apiService.toggleBookmark(widget.post['id'], saved: want).catchError((Object e) {
      if (mounted && seq == _saveSeq) {
        setState(() {
          isBookmarked = !want;
          widget.post['is_saved_by_me'] = !want;
        });
        AppToast.error(context, l10n.feedsBookmarkFailed(appErrorMessage(context, e)));
      }
      return <String, dynamic>{};
    });
  }

  /// Share the post (text + link) through the system share sheet.
  void _sharePost(BuildContext anchor) {
    final l10n = AppLocalizations.of(context);
    final content = (widget.post['content'] ?? '').toString();
    final title = (widget.post['title'] ?? '').toString();
    final head = title.isNotEmpty ? '$title\n\n' : '';
    shareText(anchor, '$head$content\n\n${l10n.feedsSharedFromLifeKit} · https://www.lifekithub.com');
  }

  void _showPostOptions() {
    final bool isOwner = myId != null && widget.post['user_id'] == myId;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(0, 12, 0, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.flag_outlined),
              title: Text(
                AppLocalizations.of(context).feedsReportPost,
                style: GoogleFonts.poppins(),
              ),
              onTap: () async {
                final l10n = AppLocalizations.of(context);
                final messenger = ScaffoldMessenger.of(context);
                Navigator.pop(context);
                // Files a real report for the moderation queue (admin → Support → Reports).
                try {
                  await _apiService.reportUser(
                    reportedUserId: '${widget.post['user_id']}',
                    reason: 'Inappropriate post',
                    details:
                        'Post ${widget.post['id']}: ${'${widget.post['content'] ?? ''}'.characters.take(300)}',
                  );
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(l10n.feedsPostReported),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                } catch (_) {
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(l10n.feedsActionFailed),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
            ),
            if (!isOwner && widget.post['user_id'] != null)
              ListTile(
                leading: const Icon(Icons.block_rounded, color: Colors.red),
                title: Text(
                  AppLocalizations.of(context).feedsBlockUser,
                  style: GoogleFonts.poppins(color: Colors.red),
                ),
                onTap: () async {
                  final l10n = AppLocalizations.of(context);
                  final messenger = ScaffoldMessenger.of(context);
                  Navigator.pop(context);
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text(l10n.feedsBlockUser),
                      content: Text(l10n.feedsBlockUserConfirm),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: Text(
                            l10n.feedsBlockUser,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  );
                  if (confirmed != true) return;
                  try {
                    await _apiService.blockUser('${widget.post['user_id']}');
                    widget.onDeleted?.call(); // hide this post right away
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(l10n.feedsUserBlocked),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  } catch (_) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(l10n.feedsActionFailed),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
              ),
            ListTile(
              leading: const Icon(Icons.share_outlined),
              title: Text(
                AppLocalizations.of(context).feedsShare,
                style: GoogleFonts.poppins(),
              ),
              onTap: () {
                Navigator.pop(context);
                _sharePost(this.context);
              },
            ),
            if (isOwner)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: Text(
                  AppLocalizations.of(context).feedsDelete,
                  style: GoogleFonts.poppins(color: Colors.red),
                ),
                onTap: () async {
                  final l10n = AppLocalizations.of(context);
                  Navigator.pop(context);
                  try {
                    await _apiService.deletePost(widget.post['id']);
                    widget.onDeleted?.call();
                    if (mounted) {
                      AppToast.info(context, l10n.feedsPostDeleted);
                    }
                  } catch (e) {
                    if (mounted) {
                      AppToast.info(context, l10n.feedsDeleteFailed(appErrorMessage(context, e)));
                    }
                  }
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.post['profiles'] ?? {};
    final name = profile['full_name'] ?? 'User';
    // Most profiles have no username; "@user" on every post looked broken.
    final handle = '${profile['username'] ?? ''}'.trim();
    final pic = profile['profile_picture_url'];
    final title = widget.post['title'] as String? ?? '';
    final content = widget.post['content'] as String? ?? '';
    final tag = widget.post['tag'] as String? ?? 'general';
    final createdAt = widget.post['created_at'];

    // Collect image URLs — prefer image_urls array, fall back to image_url
    final rawUrls = widget.post['image_urls'];
    List<String> images = [];
    if (rawUrls is List && rawUrls.isNotEmpty) {
      images = rawUrls.whereType<String>().toList();
    } else if (widget.post['image_url'] is String &&
        (widget.post['image_url'] as String).isNotEmpty) {
      images = [widget.post['image_url'] as String];
    }

    final l10n = AppLocalizations.of(context);
    String dateLabel = '';
    if (createdAt != null) {
      try {
        final dt = parseApiDate(createdAt);
        final now = DateTime.now();
        final diff = now.difference(dt);
        if (diff.inMinutes < 1) {
          dateLabel = l10n.feedsJustNow;
        } else if (diff.inMinutes < 60) {
          dateLabel = l10n.feedsMinAgo(diff.inMinutes);
        } else if (diff.inHours < 24) {
          dateLabel = l10n.feedsHourAgo(diff.inHours);
        } else if (diff.inDays < 7) {
          dateLabel = l10n.feedsDayAgo(diff.inDays);
        } else {
          dateLabel = DateFormat('d MMM', l10n.localeName).format(dt);
        }
      } catch (_) {}
    }

    return FadeTransition(
      opacity: _entranceFade,
      child: SlideTransition(
        position: _entranceSlide,
        child: GestureDetector(
          onTap: widget.onTap,
          child: Container(
            margin: const EdgeInsets.only(bottom: 16),
            decoration: Lk.card(radius: 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Header ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 8, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Photo and name open the author's profile.
                      GestureDetector(
                        onTap: () => _openAuthor(name, pic),
                        child: CircleAvatar(
                          radius: 21,
                          backgroundColor: Lk.blush,
                          backgroundImage: pic != null
                              ? CachedNetworkImageProvider(pic)
                              : null,
                          child: pic == null
                              ? const LineGlyph(
                                  'M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8z M4 21c0-4 3.6-7 8-7s8 3 8 7',
                                  color: AppColors.primary,
                                  size: 20,
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: GestureDetector(
                                    onTap: () => _openAuthor(name, pic),
                                    child: Text(
                                      name,
                                      style: GoogleFonts.poppins(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14.5,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                _TagChip(tag: tag),
                              ],
                            ),
                            Text(
                              handle.isEmpty ? dateLabel : '@$handle · $dateLabel',
                              style: GoogleFonts.poppins(
                                color: Colors.grey[400],
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.more_horiz_rounded,
                          color: Colors.grey[400],
                        ),
                        onPressed: _showPostOptions,
                      ),
                    ],
                  ),
                ),

                // ── Text body ──
                if (title.isNotEmpty || content.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      14,
                      10,
                      14,
                      images.isEmpty ? 14 : 10,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (title.isNotEmpty)
                          Text(
                            title,
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              height: 1.3,
                            ),
                          ),
                        if (content.isNotEmpty) ...[
                          if (title.isNotEmpty) const SizedBox(height: 4),
                          Text(
                            content,
                            maxLines: images.isNotEmpty ? 2 : 5,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              color: Colors.black87,
                              fontSize: 13.5,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                // ── Images ──
                if (images.isNotEmpty)
                  GestureDetector(
                    onDoubleTap: _handleImageDoubleTapLike,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        14,
                        title.isEmpty && content.isEmpty ? 10 : 0,
                        14,
                        12,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: _PostImageGrid(
                          images: images,
                          showHeart: _showHeart,
                          heartScale: _heartScale,
                        ),
                      ),
                    ),
                  ),

                // ── Service CTA (only for service posts) ──
                if (widget.post['service_id'] != null)
                  _ServiceCTABlock(post: widget.post),


                // ── Footer ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                  child: Row(
                    children: [
                      _ActionBtn(
                        icon: isLiked
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        label: '$likeCount',
                        color: isLiked ? AppColors.primary : Lk.muted,
                        active: isLiked,
                        onTap: _handleLike,
                      ),
                      const SizedBox(width: 6),
                      _ActionBtn(
                        icon: Icons.chat_bubble_outline_rounded,
                        label: '$commentsCount',
                        color: Lk.muted,
                        active: false,
                        onTap: () => showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          builder: (_) => CommentsSheet(
                            postId: widget.post['id'],
                            onCommentPosted: () =>
                                setState(() => commentsCount++),
                            onCommentsDeleted: (n) => setState(
                                () => commentsCount = (commentsCount - n).clamp(0, 1 << 30)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Builder(
                        builder: (btnContext) => _ActionBtn(
                          icon: Icons.ios_share_rounded,
                          label: AppLocalizations.of(context).feedsShare,
                          color: Lk.muted,
                          active: false,
                          onTap: () => _sharePost(btnContext),
                        ),
                      ),
                      const Spacer(),
                      Pressable(
                        pressedScale: 0.85,
                        onTap: _handleBookmark,
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: AnimatedSwitcher(
                            duration: Motion.slow,
                            switchInCurve: Curves.elasticOut,
                            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                            child: Icon(
                              isBookmarked
                                  ? Icons.bookmark_rounded
                                  : Icons.bookmark_border_rounded,
                              key: ValueKey(isBookmarked),
                              color: isBookmarked ? AppColors.primary : Colors.grey[400],
                              size: 23,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// SERVICE CTA BLOCK  (Book / Swap buttons on service posts)
// ─────────────────────────────────────────────
class _ServiceCTABlock extends StatelessWidget {
  final dynamic post;
  const _ServiceCTABlock({required this.post});

  // Parse price label from title: "Title • ₦5000" → "₦5,000"
  String _priceLabel() {
    final title = post['title'] as String? ?? '';
    final parts = title.split(' • ');
    return parts.length > 1 ? parts.last.trim() : '';
  }

  @override
  Widget build(BuildContext context) {
    final serviceId = post['service_id'] as String;
    final providerId = post['user_id'] as String? ?? '';
    final titleParts = (post['title'] as String? ?? '').split(' • ');
    final serviceTitle = titleParts.first.trim();
    final priceLabel = _priceLabel();

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withOpacity(0.06),
            const Color(0xFF3B82F6).withOpacity(0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withOpacity(0.15)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        AppLocalizations.of(context).txService,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    if (priceLabel.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Text(
                        priceLabel,
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ],
                ),
                if (serviceTitle.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    serviceTitle,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Colors.black54,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          // Book button
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ServiceBookingDetailScreen(
                  providerId: providerId,
                  serviceId: serviceId,
                  serviceTitle: serviceTitle.isNotEmpty
                      ? serviceTitle
                      : 'Service',
                ),
              ),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, Color(0xFFB74B5C)],
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Text(
                AppLocalizations.of(context).hcBook,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Swap button
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const SkillSwapDashboardScreen(),
              ),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0xFF3B82F6).withOpacity(0.12),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFF3B82F6), width: 1.2),
              ),
              child: Text(
                AppLocalizations.of(context).hcSwap,
                style: GoogleFonts.poppins(
                  color: Color(0xFF3B82F6),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// COMPOSE QUICK BUTTON
// ─────────────────────────────────────────────
class _ComposeQuickBtn extends StatelessWidget {
  final String glyph;
  final String label;
  final Color color;
  const _ComposeQuickBtn({
    required this.glyph,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      padding: const EdgeInsets.only(left: 4, right: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F3F4),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: LineGlyph(glyph, size: 15, stroke: 2),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.poppins(
              color: Lk.ink,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// ACTION BUTTON (footer of feed card)
// ─────────────────────────────────────────────
class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool active;
  final VoidCallback onTap;
  const _ActionBtn({
    required this.icon,
    required this.label,
    required this.color,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Pressable(
      pressedScale: 0.9,
      onTap: onTap,
      child: AnimatedContainer(
        duration: Motion.fast,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active ? color.withValues(alpha: 0.10) : const Color(0xFFF7F3F4),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            // Icon pops with a bounce when it changes (e.g. like toggled).
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                // Like: a ring bursts out of the heart.
                if (active && icon == Icons.favorite_rounded)
                  IgnorePointer(
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: color, width: 2.5),
                      ),
                    )
                        .animate()
                        .scaleXY(begin: 0.3, end: 1.5, duration: 500.ms, curve: Curves.easeOut)
                        .fadeOut(delay: 150.ms, duration: 350.ms),
                  ),
                AnimatedSwitcher(
                  duration: Motion.slow,
                  switchInCurve: Curves.elasticOut,
                  transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
                  child: Icon(icon, key: ValueKey(icon), size: 19, color: color),
                ),
              ],
            ),
            const SizedBox(width: 4),
            AnimatedSwitcher(
              duration: Motion.fast,
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(anim),
                  child: child,
                ),
              ),
              child: Text(
                label,
                key: ValueKey(label),
                style: GoogleFonts.poppins(
                  color: color,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// POST IMAGE GRID  (1, 2, or 3 images)
// ─────────────────────────────────────────────
class _PostImageGrid extends StatelessWidget {
  final List<String> images;
  final bool showHeart;
  final Animation<double> heartScale;
  const _PostImageGrid({
    required this.images,
    required this.showHeart,
    required this.heartScale,
  });

  Widget _img(BuildContext context, String url, {double? height, double? width}) {
    // Decode at on-screen size: far less memory and smoother scrolling than
    // decoding a full-resolution photo for a 200px tile.
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 2.0;
    final screenW = MediaQuery.maybeSizeOf(context)?.width ?? 400;
    return CachedNetworkImage(
      imageUrl: url,
      height: height,
      width: width ?? double.infinity,
      fit: BoxFit.cover,
      memCacheWidth: (screenW * dpr).round(),
      fadeInDuration: const Duration(milliseconds: 250),
      fadeOutDuration: Duration.zero,
      // A visible placeholder while loading — without it a slow photo left an
      // empty gap (2-photo posts looked like one photo pushed to the right).
      placeholder: (_, __) => SkeletonBox(height: height ?? 200, radius: 0),
      errorWidget: (_, __, ___) => Container(
        height: height,
        color: Colors.grey[200],
        child: const Icon(Icons.image_not_supported, color: Colors.grey),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget grid;
    Widget tap(int i, Widget child) => GestureDetector(
          onTap: () => PhotoViewer.open(context, images, index: i),
          child: child,
        );
    if (images.length == 1) {
      grid = tap(0, _img(context, images[0], height: 220));
    } else if (images.length == 2) {
      grid = Row(
        children: [
          Expanded(child: tap(0, _img(context, images[0], height: 180))),
          const SizedBox(width: 3),
          Expanded(child: tap(1, _img(context, images[1], height: 180))),
        ],
      );
    } else {
      // 3 images: one large left, two stacked right
      grid = Row(
        children: [
          Expanded(flex: 3, child: tap(0, _img(context, images[0], height: 200))),
          const SizedBox(width: 3),
          Expanded(
            flex: 2,
            child: Column(
              children: [
                tap(1, _img(context, images[1], height: 98.5)),
                const SizedBox(height: 3),
                tap(2, _img(context, images[2], height: 98.5)),
              ],
            ),
          ),
        ],
      );
    }

    return Stack(
      alignment: Alignment.center,
      children: [
        grid,
        if (showHeart)
          ScaleTransition(
            scale: heartScale,
            child: const Icon(
              Icons.favorite_rounded,
              color: Colors.white,
              size: 56,
            ),
          ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// EVENT CAROUSEL  (hero slider with dot indicators)
// ─────────────────────────────────────────────
class _EventCarousel extends StatefulWidget {
  final List<dynamic> events;
  const _EventCarousel({required this.events});

  @override
  State<_EventCarousel> createState() => _EventCarouselState();
}

class _EventCarouselState extends State<_EventCarousel> {
  final PageController _pc = PageController();
  int _current = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 220,
          child: PageView.builder(
            controller: _pc,
            onPageChanged: (i) => setState(() => _current = i),
            itemCount: widget.events.length,
            itemBuilder: (context, i) {
              final e = widget.events[i];
              return GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EventDetailScreen(event: e),
                  ),
                ),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CachedNetworkImage(
                          imageUrl: e['image_url'] ?? '',
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => Container(
                            color: Colors.grey[300],
                            child: const Icon(Icons.image, size: 40),
                          ),
                        ),
                        // Sponsors / bottom bar overlay (optional)
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: Container(
                            color: Colors.white.withOpacity(0.85),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            child: Text(
                              e['title'] ?? '',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        // Dot indicators
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.events.length, (i) {
            final active = i == _current;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: active ? 20 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: active ? AppColors.primary : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// CATEGORIES ROW
// ─────────────────────────────────────────────
class _CategoriesRow extends StatelessWidget {
  final List<Map<String, dynamic>> categories;
  final String selected;
  final ValueChanged<String> onSelect;

  const _CategoriesRow({
    required this.categories,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: categories.map((cat) {
            final isSelected = (cat['key'] ?? cat['label']) == selected;
            return GestureDetector(
              onTap: () => onSelect(cat['key'] ?? cat['label']),
              child: Container(
                margin: const EdgeInsets.only(right: 20),
                child: Column(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primary.withOpacity(0.12)
                            : Colors.grey.shade100,
                        shape: BoxShape.circle,
                        border: isSelected
                            ? Border.all(color: AppColors.primary, width: 2)
                            : null,
                      ),
                      child: Center(
                        child: Text(
                          cat['emoji'],
                          style: const TextStyle(fontSize: 28),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      cat['label'],
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.normal,
                        color: isSelected ? AppColors.primary : Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// EVENT GRID CARD  (2-column grid card)
// ─────────────────────────────────────────────
class _EventGridCard extends StatelessWidget {
  final dynamic event;
  const _EventGridCard({required this.event});

  @override
  Widget build(BuildContext context) {
    DateTime? date;
    String dayStr = '';
    String monthStr = '';
    try {
      date = parseApiDate(event['event_date']);
      dayStr = DateFormat('dd').format(date);
      monthStr = DateFormat('MMM', AppLocalizations.of(context).localeName).format(date);
    } catch (_) {}

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => EventDetailScreen(event: event)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Background image
            CachedNetworkImage(
              imageUrl: event['image_url'] ?? '',
              fit: BoxFit.cover,
              errorWidget: (_, __, ___) => Container(color: Colors.grey[300]),
            ),
            // Dark overlay
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withOpacity(0.7)],
                ),
              ),
            ),
            // Date chip top-left
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.55),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  "$dayStr\n$monthStr",
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            // Title + location bottom
            Positioned(
              bottom: 10,
              left: 10,
              right: 10,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event['title'] ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  if ((event['location'] ?? '').isNotEmpty)
                    Text(
                      event['location'],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        color: AppColors.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// ACTION PILL  (kept for backward compatibility)
// ─────────────────────────────────────────────
class _ActionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ActionPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// TAG CHIP
// ─────────────────────────────────────────────
class _TagChip extends StatelessWidget {
  final String tag;
  const _TagChip({required this.tag});

  static const glyphs = {
    'trending': 'M12 3l1.8 5.2L19 10l-5.2 1.8L12 17l-1.8-5.2L5 10l5.2-1.8z',
    'skill_offer': 'M14.5 4.5a4 4 0 0 0 5 5L11 18a2.1 2.1 0 0 1-3-3z M14.5 4.5l2 2',
    'service': 'M4 8h16v12H4z M9 8V5h6v3 M4 13h16',
    'looking_for': 'M11 4a7 7 0 1 0 0 14 7 7 0 0 0 0-14z M20 20l-4-4',
    'tip': 'M9 18h6 M10 21h4 M12 3a6 6 0 0 0-3.5 10.9V16h7v-2.1A6 6 0 0 0 12 3z',
    'swap': 'M7 7h12l-3-3 M17 17H5l3 3',
  };

  static const colors = {
    'general': Color(0xFFA7B4C6),
    'skill_offer': Color(0xFF8FB1E6),
    'service': Color(0xFF8DC7A0),
    'looking_for': Color(0xFFF2A97C),
    'tip': Color(0xFFEFBE63),
    'swap': Color(0xFFA99BE0),
  };

  String _label(AppLocalizations l10n) => switch (tag) {
        'skill_offer' => l10n.feedsTrendingSkillOffer,
        'service' => l10n.feedsTrendingServices,
        'looking_for' => l10n.feedsTrendingLookingFor,
        'tip' => l10n.feedsTrendingTips,
        'swap' => l10n.feedsTrendingSwap,
        _ => tag,
      };

  @override
  Widget build(BuildContext context) {
    if (tag == 'general' || !glyphs.containsKey(tag)) return const SizedBox.shrink();
    final color = colors[tag] ?? Colors.grey;
    final deep = Color.lerp(color, Colors.black, 0.35)!;
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 3, 9, 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          LineGlyph(glyphs[tag]!, size: 11, color: deep, stroke: 2.2),
          const SizedBox(width: 4),
          Text(
            _label(AppLocalizations.of(context)),
            maxLines: 1,
            style: GoogleFonts.poppins(
              color: deep,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// COMPOSE POST SHEET
// ─────────────────────────────────────────────
class _ComposePostSheet extends StatefulWidget {
  final void Function(Map<String, dynamic> newPost) onPosted;
  const _ComposePostSheet({required this.onPosted});

  @override
  State<_ComposePostSheet> createState() => _ComposePostSheetState();
}

class _ComposePostSheetState extends State<_ComposePostSheet> {
  final _contentController = TextEditingController();
  final _titleController = TextEditingController();
  final _apiService = ApiService();
  String _selectedTag = 'general';
  bool _isPosting = false;
  String? _errorMessage;
  final List<XFile> _pickedImages = [];
  final ImagePicker _picker = ImagePicker();

  List<(String, String, Color)> get _tags {
    final l = AppLocalizations.of(context);
    return [
      ('general', '✦ ${l.hcTagGeneral}', const Color(0xFF9E9E9E)),
      ('skill_offer', '🔧 ${l.feedsTrendingSkillOffer}', const Color(0xFF3B82F6)),
      ('service', '💼 ${l.feedsTrendingServices}', const Color(0xFF22C55E)),
      ('looking_for', '🔍 ${l.feedsTrendingLookingFor}', const Color(0xFFF97316)),
      ('tip', '💡 ${l.feedsTrendingTips}', const Color(0xFFA855F7)),
      ('swap', l.hcSwap, AppColors.primary),
    ];
  }

  Future<void> _pickImages() async {
    final remaining = 3 - _pickedImages.length;
    if (remaining <= 0) return;
    final picked = await _picker.pickMultiImage(maxWidth: 1280, imageQuality: 80);
    if (!mounted) return;
    setState(() {
      final toAdd = picked.take(remaining).toList();
      _pickedImages.addAll(toAdd);
    });
  }

  Future<void> _submit() async {
    final content = _contentController.text.trim();
    if (content.isEmpty) return;
    setState(() {
      _isPosting = true;
      _errorMessage = null;
    });
    try {
      // Upload all photos at the same time (was one after another).
      final List<String> uploadedUrls = await Future.wait(
        _pickedImages.map((x) => _apiService.uploadPostImage(File(x.path))),
      );

      final newPost = await _apiService.createPost(
        content: content,
        title: _titleController.text.trim(),
        imageUrls: uploadedUrls,
        tag: _selectedTag,
      );
      if (mounted) {
        widget.onPosted(newPost);
        Navigator.pop(context);
      }
    } catch (e) {
      debugPrint('[ComposePost] ERROR: $e');
      if (mounted) {
        setState(() {
          _isPosting = false;
          _errorMessage = appErrorMessage(context, e);
        });
      }
    }
  }

  @override
  void dispose() {
    _contentController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          // Error banner
          if (_errorMessage != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEBEB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: GoogleFonts.poppins(
                        color: Colors.red.shade700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => setState(() => _errorMessage = null),
                    child: const Icon(Icons.close, color: Colors.red, size: 16),
                  ),
                ],
              ),
            ),
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Top row: title + post button
          Row(
            children: [
              Expanded(
                child: Text(
                  AppLocalizations.of(context).feedsCreatePost,
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: _isPosting ? null : _submit,
                style: chunky(ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                  elevation: 0,
                )),
                child: _isPosting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        AppLocalizations.of(context).feedsPost,
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Title field
          TextField(
            controller: _titleController,
            style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
            decoration: InputDecoration(
              hintText: AppLocalizations.of(context).feedsAddTitleOptional,
              hintStyle: GoogleFonts.poppins(
                color: Colors.grey[350],
                fontSize: 15,
              ),
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
            ),
          ),
          const SizedBox(height: 6),

          // Content field
          TextField(
            controller: _contentController,
            maxLines: 4,
            minLines: 2,
            autofocus: true,
            style: GoogleFonts.poppins(fontSize: 14, color: Colors.black87),
            decoration: InputDecoration(
              hintText: AppLocalizations.of(context).feedsWhatsOnYourMind,
              hintStyle: GoogleFonts.poppins(
                color: Colors.grey[400],
                fontSize: 14,
              ),
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
            ),
          ),

          // Image previews
          if (_pickedImages.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 86,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _pickedImages.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) => Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.file(
                        File(_pickedImages[i].path),
                        width: 86,
                        height: 86,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: GestureDetector(
                        onTap: () => setState(() => _pickedImages.removeAt(i)),
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close,
                            color: Colors.white,
                            size: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 12),
          Container(height: 1, color: const Color(0xFFF0F0F5)),
          const SizedBox(height: 12),

          // Bottom toolbar: image picker + tag label
          Row(
            children: [
              // Image picker button
              GestureDetector(
                onTap: _pickedImages.length < 3 ? _pickImages : null,
                child: Row(
                  children: [
                    Icon(
                      Icons.photo_library_rounded,
                      color: _pickedImages.length < 3
                          ? const Color(0xFF22C55E)
                          : Colors.grey[300],
                      size: 22,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _pickedImages.isEmpty
                          ? 'Add Photos'
                          : '${_pickedImages.length}/3',
                      style: GoogleFonts.poppins(
                        color: _pickedImages.length < 3
                            ? const Color(0xFF22C55E)
                            : Colors.grey[400],
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              // Tag label
              Text(
                AppLocalizations.of(context).txTag,
                style: GoogleFonts.poppins(
                  color: Colors.grey[400],
                  fontSize: 12,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Tag chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _tags.map((t) {
              final (value, label, color) = t;
              final selected = _selectedTag == value;
              return GestureDetector(
                onTap: () => setState(() => _selectedTag = value),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? color.withOpacity(0.12)
                        : const Color(0xFFF0F0F5),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: selected ? color : Colors.transparent,
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    label,
                    style: GoogleFonts.poppins(
                      color: selected ? color : Colors.grey[500],
                      fontSize: 12.5,
                      fontWeight: selected
                          ? FontWeight.w700
                          : FontWeight.normal,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

/// Loading placeholder shaped like feed posts (avatar, lines, photo).
class _FeedSkeleton extends StatelessWidget {
  const _FeedSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      children: [
        for (var i = 0; i < 3; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: const [
                SkeletonBox(width: 40, height: 40, radius: 20),
                SizedBox(width: 10),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SkeletonBox(width: 120, height: 12),
                  SizedBox(height: 6),
                  SkeletonBox(width: 70, height: 10),
                ]),
              ]),
              const SizedBox(height: 14),
              const SkeletonBox(height: 12),
              const SizedBox(height: 6),
              const SkeletonBox(width: 200, height: 12),
              if (i != 1) ...[
                const SizedBox(height: 12),
                const SkeletonBox(height: 170, radius: 14),
              ],
            ]),
          ),
      ],
    );
  }
}
