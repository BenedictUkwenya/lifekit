import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/app_location.dart';
import '../../../core/widgets/app_lottie.dart';
import '../../../core/widgets/lk_ui.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../l10n/app_localizations.dart';
import '../widgets/place_widgets.dart';
import 'place_detail_screen.dart';

/// Places around the user, wherever they are (GPS, or their connection's
/// city): a featured carousel, curated photo rows and a full list per
/// category. Google data when the server has a key, OpenStreetMap otherwise.
class PlacesListScreen extends StatefulWidget {
  final String initialCategory;
  const PlacesListScreen({super.key, this.initialCategory = 'all'});

  @override
  State<PlacesListScreen> createState() => _PlacesListScreenState();
}

class _PlacesListScreenState extends State<PlacesListScreen> {
  static const _cacheKey = 'places_v3_cache';

  final ApiService _api = ApiService();
  final TextEditingController _search = TextEditingController();

  AppLocationResult? _loc;
  String? _city;

  late String _category = widget.initialCategory;
  final Map<String, List<dynamic>> _byCategory = {};
  List<dynamic> _collections = [];
  bool _loadingRows = true;
  bool _loadingList = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    await _loadCache();
    final loc = await AppLocation.current(ask: true);
    if (!mounted) return;
    setState(() {
      _loc = loc;
      _city ??= loc.city;
    });
    await _refresh();
  }

  Future<void> _loadCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null) return;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final age = DateTime.now().millisecondsSinceEpoch - (j['at'] as int? ?? 0);
      if (age > const Duration(hours: 6).inMilliseconds || !mounted) return;
      setState(() {
        _collections = (j['collections'] as List?) ?? [];
        _city = j['city'] as String?;
        _byCategory['all'] = (j['all'] as List?) ?? [];
        _loadingRows = _collections.isEmpty;
        _loadingList = _byCategory['all']!.isEmpty;
      });
    } catch (_) {}
  }

  Future<void> _saveCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode({
        'at': DateTime.now().millisecondsSinceEpoch,
        'city': _city,
        'collections': _collections,
        'all': _byCategory['all'] ?? [],
      }));
    } catch (_) {}
  }

  Future<void> _refresh() async {
    _byCategory.clear();
    await Future.wait([_loadDiscover(), _loadCategory(_category)]);
    if (_category != 'all') await _loadCategory('all');
    _saveCache();
  }

  Future<void> _loadDiscover() async {
    final loc = _loc;
    if (loc == null) return;
    try {
      final r = await _api.getPlacesDiscover(loc.lat, loc.lng);
      final rows = (r['collections'] as List).map(_withDistance).toList();
      final city = (r['area'] as Map?)?['city'] as String?;
      if (mounted) {
        setState(() {
          _collections = rows;
          if (city != null && city.isNotEmpty) _city = city;
        });
      }
    } catch (_) {}
    if (mounted) setState(() => _loadingRows = false);
  }

  Future<void> _loadCategory(String key) async {
    final loc = _loc;
    if (loc == null || _byCategory.containsKey(key)) return;
    if (key == _category && mounted) setState(() => _loadingList = true);
    try {
      final places = await _api.getNearbyPlaces(loc.lat, loc.lng, category: key);
      _byCategory[key] = places.map(_fixDistance).toList();
    } catch (_) {
      _byCategory[key] = [];
    }
    if (mounted && key == _category) setState(() => _loadingList = false);
  }

  /// The server measures from a ~5 km grid point; with GPS, measure from the user.
  dynamic _fixDistance(dynamic p) {
    final loc = _loc;
    if (loc == null || !loc.isGps || p is! Map || p['latitude'] == null) return p;
    final m = Geolocator.distanceBetween(
        loc.lat, loc.lng, (p['latitude'] as num).toDouble(), (p['longitude'] as num).toDouble());
    return {...p, 'distance_km': double.parse((m / 1000).toStringAsFixed(1))};
  }

  dynamic _withDistance(dynamic c) =>
      c is Map ? {...c, 'places': ((c['places'] as List?) ?? []).map(_fixDistance).toList()} : c;

  void _select(String key) {
    setState(() => _category = key);
    _loadCategory(key);
  }

  void _open(dynamic place, [String? heroTag]) => Navigator.push(
        context,
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 450),
          reverseTransitionDuration: const Duration(milliseconds: 350),
          pageBuilder: (_, __, ___) => PlaceDetailScreen(place: place, heroTag: heroTag),
          transitionsBuilder: (_, a, __, child) =>
              FadeTransition(opacity: CurvedAnimation(parent: a, curve: Curves.easeOut), child: child),
        ),
      );

  List<dynamic> get _list {
    final src = _byCategory[_category] ?? const [];
    if (_query.isEmpty) return src;
    final q = _query.toLowerCase();
    // Search everything loaded, not only the open category.
    final seen = <String>{};
    final all = [
      for (final l in _byCategory.values) ...l,
      for (final c in _collections) ...((c['places'] as List?) ?? const []),
    ];
    return all.where((p) {
      if (!seen.add('${p['id']}')) return false;
      return '${p['name']} ${p['type_label'] ?? ''} ${p['category'] ?? ''} ${p['address'] ?? ''}'
          .toLowerCase()
          .contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final browsing = _category == 'all' && _query.isEmpty;
    final rows = browsing ? _collections : const [];
    final featured = rows.isNotEmpty ? (rows.first['places'] as List? ?? const []) : const [];
    final list = _list;
    final city = _city;

    return Scaffold(
      body: LkBackground(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: _refresh,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
              slivers: [
                // ── Header ──
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 20, 0),
                    child: Row(children: [
                      Pressable(
                        onTap: () => Navigator.maybePop(context),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: Lk.shadow()),
                          child: const Icon(Icons.arrow_back_rounded, color: Lk.ink, size: 22),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 400),
                            transitionBuilder: (c, a) => FadeTransition(
                              opacity: a,
                              child: SlideTransition(
                                position: Tween(begin: const Offset(0, 0.3), end: Offset.zero).animate(a),
                                child: c,
                              ),
                            ),
                            child: Text(
                              city == null ? l10n.placesTitle : l10n.placesDiscoverCity(city),
                              key: ValueKey(city),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Lk.title(24),
                            ),
                          ),
                          Row(children: [
                            const PulseDot(color: AppColors.primary, size: 6),
                            const SizedBox(width: 2),
                            Text(l10n.placesNearYou, style: GoogleFonts.poppins(fontSize: 12.5, color: Lk.muted)),
                          ]),
                        ]),
                      ),
                    ]),
                  ).fadeSlideIn(index: 0),
                ),
                // ── Search ──
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
                    child: Container(
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(26),
                        boxShadow: Lk.shadow(),
                      ),
                      child: TextField(
                        controller: _search,
                        onChanged: (v) => setState(() => _query = v.trim()),
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: l10n.placesSearchHint,
                          hintStyle: GoogleFonts.poppins(color: Colors.grey[400], fontSize: 13.5),
                          prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary),
                          suffixIcon: _query.isEmpty
                              ? null
                              : IconButton(
                                  icon: const Icon(Icons.close_rounded, color: Colors.grey),
                                  onPressed: () {
                                    _search.clear();
                                    setState(() => _query = '');
                                  },
                                ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    ),
                  ).fadeSlideIn(index: 1),
                ),
                SliverToBoxAdapter(
                  child: PlaceCatChips(selected: _category, onSelect: _select).fadeSlideIn(index: 2),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 22)),

                // ── Featured + curated rows ──
                if (browsing && _loadingRows && rows.isEmpty) ...[
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: SkeletonBox(height: 300, radius: 26),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 26)),
                  const SliverToBoxAdapter(child: PlaceCarouselSkeleton()),
                ],
                if (featured.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: LkSectionHeader(title: placeCollectionTitle(l10n, '${rows.first['key']}')),
                    ).fadeSlideIn(index: 3),
                  ),
                  SliverToBoxAdapter(
                    child: PlaceFeaturedCarousel(places: featured, onOpen: _open).fadeSlideIn(index: 4),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 26)),
                ],
                for (final (i, c) in rows.skip(1).indexed)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: PlaceCarousel(
                        title: placeCollectionTitle(l10n, '${c['key']}'),
                        places: (c['places'] as List?) ?? const [],
                        heroPrefix: '${c['key']}',
                        onOpen: _open,
                        cardWidth: 180,
                        cardHeight: 230,
                      ).fadeSlideIn(index: 5 + i),
                    ),
                  ),
                if (rows.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
                      child: LkSectionHeader(title: l10n.placesAllNearby),
                    ),
                  ),

                // ── List ──
                if (_loadingList && list.isEmpty)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: SizedBox(height: 520, child: SkeletonList(count: 3)),
                    ),
                  )
                else if (list.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(32, 24, 32, 0),
                      child: Column(children: [
                        const AppLottie(AppAnim.search, size: 130),
                        Text(l10n.txNoPlacesFound,
                            style: GoogleFonts.poppins(color: Colors.grey[700], fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text(l10n.placesTryAgainHint,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(color: Colors.grey, fontSize: 12)),
                        TextButton.icon(
                          onPressed: _refresh,
                          icon: const Icon(Icons.refresh_rounded),
                          label: Text(l10n.retry),
                        ),
                      ]),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    sliver: SliverList.builder(
                      // New key per category so the cards animate in again.
                      key: ValueKey('$_category|$_query'),
                      itemCount: list.length,
                      itemBuilder: (_, i) {
                        final tag = placeHeroTag('list-$_category', list[i]);
                        return PlaceListCard(
                          place: list[i],
                          heroTag: tag,
                          onTap: () => _open(list[i], tag),
                        ).cascadeIn(i);
                      },
                    ),
                  ),
                if (list.isNotEmpty && list.first['source'] == 'google')
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 36),
                      child: Text(l10n.placesGoogleCredit,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey[500])),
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
