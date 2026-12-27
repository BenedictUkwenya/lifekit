import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/app_cache.dart';
import '../../../core/utils/category_icons.dart';
import '../../../core/widgets/app_lottie.dart';
import '../../../core/widgets/listing_card.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/service_cover.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../l10n/app_localizations.dart';

enum StoreMode { all, book, swap }

enum StoreSort { recommended, topRated, priceLow, priceHigh, newest }

/// The Store: one place that only shows listings, like an app store.
///
/// Without filters it is a storefront (featured, top rated, open to swap,
/// new, then a shelf per category). Choosing a category, searching, sorting
/// or switching Book/Swap turns it into a filtered grid. It replaces the old
/// "All categories" and "category results" pages.
class StoreScreen extends StatefulWidget {
  final String? initialCategoryId;
  final StoreMode initialMode;
  final String? initialQuery;

  const StoreScreen({
    super.key,
    this.initialCategoryId,
    this.initialMode = StoreMode.all,
    this.initialQuery,
  });

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  static const Color _bg = Color(0xFFF7F5F6);
  static const Color _gold = Color(0xFFE8A020);

  final ApiService _api = ApiService();
  final TextEditingController _search = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final PageController _featured = PageController(viewportFraction: 0.88);
  Timer? _debounce;
  Timer? _autoplay;

  bool _loading = true;
  bool _failed = false;
  List<Map> _services = [];
  List<Map> _categories = [];

