import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/app_cache.dart';
import '../../../core/utils/category_icons.dart';
import '../../../core/utils/share_profile.dart';
import '../../../core/widgets/app_lottie.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/listing_card.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/nationality.dart';
import '../../../core/widgets/service_cover.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../l10n/app_localizations.dart';
import '../../services/widgets/swap_wants.dart';

/// A provider's public page: who they are, every listing they offer and
/// every review clients left them.
class ProviderProfileScreen extends StatefulWidget {
  final String providerId;
  final String providerName;
  final String? providerPic;

  const ProviderProfileScreen({
    super.key,
    required this.providerId,
    required this.providerName,
    this.providerPic,
  });

  @override
  State<ProviderProfileScreen> createState() => _ProviderProfileScreenState();
}

class _ProviderProfileScreenState extends State<ProviderProfileScreen> {
  static const Color _bg = Color(0xFFF7F5F6);
  static const Color _gold = Color(0xFFE8A020);

  final ApiService _api = ApiService();
  final ScrollController _scroll = ScrollController();

  bool _loading = true;
  bool _collapsed = false;
  int _tab = 0; // 0 services, 1 reviews
  String? _catFilter; // services: category name
  int? _starFilter; // reviews: 1..5

  Map<String, dynamic>? _profile;
  List<Map> _services = [];
  List<Map> _reviews = [];
  Map<int, int> _breakdown = {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
  double? _avg;
  List<String> _wants = [];
  int? _swaps;
  bool? _fav; // null: unknown, signed out, or your own profile (heart hidden)
  bool _favBusy = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final c = _scroll.hasClients && _scroll.offset > 220;
      if (c != _collapsed) setState(() => _collapsed = c);
    });
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<T?> _safe<T>(Future<T> f) async {
    try {
      return await f;
    } catch (_) {
      return null;
    }
  }

  Future<void> _load() async {
    final res = await Future.wait<dynamic>([
      _safe(_api.getProviderServices(widget.providerId)),
      _safe(_api.getProviderReviews(widget.providerId)),
    ]);
    _safe(_api.getSwapWantsOf(widget.providerId)).then((w) {
      if (mounted && w != null) {
        setState(() => _wants = w.map((e) => '${(e as Map)['label']}').toList());
      }
    });
    _safe(_api.getSwapsCompleted(widget.providerId)).then((n) {
      if (mounted && n != null) setState(() => _swaps = n);
    });
    _loadFavourite();

    final sData = res[0] as Map<String, dynamic>?;
    var rData = res[1] as Map<String, dynamic>?;
    final services = ((sData?['services'] as List?) ?? const []).whereType<Map>().toList();

    // Older backend without /reviews/provider: gather each listing's reviews.
    if (rData == null && services.isNotEmpty) {
      final per = await Future.wait(services.map((s) => _safe(_api.getReviews('${s['id']}'))));
      final all = <Map>[];
      for (var i = 0; i < services.length; i++) {
        for (final r in ((per[i]?['reviews'] as List?) ?? const []).whereType<Map>()) {
          all.add({...r, 'services': {'id': services[i]['id'], 'title': services[i]['title']}});
        }
      }
      all.sort((a, b) => '${b['created_at']}'.compareTo('${a['created_at']}'));
      rData = {'reviews': all};
    }
    if (!mounted) return;

    final reviews = ((rData?['reviews'] as List?) ?? const []).whereType<Map>().toList();
    final breakdown = {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
    var sum = 0.0;
    for (final r in reviews) {
      final v = (r['rating'] as num?)?.round() ?? 0;
      if (breakdown.containsKey(v)) breakdown[v] = breakdown[v]! + 1;
      sum += (r['rating'] as num?)?.toDouble() ?? 0;
    }

    setState(() {
      _services = services;
      _profile = sData?['provider_profile'] is Map
          ? Map<String, dynamic>.from(sData!['provider_profile'])
          : null;
      _reviews = reviews;
      _breakdown = breakdown;
      // The rating is the average of real reviews; with none it is "New".
      _avg = reviews.isEmpty ? null : sum / reviews.length;
      _loading = false;
    });
  }

  Future<void> _loadFavourite() async {
    final me = await _safe(_api.getCurrentUserId());
    if (me == null || me == widget.providerId) return;
    final favs = await _safe(_api.getFavouriteProviders());
    if (!mounted || favs == null) return;
    setState(() => _fav = favs.any((f) => f['provider_id'] == widget.providerId));
  }

  Future<void> _toggleFavourite() async {
    final l10n = AppLocalizations.of(context);
    final was = _fav;
    if (was == null || _favBusy) return;
    HapticFeedback.lightImpact();
    setState(() { _fav = !was; _favBusy = true; });
    try {
      await _api.setFavouriteProvider(widget.providerId, !was);
      if (mounted) AppToast.success(context, was ? l10n.favRemoved : l10n.favAdded);
    } catch (_) {
      if (!mounted) return;
      setState(() => _fav = was);
      AppToast.error(context, l10n.favError);
    } finally {
      if (mounted) setState(() => _favBusy = false);
    }
  }

  String get _name => '${_profile?['full_name'] ?? widget.providerName}';
  String get _first => _name.trim().split(' ').first;
  String? get _pic {
    final p = '${_profile?['profile_picture_url'] ?? widget.providerPic ?? ''}';
    return p.startsWith('http') ? p : null;
  }

  String _fmt(String pattern, DateTime d) {
    try {
      return DateFormat(pattern, AppLocalizations.of(context).localeName).format(d);
    } catch (_) {
      return DateFormat(pattern).format(d);
    }
  }

  DateTime? get _since {
    final d = DateTime.tryParse('${_profile?['created_at'] ?? ''}');
    if (d != null) return d;
    final dates = _services
        .map((s) => DateTime.tryParse('${s['created_at'] ?? ''}'))
        .whereType<DateTime>()
        .toList()
      ..sort();
    return dates.isEmpty ? null : dates.first;
  }

  List<String> get _categories {
    final out = <String>[];
    for (final s in _services) {
      final c = ServiceCover.categoryOf(s);
      if (c != null && c != s['title'] && !out.contains(c)) out.add(c);
    }
    return out;
  }

  // ── Build ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: _bg,
      body: _loading
          ? _skeleton()
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () {
                AppCache.instance.clear();
                return _load();
              },
              child: CustomScrollView(
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                slivers: [
                  _appBar(l10n),
                  SliverToBoxAdapter(child: _header(l10n)),
                  SliverPersistentHeader(pinned: true, delegate: _TabsHeader(child: _tabs(l10n))),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                    sliver: SliverToBoxAdapter(
                      child: AnimatedSwitcher(
                        duration: Motion.medium,
                        switchInCurve: Motion.curve,
                        transitionBuilder: (c, a) => FadeTransition(
                          opacity: a,
                          child: SlideTransition(
                            position: Tween(begin: const Offset(0, 0.03), end: Offset.zero).animate(a),
                            child: c,
                          ),
                        ),
                        child: _tab == 0
                            ? KeyedSubtree(key: const ValueKey('s'), child: _servicesTab(l10n))
                            : KeyedSubtree(key: const ValueKey('r'), child: _reviewsTab(l10n)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _circleBtn(IconData icon, VoidCallback onTap, {String? tooltip}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Tooltip(
          message: tooltip ?? '',
          child: Pressable(
            onTap: onTap,
            child: AnimatedContainer(
              duration: Motion.medium,
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _collapsed ? const Color(0xFFF2F0F1) : Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 19, color: _collapsed ? AppColors.textDark : Colors.white),
            ),
          ),
        ),
      );

  Widget _appBar(AppLocalizations l10n) => SliverAppBar(
        pinned: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: _collapsed ? Colors.white : AppColors.primary,
        surfaceTintColor: Colors.white,
        automaticallyImplyLeading: false,
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: _circleBtn(Icons.arrow_back_ios_new_rounded, () => Navigator.maybePop(context),
              tooltip: MaterialLocalizations.of(context).backButtonTooltip),
        ),
        title: AnimatedOpacity(
          opacity: _collapsed ? 1 : 0,
          duration: Motion.fast,
          child: Text(_name,
              style: GoogleFonts.poppins(
                  fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textDark)),
        ),
        actions: [
          if (_fav != null)
            _circleBtn(_fav! ? Icons.favorite_rounded : Icons.favorite_border_rounded, _toggleFavourite,
                tooltip: _fav! ? l10n.favRemove : l10n.favAdd),
          _circleBtn(Icons.ios_share_rounded, () => shareProviderProfile(context, _name),
              tooltip: l10n.ppShare),
          const SizedBox(width: 8),
        ],
      );

  Widget _header(AppLocalizations l10n) {
    final bio = '${_profile?['bio'] ?? ''}'.trim();
    final since = _since;
    return Stack(children: [
      // Brand band that the white card overlaps.
      Container(
        height: 120,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.primary, AppColors.primaryBright],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 40, 20, 8),
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(children: [
            Transform.translate(
              offset: const Offset(0, -36),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.25),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: CircleAvatar(
                  radius: 44,
                  backgroundColor: const Color(0xFFF3E7EA),
                  backgroundImage: _pic != null ? CachedNetworkImageProvider(_pic!) : null,
                  child: _pic == null
                      ? Text(_name.isEmpty ? '?' : _name[0].toUpperCase(),
                          style: GoogleFonts.poppins(
                              fontSize: 30, fontWeight: FontWeight.w800, color: AppColors.primary))
                      : null,
                ),
              ).popIn(),
            ),
            Transform.translate(
              offset: const Offset(0, -24),
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Flexible(
                    child: Text(_name,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(fontSize: 21, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 6),
                  NationalityFlag(_profile?['nationality'] as String?, size: 20),
                ]),
                if (since != null)
                  Text(l10n.sdMemberSince(_fmt('MMMM yyyy', since)),
                      style: GoogleFonts.poppins(fontSize: 12.5, color: Colors.grey[600])),
                if (bio.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(bio,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(fontSize: 13.5, height: 1.5, color: Colors.grey[800])),
                ],
                const SizedBox(height: 16),
                _stats(l10n),
                const SizedBox(height: 12),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.verified_user_outlined, size: 15, color: AppColors.primary.withValues(alpha: 0.8)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(l10n.ppInAppSupport,
                        style: GoogleFonts.poppins(fontSize: 11.5, height: 1.45, color: Colors.grey[600])),
                  ),
                ]),
                if (_wants.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7E6),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _gold.withValues(alpha: 0.3)),
                    ),
                    child: Column(children: [
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Icon(Icons.swap_horiz_rounded, size: 17, color: _gold),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(l10n.swapLookingFor(_first),
                              style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w700)),
                        ),
                      ]),
                      const SizedBox(height: 8),
                      SwapWantsChips(wants: _wants),
                    ]),
                  ).fadeSlideIn(index: 2),
                ],
              ]),
            ),
          ]),
        ),
      ).fadeSlideIn(),
    ]);
  }

  Widget _stats(AppLocalizations l10n) {
    final items = <(String, String, IconData, Color)>[
      (_avg == null ? l10n.sdNew : _avg!.toStringAsFixed(1), l10n.sdStatRating, Icons.star_rounded, Colors.amber),
      ('${_reviews.length}', l10n.ppStatReviews, Icons.chat_bubble_rounded, const Color(0xFF8B5CF6)),
      ('${_services.length}', l10n.sdStatServices, Icons.grid_view_rounded, AppColors.primary),
      ('${_swaps ?? 0}', l10n.sdStatSwaps, Icons.swap_horiz_rounded, _gold),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(color: _bg, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        for (var k = 0; k < items.length; k++) ...[
          if (k > 0) Container(width: 1, height: 30, color: Colors.grey[300]),
          Expanded(
            child: Column(children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(items[k].$3, size: 15, color: items[k].$4),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(items[k].$1,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(fontSize: 15.5, fontWeight: FontWeight.w800)),
                ),
              ]),
              Text(items[k].$2,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey[600])),
            ]).animate(delay: Duration(milliseconds: 80 * k + 150)).fadeIn().slideY(begin: 0.3, end: 0),
          ),
        ],
      ]),
    );
  }

  Widget _tabs(AppLocalizations l10n) {
    final labels = [
      '${l10n.sdStatServices} · ${_services.length}',
      '${l10n.providerTabReviews} · ${_reviews.length}',
    ];
    return Container(
      color: _bg,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Container(
        height: 46,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFECE8EA),
          borderRadius: BorderRadius.circular(16),
        ),
        child: LayoutBuilder(builder: (context, c) {
          final w = c.maxWidth / 2;
          return Stack(children: [
            AnimatedPositioned(
              duration: Motion.medium,
              curve: Curves.easeOutBack,
              left: _tab * w,
              top: 0,
              bottom: 0,
              width: w,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 8),
                  ],
                ),
              ),
            ),
            Row(children: [
              for (var k = 0; k < 2; k++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      if (_tab == k) return;
                      HapticFeedback.selectionClick();
                      setState(() => _tab = k);
                    },
                    child: Center(
                      child: AnimatedDefaultTextStyle(
                        duration: Motion.fast,
                        style: GoogleFonts.poppins(
                          fontSize: 13.5,
                          fontWeight: _tab == k ? FontWeight.w700 : FontWeight.w500,
                          color: _tab == k ? AppColors.primary : Colors.grey[600],
                        ),
                        child: Text(labels[k]),
                      ),
                    ),
                  ),
                ),
            ]),
          ]);
        }),
      ),
    );
  }

  // ── Services ────────────────────────────────────────────────────────────

  Widget _chip(String label, bool on, VoidCallback onTap, {Widget? lead}) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Pressable(
          onTap: onTap,
          child: AnimatedContainer(
            duration: Motion.fast,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: on ? AppColors.primary : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: on ? AppColors.primary : Colors.grey.shade300),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (lead != null) ...[lead, const SizedBox(width: 5)],
              Text(label,
                  style: GoogleFonts.poppins(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: on ? Colors.white : AppColors.textDark,
                  )),
            ]),
          ),
        ),
      );

  Widget _servicesTab(AppLocalizations l10n) {
    if (_services.isEmpty) {
      return _empty(AppAnim.emptyBox, l10n.txNoServicesYet, l10n.ppNoServicesBody(_first));
    }
    final cats = _categories;
    final list = _catFilter == null
        ? _services
        : _services.where((s) => ServiceCover.categoryOf(s) == _catFilter).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (cats.length > 1) ...[
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(children: [
            _chip(l10n.ppAll, _catFilter == null, () => setState(() => _catFilter = null)),
            for (final c in cats)
              _chip(c, _catFilter == c, () => setState(() => _catFilter = c),
                  lead: CategoryIcons.glyph(c,
                      size: 15, color: _catFilter == c ? Colors.white : CategoryIcons.tint(c))),
          ]),
        ),
        const SizedBox(height: 14),
      ],
      LayoutBuilder(builder: (context, c) {
        final w = (c.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 14,
          children: [
            for (var k = 0; k < list.length; k++)
              ListingCard(
                key: ValueKey('${list[k]['id']}'),
                service: list[k],
                width: w,
                imageHeight: 118,
                showProvider: false,
                heroPrefix: 'pp',
              ).cascadeIn(k),
          ],
        );
      }),
    ]);
  }

  // ── Reviews ─────────────────────────────────────────────────────────────

  Widget _reviewsTab(AppLocalizations l10n) {
    if (_reviews.isEmpty) {
      return _empty(AppAnim.stars, l10n.ppNoReviewsTitle, l10n.ppNoReviewsBody(_first));
    }
    final total = _reviews.length;
    final list = _starFilter == null
        ? _reviews
        : _reviews.where((r) => (r['rating'] as num?)?.round() == _starFilter).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.045), blurRadius: 16, offset: const Offset(0, 6)),
          ],
        ),
        child: Row(children: [
          Column(children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: _avg ?? 0),
              duration: const Duration(milliseconds: 900),
              curve: Motion.curve,
              builder: (_, v, _) => Text(v.toStringAsFixed(1),
                  style: GoogleFonts.poppins(fontSize: 40, fontWeight: FontWeight.w800, height: 1.1)),
            ),
            StarRow(_avg ?? 0, size: 15),
            const SizedBox(height: 4),
            Text(l10n.providerReviewsCount(total),
                style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.grey[600])),
          ]),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              children: [5, 4, 3, 2, 1].map((star) {
                final share = (_breakdown[star] ?? 0) / total;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2.5),
                  child: Row(children: [
                    SizedBox(
                      width: 12,
                      child: Text('$star', style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey[700])),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: share),
                          duration: Duration(milliseconds: 700 + 80 * (5 - star)),
                          curve: Motion.curve,
                          builder: (_, v, _) => LinearProgressIndicator(
                            value: v,
                            minHeight: 7,
                            backgroundColor: const Color(0xFFEFEFF2),
                            valueColor: const AlwaysStoppedAnimation(Colors.amber),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 26,
                      child: Text('${_breakdown[star] ?? 0}',
                          textAlign: TextAlign.right,
                          style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey[600])),
                    ),
                  ]),
                );
              }).toList(),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 14),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: Row(children: [
          _chip(l10n.ppAll, _starFilter == null, () => setState(() => _starFilter = null)),
          for (final s in [5, 4, 3, 2, 1])
            if ((_breakdown[s] ?? 0) > 0)
              _chip('$s', _starFilter == s, () => setState(() => _starFilter = s),
                  lead: Icon(Icons.star_rounded,
                      size: 15, color: _starFilter == s ? Colors.white : Colors.amber)),
        ]),
      ),
      const SizedBox(height: 12),
      for (var k = 0; k < list.length; k++)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _reviewCard(l10n, list[k]).cascadeIn(k),
        ),
    ]);
  }

  Widget _reviewCard(AppLocalizations l10n, Map r) {
    final user = r['profiles'] is Map ? r['profiles'] as Map : const {};
    final pic = '${user['profile_picture_url'] ?? ''}';
    final name = '${user['full_name'] ?? l10n.providerUserFallback}';
    final date = DateTime.tryParse('${r['created_at'] ?? ''}');
    final comment = '${r['comment'] ?? ''}'.trim();
    final svc = r['services'] is Map ? r['services'] as Map : null;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 14, offset: const Offset(0, 6)),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: const Color(0xFFF3E7EA),
            backgroundImage: pic.startsWith('http') ? CachedNetworkImageProvider(pic) : null,
            child: pic.startsWith('http')
                ? null
                : Text(name.isEmpty ? '?' : name[0].toUpperCase(),
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.primary)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                  child: Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w700)),
                ),
                if (r['verified'] == true || r['booking_id'] != null) ...[
                  const SizedBox(width: 4),
                  Tooltip(
                    message: l10n.providerVerifiedService,
                    child: const Icon(Icons.verified_rounded, size: 14, color: AppColors.primary),
                  ),
                ],
              ]),
              Row(children: [
                StarRow(((r['rating'] as num?) ?? 0).toDouble(), size: 13),
                if (date != null) ...[
                  const SizedBox(width: 6),
                  Text(_fmt('d MMM yyyy', date),
                      style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey[500])),
                ],
              ]),
            ]),
          ),
        ]),
        if (comment.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(comment, style: GoogleFonts.poppins(fontSize: 13.5, height: 1.5, color: Colors.grey[800])),
        ],
        if (svc != null && '${svc['title'] ?? ''}'.isNotEmpty) ...[
          const SizedBox(height: 10),
          Pressable(
            onTap: () {
              final s = _services.firstWhere((x) => '${x['id']}' == '${svc['id']}', orElse: () => const {});
              if (s.isNotEmpty) Listing.open(context, s);
            },
            pressedScale: 0.98,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.local_offer_outlined, size: 13, color: AppColors.primary),
                const SizedBox(width: 5),
                Flexible(
                  child: Text('${svc['title']}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                          fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.primary)),
                ),
              ]),
            ),
          ),
        ],
      ]),
    );
  }

  Widget _empty(AppAnim anim, String title, String body) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Column(children: [
          AppLottie(anim, size: 150),
          const SizedBox(height: 6),
          Text(title,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(body,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(fontSize: 13, height: 1.45, color: Colors.grey[600])),
        ]).fadeSlideIn(),
      );

  Widget _skeleton() => Shimmer(
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: Column(children: [
            Container(height: 160, color: const Color(0xFFEDEDF0)),
            const Padding(
              padding: EdgeInsets.all(20),
              child: Column(children: [
                SkeletonBox(width: 90, height: 90, radius: 45),
                SizedBox(height: 14),
                SkeletonBox(width: 200, height: 22),
                SizedBox(height: 10),
                SkeletonBox(width: 150, height: 14),
                SizedBox(height: 20),
                SkeletonBox(height: 64, radius: 18),
                SizedBox(height: 20),
                SkeletonBox(height: 46, radius: 16),
                SizedBox(height: 16),
                Row(children: [
                  Expanded(child: SkeletonBox(height: 180, radius: 22)),
                  SizedBox(width: 12),
                  Expanded(child: SkeletonBox(height: 180, radius: 22)),
                ]),
              ]),
            ),
          ]),
        ),
      );
}

class _TabsHeader extends SliverPersistentHeaderDelegate {
  final Widget child;
  _TabsHeader({required this.child});

  @override
  double get minExtent => 62;
  @override
  double get maxExtent => 62;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => child;

  @override
  bool shouldRebuild(_TabsHeader old) => true;
}
