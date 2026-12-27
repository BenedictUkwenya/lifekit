import 'package:flutter/material.dart';
import 'package:lifekit_frontend/core/widgets/chunky.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/widgets/app_toast.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import 'event_booking_screen.dart';
import '../../../core/utils/store_rules.dart';
import 'package:flutter/services.dart';
import '../../../core/utils/error_handler.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/services/app_cache.dart';
import '../../../core/utils/dates.dart';

class EventDetailScreen extends StatefulWidget {
  final dynamic event;
  const EventDetailScreen({super.key, required this.event});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  final ApiService _apiService = ApiService();
  bool _isExpanded = false;
  bool _isBuying = false;
  bool _isLiked = false;
  int _likeCount = 0;
  bool _isLoadingSocial = true;

  final TextEditingController _commentController = TextEditingController();
  bool _isPostingComment = false;
  List<dynamic> _comments = [];

  String get _formattedDate {
    try {
      final dt = parseApiDate(widget.event['event_date']);
      return DateFormat('d MMM yyyy', AppLocalizations.of(context).localeName).format(dt);
    } catch (_) {
      return widget.event['event_date'] ?? '';
    }
  }

  String get _formattedTime {
    final raw = widget.event['event_time'];
    if (raw == null) return '';
    try {
      // raw could be "21:30:00" → "21:30"
      final parts = raw.split(':');
      final h = int.parse(parts[0]);
      final m = int.parse(parts[1]);
      final dt = DateTime(0, 0, 0, h, m);
      return DateFormat('HH:mm').format(dt);
    } catch (_) {
      return raw;
    }
  }