  late StoreMode _mode = widget.initialMode;
  StoreSort _sort = StoreSort.recommended;
  late String? _cat = widget.initialCategoryId;
  String? _sub; // sub-category name inside the chosen category
  String _query = '';
  int _featuredPage = 0;

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery != null) {
      _search.text = widget.initialQuery!;
      _query = widget.initialQuery!.trim().toLowerCase();
    }
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _autoplay?.cancel();
    _search.dispose();
    _scroll.dispose();
    _featured.dispose();
    super.dispose();
  }

  Future<void> _load({bool fresh = false}) async {
    if (fresh) AppCache.instance.clear();
    try {
      final data = await _api.getStore();
      if (!mounted) return;
      setState(() {
        _services = ((data['services'] as List?) ?? const []).whereType<Map>().toList();
        _categories = ((data['categories'] as List?) ?? const []).whereType<Map>().toList();
        if (_cat != null && !_categories.any((c) => '${c['id']}' == _cat)) _cat = null;
        _loading = false;
        _failed = false;
      });
      _startAutoplay();
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = _services.isEmpty;
        });
      }
    }
  }

  void _startAutoplay() {
    _autoplay?.cancel();
    _autoplay = Timer.periodic(const Duration(seconds: 5), (_) {
      final n = _featuredList.length;
      if (!mounted || n < 2 || !_featured.hasClients || !_isFront) return;
      _featured.animateToPage((_featuredPage + 1) % n,
          duration: const Duration(milliseconds: 650), curve: Curves.easeInOutCubic);
    });
  }

  // ── Filtering & sorting ────────────────────────────────────────────────

  bool get _isFront =>
      _cat == null && _query.isEmpty && _mode == StoreMode.all && _sort == StoreSort.recommended;

  bool _isSwap(Map s) => s['is_skill_swap_available'] == true;

  String _catName(String? id) =>
      '${_categories.firstWhere((c) => '${c['id']}' == id, orElse: () => const {})['name'] ?? ''}';

  String? _subOf(Map s) {
    final c = s['service_categories'];
    final n = c is Map ? c['name']?.toString() : null;
    return (n == null || n.isEmpty) ? null : n;
  }

  bool _matches(Map s) {
    if (_mode == StoreMode.swap && !_isSwap(s)) return false;
    if (_cat != null && '${s['root_category_id']}' != _cat) return false;
    if (_sub != null && _subOf(s) != _sub) return false;
    if (_query.isEmpty) return true;
    final p = Listing.provider(s);
    final hay = [
      s['title'],
      s['description'],
      _subOf(s),
      _catName('${s['root_category_id']}'),
      p?['full_name'],
      s['location_text'],
      ...((s['service_options'] as List?) ?? const []).whereType<Map>().map((o) => o['name']),
    ].whereType<Object>().join(' ').toLowerCase();
    return _query.split(RegExp(r'\s+')).every(hay.contains);
  }

  double _score(Map s) {
    final tier = '${Listing.provider(s)?['subscription_tier'] ?? ''}';
    final rating = Listing.rating(s) ?? 0;
    final reviews = Listing.reviews(s);
    final photo = Listing.image(s) != null ? 1.5 : 0;
    final t = tier == 'pro' ? 2 : (tier == 'plus' ? 1 : 0);
    return t + photo + rating * 0.8 + (reviews.clamp(0, 50) / 25);
  }

  int _newest(Map a, Map b) => '${b['created_at'] ?? ''}'.compareTo('${a['created_at'] ?? ''}');

  List<Map> _sorted(List<Map> list, StoreSort sort) {
    final out = List<Map>.from(list);
    switch (sort) {
      case StoreSort.recommended:
        out.sort((a, b) => _score(b).compareTo(_score(a)));
      case StoreSort.topRated:
        out.sort((a, b) {
          final r = (Listing.rating(b) ?? -1).compareTo(Listing.rating(a) ?? -1);
          return r != 0 ? r : Listing.reviews(b).compareTo(Listing.reviews(a));
        });
      case StoreSort.priceLow:
        out.sort((a, b) => (Listing.fromPrice(a) ?? double.infinity)
            .compareTo(Listing.fromPrice(b) ?? double.infinity));
      case StoreSort.priceHigh:
        out.sort((a, b) => (Listing.fromPrice(b) ?? -1).compareTo(Listing.fromPrice(a) ?? -1));
      case StoreSort.newest:
        out.sort(_newest);
    }
    return out;
  }

  List<Map> get _results => _sorted(_services.where(_matches).toList(), _sort);

  List<Map> get _featuredList => _sorted(
        _services.where((s) => Listing.image(s) != null).toList(),
        StoreSort.recommended,
      ).take(6).toList();

  void _setQuery(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 220), () {
      if (mounted) setState(() => _query = v.trim().toLowerCase());
    });
  }

  void _pickCategory(String? id) {
    HapticFeedback.selectionClick();
    setState(() {
      _cat = (_cat == id) ? null : id;
      _sub = null;
    });
    if (_scroll.hasClients && _scroll.offset > 160) {
      _scroll.animateTo(160, duration: Motion.medium, curve: Motion.curve);
    }
  }

  void _clearAll() {
    _search.clear();
    setState(() {
      _query = '';
      _cat = null;
      _sub = null;
      _mode = StoreMode.all;
      _sort = StoreSort.recommended;
    });
  }

  String _sortLabel(AppLocalizations l10n, StoreSort s) => switch (s) {
        StoreSort.recommended => l10n.stSortRecommended,
        StoreSort.topRated => l10n.stSortTopRated,
        StoreSort.priceLow => l10n.stSortPriceLow,
        StoreSort.priceHigh => l10n.stSortPriceHigh,
        StoreSort.newest => l10n.stSortNewest,
      };

  void _openSort() {
    final l10n = AppLocalizations.of(context);
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        child: SafeArea(
          top: false,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 14),
            Text(l10n.stSortBy, style: GoogleFonts.poppins(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            for (final (i, s) in StoreSort.values.indexed)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                tileColor: s == _sort ? AppColors.primary.withValues(alpha: 0.06) : null,
                leading: Icon(
                  switch (s) {
                    StoreSort.recommended => Icons.auto_awesome_rounded,
                    StoreSort.topRated => Icons.star_rounded,
                    StoreSort.priceLow => Icons.south_rounded,
                    StoreSort.priceHigh => Icons.north_rounded,
                    StoreSort.newest => Icons.fiber_new_rounded,
                  },
                  color: s == _sort ? AppColors.primary : Colors.grey[600],
                ),
                title: Text(_sortLabel(l10n, s),
                    style: GoogleFonts.poppins(
                        fontWeight: s == _sort ? FontWeight.w700 : FontWeight.w500,
                        color: s == _sort ? AppColors.primary : AppColors.textDark)),
                trailing: s == _sort
                    ? const Icon(Icons.check_circle_rounded, color: AppColors.primary).popIn()
                    : null,
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _sort = s);
                },
              ).animate(delay: Duration(milliseconds: 40 * i)).fadeIn().slideX(begin: 0.05, end: 0),
          ]),
        ),
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: _bg,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => _load(fresh: true),
        child: CustomScrollView(
          controller: _scroll,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          slivers: [
            _appBar(l10n),
            SliverPersistentHeader(pinned: true, delegate: _FiltersHeader(child: _filters(l10n))),
            if (_loading)
              SliverToBoxAdapter(child: _skeleton())
            else if (_failed)
              SliverFillRemaining(hasScrollBody: false, child: _error(l10n))
            else if (_isFront)
              ..._front(l10n)
            else
              ..._grid(l10n),
            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        ),
      ),
    );
  }

  Widget _appBar(AppLocalizations l10n) {
    final top = MediaQuery.of(context).padding.top;
    // Toolbar + subtitle + search field, sized for the phone's text scale so
    // there is no empty band between the title and the search.
    final subtitleH = MediaQuery.textScalerOf(context).scale(13) * 1.5;
    return SliverAppBar(
      pinned: true,
      expandedHeight: 64 + 4 + subtitleH + 10 + 48 + 16,
      collapsedHeight: 64,
      backgroundColor: AppColors.primary,
      surfaceTintColor: AppColors.primary,
      elevation: 0,
      leading: Navigator.canPop(context)
          ? IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
              onPressed: () => Navigator.pop(context),
            )
          : null,
      titleSpacing: Navigator.canPop(context) ? 0 : 20,
      title: Text(l10n.stTitle,
          style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.primary, AppColors.primaryBright],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(children: [
            // Soft floating circles for depth.
            // Animation centred in its soft circle, beside the title.
            Positioned(
              right: -24,
              top: top - 34,
              child: SizedBox(
                width: 150,
                height: 150,
                child: Stack(alignment: Alignment.center, children: [
                  Container(
                    decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.10)),
                  ),
                  AppLottie(AppAnim.search, size: 128),
                ]),
              )
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .moveY(begin: 0, end: 8, duration: 3.seconds, curve: Curves.easeInOut),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 16,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l10n.stSubtitle(_services.length),
                    style: GoogleFonts.poppins(fontSize: 13, color: Colors.white.withValues(alpha: 0.85))),
                const SizedBox(height: 10),
                Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 14, offset: const Offset(0, 6)),
                    ],
                  ),
                  child: Row(children: [
                    const SizedBox(width: 14),
                    Icon(Icons.search_rounded, color: Colors.grey[500]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _search,
                        onChanged: (v) {
                          setState(() {});
                          _setQuery(v);
                        },
                        textInputAction: TextInputAction.search,
                        style: GoogleFonts.poppins(fontSize: 14),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText: l10n.stSearchHint,
                          hintStyle: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[400]),
                        ),
                      ),
                    ),
                    if (_search.text.isNotEmpty)
                      IconButton(
                        icon: Icon(Icons.close_rounded, color: Colors.grey[500], size: 20),
                        onPressed: () {
                          _search.clear();
                          setState(() => _query = '');
                        },
                      ),
                  ]),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _filters(AppLocalizations l10n) {
    final modes = [
      (StoreMode.all, l10n.ppAll, Icons.apps_rounded),
      (StoreMode.book, l10n.stModeBook, Icons.event_available_rounded),
      (StoreMode.swap, l10n.stModeSwap, Icons.swap_horiz_rounded),
    ];
    return Container(
      color: _bg,
      padding: const EdgeInsets.only(top: 10, bottom: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(children: [
            Expanded(
              child: Container(
                height: 40,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(color: const Color(0xFFECE8EA), borderRadius: BorderRadius.circular(14)),
                child: LayoutBuilder(builder: (context, c) {
                  final w = c.maxWidth / modes.length;
                  final idx = modes.indexWhere((m) => m.$1 == _mode);
                  return Stack(children: [
                    AnimatedPositioned(
                      duration: Motion.medium,
                      curve: Curves.easeOutBack,
                      left: idx * w,
                      top: 0,
                      bottom: 0,
                      width: w,
                      child: Container(
                        decoration: BoxDecoration(
                          color: _mode == StoreMode.swap ? _gold : AppColors.primary,
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: Row(children: [
                      for (final m in modes)
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _mode = m.$1);
                            },
                            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                              // Long Georgian/Russian labels need the icon's room.
                              if (w >= 74) ...[
                                Icon(m.$3, size: 15, color: _mode == m.$1 ? Colors.white : Colors.grey[600]),
                                const SizedBox(width: 4),
                              ] else
                                const SizedBox(width: 4),
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(m.$2,
                                    maxLines: 1,
                                    style: GoogleFonts.poppins(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: _mode == m.$1 ? Colors.white : Colors.grey[700],
                                    )),
                                ),
                              ),
                              if (w < 74) const SizedBox(width: 4),
                            ]),
                          ),
                        ),
                      ]),
                    ),
                  ]);
                }),
              ),
            ),
            const SizedBox(width: 10),
            Pressable(
              onTap: _openSort,
              child: AnimatedContainer(
                duration: Motion.fast,
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: _sort == StoreSort.recommended ? Colors.white : AppColors.primary,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Row(children: [
                  Icon(Icons.swap_vert_rounded,
                      size: 18, color: _sort == StoreSort.recommended ? AppColors.textDark : Colors.white),
                  const SizedBox(width: 4),
                  Text(l10n.stSort,
                      style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: _sort == StoreSort.recommended ? AppColors.textDark : Colors.white)),
                ]),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              _catChip(null, l10n.ppAll, _cat == null),
              for (final c in _categories) _catChip('${c['id']}', '${c['name']}', _cat == '${c['id']}'),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _catChip(String? id, String name, bool on) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Pressable(
          onTap: () => _pickCategory(id),
          child: AnimatedContainer(
            duration: Motion.fast,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: on ? AppColors.textDark : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: on ? AppColors.textDark : Colors.grey.shade300),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (id != null) ...[
                CategoryIcons.glyph(name, size: 15, color: on ? Colors.white : CategoryIcons.tint(name)),
                const SizedBox(width: 6),
              ],
              Text(name,
                  style: GoogleFonts.poppins(
                      fontSize: 12.5, fontWeight: FontWeight.w600, color: on ? Colors.white : AppColors.textDark)),
            ]),
          ),
        ),
      );

  // ── Storefront ─────────────────────────────────────────────────────────

  List<Widget> _front(AppLocalizations l10n) {
    final featured = _featuredList;
    final top = _sorted(_services.where((s) => Listing.rating(s) != null).toList(), StoreSort.topRated)
        .take(10)
        .toList();
    final swaps = _sorted(_services.where(_isSwap).toList(), StoreSort.recommended).take(10).toList();
    final fresh = _sorted(_services, StoreSort.newest).take(10).toList();
    var i = 0;
    return [
      if (featured.isNotEmpty) SliverToBoxAdapter(child: _featuredCarousel(featured).fadeSlideIn(index: i++)),
      SliverToBoxAdapter(child: _categoryTiles(l10n).fadeSlideIn(index: i++)),
      if (top.isNotEmpty)
        SliverToBoxAdapter(
          child: _shelf(l10n.stShelfTopRated, top, icon: Icons.star_rounded, color: Colors.amber,
              onAll: () => setState(() => _sort = StoreSort.topRated)).fadeSlideIn(index: i++),
        ),
      if (swaps.isNotEmpty)
        SliverToBoxAdapter(
          child: _shelf(l10n.stShelfSwap, swaps, icon: Icons.swap_horiz_rounded, color: _gold,
              subtitle: l10n.stShelfSwapSub,
              swapTap: true,
              onAll: () => setState(() => _mode = StoreMode.swap)).fadeSlideIn(index: i++),
        ),
      if (fresh.isNotEmpty)
        SliverToBoxAdapter(
          child: _shelf(l10n.stShelfNew, fresh, icon: Icons.fiber_new_rounded, color: const Color(0xFF10B981),
              onAll: () => setState(() => _sort = StoreSort.newest)).fadeSlideIn(index: i++),
        ),
      for (final c in _categories)
        SliverToBoxAdapter(
          child: _shelf(
            '${c['name']}',
            _sorted(_services.where((s) => '${s['root_category_id']}' == '${c['id']}').toList(),
                    StoreSort.recommended)
                .take(10)
                .toList(),
            glyphName: '${c['name']}',
            onAll: () => _pickCategory('${c['id']}'),
          ),
        ),
    ];
  }

  Widget _featuredCarousel(List<Map> items) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(children: [
        SizedBox(
          height: 210,
          child: PageView.builder(
            controller: _featured,
            itemCount: items.length,
            onPageChanged: (p) => setState(() => _featuredPage = p),
            itemBuilder: (_, k) {
              final s = items[k];
              final img = Listing.image(s);
              final p = Listing.provider(s);
              final tag = 'store-feat-${s['id']}';
              return AnimatedBuilder(
                animation: _featured,
                builder: (context, child) {
                  double d = 0;
                  if (_featured.hasClients && _featured.position.haveDimensions) {
                    d = ((_featured.page ?? 0) - k).abs().clamp(0.0, 1.0);
                  } else {
                    d = k == _featuredPage ? 0 : 1;
                  }
                  return Transform.scale(scale: 1 - d * 0.06, child: child);
                },
                child: Pressable(
                  onTap: () => Listing.open(context, s, heroTag: tag),
                  pressedScale: 0.98,
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withValues(alpha: 0.14), blurRadius: 20, offset: const Offset(0, 10)),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: Stack(fit: StackFit.expand, children: [
                        Hero(tag: tag, child: ServiceCover(imageUrl: img, height: 210)),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Colors.transparent, Color(0xCC000000)],
                              stops: [0.35, 1],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 14,
                          top: 14,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.auto_awesome_rounded, size: 13, color: AppColors.primary),
                              const SizedBox(width: 4),
                              Text(l10n.stFeatured,
                                  style: GoogleFonts.poppins(
                                      fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary)),
                            ]),
                          ),
                        ),
                        Positioned(
                          left: 16,
                          right: 16,
                          bottom: 14,
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('${s['title'] ?? ''}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                    fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white, height: 1.25)),
                            const SizedBox(height: 4),
                            Row(children: [
                              Expanded(
                                child: Text('${p?['full_name'] ?? ''}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.poppins(fontSize: 12.5, color: Colors.white70)),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(Listing.priceLabel(l10n, s),
                                    style: GoogleFonts.poppins(
                                        fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.white)),
                              ),
                            ]),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(items.length, (d) {
            final on = d == _featuredPage;
            return AnimatedContainer(
              duration: Motion.medium,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: on ? 18 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: on ? AppColors.primary : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
      ]),
    );
  }

  Widget _categoryTiles(AppLocalizations l10n) {
    if (_categories.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l10n.stCategories, style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        SizedBox(
          height: 96,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: _categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, k) {
              final c = _categories[k];
              final name = '${c['name']}';
              return Pressable(
                onTap: () => _pickCategory('${c['id']}'),
                child: SizedBox(
                  width: 74,
                  child: Column(children: [
                    CategoryIcons.bubble(name, size: 56),
                    const SizedBox(height: 6),
                    Text(name,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(fontSize: 11, height: 1.2, fontWeight: FontWeight.w500)),
                  ]),
                ),
              ).cascadeIn(k);
            },
          ),
        ),
      ]),
    );
  }

  Widget _shelf(
    String title,
    List<Map> items, {
    IconData? icon,
    Color? color,
    String? glyphName,
    String? subtitle,
    VoidCallback? onAll,
    bool swapTap = false,
  }) {
    if (items.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 26),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(children: [
            if (icon != null)
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: (color ?? AppColors.primary).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, size: 17, color: color),
              )
            else if (glyphName != null)
              CategoryIcons.bubble(glyphName, size: 30),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(fontSize: 17, height: 1.25, fontWeight: FontWeight.w800)),
                if (subtitle != null)
                  Text(subtitle, style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.grey[600])),
              ]),
            ),
            if (onAll != null)
              TextButton(
                onPressed: onAll,
                style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(l10n.seeAll, style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600)),
                  const Icon(Icons.chevron_right_rounded, size: 18),
                ]),
              ),
          ]),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 258,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            clipBehavior: Clip.none,
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (_, k) => ListingCard(
              service: items[k],
              width: 190,
              imageHeight: 128,
              heroPrefix: 'store-${title.hashCode}',
              swapTap: swapTap,
            ).cascadeIn(k),
          ),
        ),
      ]),
    );
  }

  // ── Filtered grid ──────────────────────────────────────────────────────

  List<Widget> _grid(AppLocalizations l10n) {
    final results = _results;
    final subs = <String>[];
    if (_cat != null) {
      for (final s in _services.where((s) => '${s['root_category_id']}' == _cat)) {
        final n = _subOf(s);
        if (n != null && n != _catName(_cat) && !subs.contains(n)) subs.add(n);
      }
    }
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (subs.length > 1) ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                child: Row(children: [
                  for (final n in subs)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(n, style: GoogleFonts.poppins(fontSize: 12)),
                        selected: _sub == n,
                        showCheckmark: false,
                        selectedColor: AppColors.primary.withValues(alpha: 0.12),
                        side: BorderSide(color: _sub == n ? AppColors.primary : Colors.grey.shade300),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        backgroundColor: Colors.white,
                        onSelected: (_) => setState(() => _sub = _sub == n ? null : n),
                      ),
                    ),
                ]),
              ),
              const SizedBox(height: 10),
            ],
            Row(children: [
              Expanded(
                child: AnimatedSwitcher(
                  duration: Motion.fast,
                  child: Text(
                    l10n.stResults(results.length),
                    key: ValueKey(results.length),
                    style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              if (_sort != StoreSort.recommended)
                Text(_sortLabel(l10n, _sort),
                    style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600])),
              TextButton(
                onPressed: _clearAll,
                style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                child: Text(l10n.stClear, style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600)),
              ),
            ]),
          ]),
        ),
      ),
      if (results.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(32, 10, 32, 0),
            child: Column(children: [
              AppLottie(AppAnim.emptyBox, size: 160),
              Text(l10n.stEmptyTitle,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(l10n.stEmptyBody,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[600])),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: _clearAll,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(l10n.stClear, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
              ),
            ]).fadeSlideIn(),
          ),
        )
      else
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
          sliver: SliverToBoxAdapter(
            child: LayoutBuilder(builder: (context, c) {
              final w = (c.maxWidth - 12) / 2;
              return Wrap(
                spacing: 12,
                runSpacing: 14,
                children: [
                  for (var k = 0; k < results.length; k++)
                    ListingCard(
                      key: ValueKey('g${results[k]['id']}'),
                      service: results[k],
                      width: w,
                      imageHeight: 120,
                      heroPrefix: 'store-grid',
                      swapTap: _mode == StoreMode.swap,
                    ).cascadeIn(k),
                ],
              );
            }),
          ),
        ),
    ];
  }

  Widget _skeleton() => Shimmer(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SkeletonBox(height: 200, radius: 26),
            const SizedBox(height: 22),
            const SkeletonBox(width: 140, height: 20),
            const SizedBox(height: 12),
            Row(children: List.generate(4, (_) => const Padding(
                  padding: EdgeInsets.only(right: 14),
                  child: SkeletonBox(width: 56, height: 56, radius: 28),
                ))),
            const SizedBox(height: 22),
            const SkeletonBox(width: 160, height: 20),
            const SizedBox(height: 12),
            const Row(children: [
              Expanded(child: SkeletonBox(height: 220, radius: 22)),
              SizedBox(width: 14),
              Expanded(child: SkeletonBox(height: 220, radius: 22)),
            ]),
          ]),
        ),
      );

  Widget _error(AppLocalizations l10n) => Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.wifi_off_rounded, size: 56, color: Colors.grey[400]).popIn(),
          const SizedBox(height: 12),
          Text(l10n.sdLoadFailed,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(fontSize: 14.5, fontWeight: FontWeight.w600)),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: () {
              setState(() => _loading = true);
              _load(fresh: true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: Text(l10n.sdTryAgain),
          ),
        ]),
      );
}