  @override
  void initState() {
    super.initState();
    _loadEventSocial();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadEventSocial() async {
    final eventId = widget.event['id']?.toString();
    if (eventId == null) {
      setState(() => _isLoadingSocial = false);
      return;
    }
    // Show what we had last time straight away, then refresh.
    final cacheKey = 'event_social_$eventId';
    final cached = AppCache.instance.get<Map<String, dynamic>>(cacheKey);
    if (cached != null) {
      setState(() {
        _isLiked = cached['is_liked_by_me'] ?? false;
        _likeCount = cached['likes_count'] ?? 0;
        _comments = List<dynamic>.from(cached['comments'] ?? const []);
        _isLoadingSocial = false;
      });
    }
    try {
      // One request: the server now returns the comments with the meta.
      // (Older servers don't, so fetch them in parallel as a fallback.)
      final metaFuture = _apiService.getEventMeta(eventId);
      final meta = await metaFuture;
      final comments = meta['comments'] is List
          ? meta['comments'] as List
          : await _apiService.getEventComments(eventId);
      if (!mounted) return;
      AppCache.instance.set(cacheKey, {
        'is_liked_by_me': meta['is_liked_by_me'] ?? false,
        'likes_count': meta['likes_count'] ?? 0,
        'comments': comments,
      }, ttl: AppCache.ttlLong);
      setState(() {
        _isLiked = meta['is_liked_by_me'] ?? false;
        _likeCount = meta['likes_count'] ?? 0;
        _comments = comments;
        _isLoadingSocial = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoadingSocial = false);
    }
  }

  Future<void> _launchMap() async {
    final location = Uri.encodeComponent(
      widget.event['location'] ?? widget.event['venue'] ?? '',
    );
    final url = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$location',
    );
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  /// Outside ticket seller set by an admin (tkt.ge etc.).
  String get _ticketUrl => '${widget.event['ticket_url'] ?? ''}'.trim();

  Future<void> _openTickets() async {
    HapticFeedback.selectionClick();
    final uri = Uri.tryParse(_ticketUrl);
    if (uri == null || !(uri.scheme == 'https' || uri.scheme == 'http')) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _handleBuyTicket() async {
    // Checkout screen handles quantity, the service fee, wallet payment and
    // the receipt (the old inline purchase hit a non-existent endpoint).
    setState(() => _isBuying = true);
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => EventBookingScreen(event: widget.event)),
    );
    if (mounted) setState(() => _isBuying = false);
  }

  void _handleToggleLike() {
    final eventId = widget.event['id']?.toString();
    if (eventId == null) return;
    setState(() {
      _isLiked = !_isLiked;
      _likeCount += _isLiked ? 1 : -1;
      if (_likeCount < 0) _likeCount = 0;
    });
    _apiService.toggleEventLike(eventId);
  }

  Future<void> _postComment() async {
    final text = _commentController.text.trim();
    final eventId = widget.event['id']?.toString();
    if (text.isEmpty || eventId == null) return;

    // Show it at once (faded while sending); undo if the server refuses.
    HapticFeedback.lightImpact();
    final tmp = {
      'id': 'tmp_${DateTime.now().microsecondsSinceEpoch}',
      'content': text,
      'profiles': {'full_name': AppLocalizations.of(context).commentsYou},
      '_pending': true,
    };
    setState(() {
      _isPostingComment = true;
      _comments = [..._comments, tmp];
      _commentController.clear();
    });
    try {
      await _apiService.postEventComment(eventId, text);
      AppCache.instance.invalidate('event_social_$eventId');
      final comments = await _apiService.getEventComments(eventId);
      if (mounted) setState(() => _comments = comments);
    } catch (e) {
      if (mounted) {
        setState(() {
          _comments = _comments.where((c) => c['id'] != tmp['id']).toList();
          if (_commentController.text.isEmpty) _commentController.text = text;
        });
        AppToast.error(context, appErrorMessage(context, e));
      }
    } finally {
      if (mounted) setState(() => _isPostingComment = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;
    final title = event['title'] ?? '';
    final subtitle = event['description'] ?? '';
    final imageUrl = event['image_url'] ?? '';
    final location = event['location'] ?? event['venue'] ?? 'TBA';
    final address = event['address'] ?? '';
    final price = event['price'] ?? 0;
    final description = event['description'] ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F7),
      body: Stack(
        children: [
          // ── Scrollable content ──────────────────
          CustomScrollView(
            slivers: [
              // Back + Heart top row
              SliverToBoxAdapter(
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.chevron_left,
                              color: Colors.black,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: _handleToggleLike,
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              _isLiked ? Icons.favorite : Icons.favorite_border,
                              color: _isLiked ? Colors.red : Colors.red,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Hero image
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: CachedNetworkImage(
                      imageUrl: imageUrl,
                      height: 220,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Container(
                        height: 220,
                        color: Colors.grey[300],
                        child: const Icon(
                          Icons.image,
                          size: 60,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 20)),

              // Title + subtitle
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.poppins(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 16)),

              // Date + Time cards (side by side)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: _InfoCard(
                          icon: Icons.calendar_today_outlined,
                          label: AppLocalizations.of(context).hcEventDate,
                          value: _formattedDate,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _InfoCard(
                          icon: Icons.access_time_outlined,
                          label: AppLocalizations.of(context).hcEventTime,
                          value: _formattedTime.isEmpty
                              ? 'TBA'
                              : _formattedTime,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 12)),

              // Location card
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.location_on_outlined,
                            size: 18,
                            color: Colors.black54,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                location,
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              if (address.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  address,
                                  style: GoogleFonts.poppins(
                                    color: Colors.grey[500],
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              GestureDetector(
                                onTap: _launchMap,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: Colors.grey.shade300,
                                    ),
                                  ),
                                  child: Text(
                                    AppLocalizations.of(context).txViewOnMap,
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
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

              const SliverToBoxAdapter(child: SizedBox(height: 20)),

              // About This Event
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppLocalizations.of(context).txAboutThisEvent,
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      AnimatedCrossFade(
                        firstChild: Text(
                          description,
                          maxLines: 5,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: Colors.grey[700],
                            height: 1.6,
                          ),
                        ),
                        secondChild: Text(
                          description,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: Colors.grey[700],
                            height: 1.6,
                          ),
                        ),
                        crossFadeState: _isExpanded
                            ? CrossFadeState.showSecond
                            : CrossFadeState.showFirst,
                        duration: const Duration(milliseconds: 200),
                      ),
                      if (description.length > 200)
                        GestureDetector(
                          onTap: () =>
                              setState(() => _isExpanded = !_isExpanded),
                          child: Text(
                            _isExpanded ? AppLocalizations.of(context).sdShowLess : AppLocalizations.of(context).sdReadMore,
                            style: GoogleFonts.poppins(
                              color: AppColors.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      const SizedBox(height: 20),

                      // ── Social row (likes + comments) ───────────────
                      Row(
                        children: [
                          GestureDetector(
                            onTap: _handleToggleLike,
                            child: Row(
                              children: [
                                Icon(
                                  _isLiked
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  color:
                                      _isLiked ? Colors.red : Colors.grey[600],
                                  size: 20,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '$_likeCount',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    color: Colors.grey[800],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 20),
                          Icon(
                            Icons.chat_bubble_outline,
                            size: 20,
                            color: Colors.grey[600],
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${_comments.length}',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: Colors.grey[800],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // ── Discussion / Comments section ──────────────
                      Text(
                        AppLocalizations.of(context).txDiscussion,
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_isLoadingSocial)
                        Column(children: [
                          for (var i = 0; i < 2; i++)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                SkeletonBox(width: 32, height: 32, radius: 16),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    SkeletonBox(width: 100, height: 11),
                                    SizedBox(height: 6),
                                    SkeletonBox(height: 11),
                                  ]),
                                ),
                              ]),
                            ),
                        ])
                      else if (_comments.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            AppLocalizations.of(context).txNoQuestionsYetBeTheFirst,
                            style: GoogleFonts.poppins(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),
                        )
                      else
                        Column(
                          children: _comments
                              .map(
                                (c) => Opacity(
                                  opacity: c['_pending'] == true ? 0.55 : 1,
                                  child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      CircleAvatar(
                                        radius: 16,
                                        backgroundColor: Colors.grey[200],
                                        backgroundImage: c['profiles']
                                                    ?['profile_picture_url'] !=
                                                null
                                            ? CachedNetworkImageProvider(
                                                c['profiles']
                                                    ['profile_picture_url'],
                                              )
                                            : null,
                                        child: c['profiles']
                                                    ?['profile_picture_url'] ==
                                                null
                                            ? const Icon(
                                                Icons.person,
                                                size: 16,
                                                color: Colors.grey,
                                              )
                                            : null,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              c['profiles']?['full_name'] ??
                                                  'User',
                                              style: GoogleFonts.poppins(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 13,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              c['content'] ?? '',
                                              style: GoogleFonts.poppins(
                                                fontSize: 13,
                                                color: Colors.black87,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                ),
                              )
                              .toList(),
                        ),
                    ],
                  ),
                ),
              ),

              // Bottom padding for sticky button + comment field
              const SliverToBoxAdapter(child: SizedBox(height: 140)),
            ],
          ),

          // ── Sticky bottom bar: price + Buy + comment input ─────────
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Comment input row
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F5F5),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: TextField(
                            controller: _commentController,
                            decoration: InputDecoration(
                              hintText: AppLocalizations.of(context).hcAskEvent,
                              hintStyle: GoogleFonts.poppins(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding:
                                  const EdgeInsets.symmetric(vertical: 10),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: _isPostingComment ? null : _postComment,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: _isPostingComment
                              ? const Padding(
                                  padding: EdgeInsets.all(10),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.send_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            AppLocalizations.of(context).txStartingFrom,
                            style: GoogleFonts.poppins(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            (num.tryParse('$price') ?? 0) > 0
                                ? "$price ₾"
                                : AppLocalizations.of(context).eventFree,
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.bold,
                              fontSize: 22,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      // Tickets aren't sold in the app while LifeKit doesn't
                      // take payments; people pay at the event.
                      if (!StoreRules.inAppPayments && _ticketUrl.isNotEmpty)
                        SizedBox(
                          height: 48,
                          child: ElevatedButton.icon(
                            onPressed: _openTickets,
                            icon: const Icon(Icons.open_in_new_rounded, color: Colors.white, size: 18),
                            label: Text(
                              AppLocalizations.of(context).eventGetTickets,
                              style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                            style: chunky(ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                              padding: const EdgeInsets.symmetric(horizontal: 24),
                            )),
                          ),
                        )
                      else if (!StoreRules.inAppPayments)
                        Flexible(
                          child: Text(
                            (num.tryParse('$price') ?? 0) > 0
                                ? AppLocalizations.of(context).eventPayAtEvent
                                : AppLocalizations.of(context).eventFreeEntry,
                            textAlign: TextAlign.end,
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        )
                      else
                      SizedBox(
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: _isBuying ? null : _handleBuyTicket,
                          icon: _isBuying
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.confirmation_num_outlined,
                                  color: Colors.white,
                                ),
                          label: Text(
                            _isBuying ? AppLocalizations.of(context).eventProcessing : AppLocalizations.of(context).eventBuyTicket,
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: chunky(ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                            padding:
                                const EdgeInsets.symmetric(horizontal: 24),
                          )),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// INFO CARD (date / time)
// ─────────────────────────────────────────────
class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: Colors.black54),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: Colors.grey[500],
                  ),
                ),
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