class _FiltersHeader extends SliverPersistentHeaderDelegate {
  final Widget child;
  _FiltersHeader({required this.child});

  @override
  double get minExtent => 106;
  @override
  double get maxExtent => 106;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => child;

  @override
  bool shouldRebuild(_FiltersHeader old) => true;
}

/// The big "Browse the Store" card shown on Home and Explore.
class StoreBanner extends StatelessWidget {
  const StoreBanner({super.key});

  // A light card with floating category icons, so it reads as a shop and
  // never looks like the maroon Communities card below it.
  static const _ink = Color(0xFF2B1B22);
  static const _cream = Color(0xFFFFF6EC);
  static const _peach = Color(0xFFFFE2CC);
  static const _icons = ['Cleaning Services', 'Nail Techs', 'Tour guide', 'Pet Sitters'];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget floating(String name, double size, int i) => CategoryIcons.bubble(name, size: size)
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .moveY(begin: 0, end: i.isEven ? -5 : 5, duration: (1800 + i * 350).ms, curve: Curves.easeInOut);

    return Pressable(
      pressedScale: 0.97,
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StoreScreen())),
      child: Container(
        height: 124,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [_cream, _peach],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white, width: 1.5),
          boxShadow: [
            BoxShadow(color: const Color(0xFFE8A020).withValues(alpha: 0.18), blurRadius: 22, offset: const Offset(0, 10)),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          // Category icons drifting on the right, like a shop window.
          Positioned(right: 70, top: 14, child: floating(_icons[0], 38, 0)),
          Positioned(right: 18, top: 10, child: floating(_icons[1], 46, 1)),
          Positioned(right: 84, bottom: 12, child: floating(_icons[2], 44, 2)),
          Positioned(right: 26, bottom: 16, child: floating(_icons[3], 36, 3)),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 132, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(children: [
                  const Icon(Icons.local_mall_rounded, color: AppColors.primary, size: 19),
                  const SizedBox(width: 7),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(l10n.stBannerTitle,
                          maxLines: 1,
                          style: GoogleFonts.poppins(fontSize: 17, fontWeight: FontWeight.w800, color: _ink)),
                    ),
                  ),
                ]),
                const SizedBox(height: 3),
                Text(l10n.stBannerBody,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(fontSize: 12, height: 1.35, color: _ink.withValues(alpha: 0.7))),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(color: _ink, borderRadius: BorderRadius.circular(20)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(l10n.stBannerCta,
                        style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white)),
                    const SizedBox(width: 4),
                    const Icon(Icons.arrow_forward_rounded, size: 13, color: Colors.white)
                        .animate(onPlay: (c) => c.repeat(reverse: true))
                        .moveX(begin: 0, end: 3, duration: 900.ms),
                  ]),
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}
