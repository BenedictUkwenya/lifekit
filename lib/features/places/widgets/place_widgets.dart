import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/lk_ui.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../l10n/app_localizations.dart';
import 'place_category_art.dart';

/// A place category the server understands (`/places/nearby?category=`).
class PlaceCat {
  final String key;
  final IconData icon;
  const PlaceCat(this.key, this.icon);

  String label(AppLocalizations l10n) => switch (key) {
        'food' => l10n.placesCatFood,
        'cafe' => l10n.placesCatCafe,
        'sights' => l10n.placesCatSights,
        'nightlife' => l10n.placesCatNightlife,
        'wellness' => l10n.placesCatWellness,
        'shopping' => l10n.placesCatShopping,
        'stays' => l10n.placesCatStays,
        'essentials' => l10n.placesCatEssentials,
        _ => l10n.placesCatAll,
      };
}

const placeCats = <PlaceCat>[
  PlaceCat('all', Icons.explore_rounded),
  PlaceCat('food', Icons.restaurant_rounded),
  PlaceCat('cafe', Icons.local_cafe_rounded),
  PlaceCat('sights', Icons.account_balance_rounded),
  PlaceCat('nightlife', Icons.wine_bar_rounded),
  PlaceCat('wellness', Icons.spa_rounded),
  PlaceCat('shopping', Icons.shopping_bag_rounded),
  PlaceCat('stays', Icons.hotel_rounded),
  PlaceCat('essentials', Icons.local_pharmacy_rounded),
];

String placeCollectionTitle(AppLocalizations l10n, String key) => switch (key) {
      'top_rated' => l10n.placesColTopRated,
      'open_now' => l10n.placesColOpenNow,
      'hidden_gems' => l10n.placesColHiddenGems,
      'cafe' => l10n.placesColCafe,
      'food' => l10n.placesColFood,
      'sights' => l10n.placesColSights,
      'nightlife' => l10n.placesColNightlife,
      'wellness' => l10n.placesColWellness,
      _ => l10n.placesTitle,
    };

List<String> placeImages(dynamic place) =>
    (place['image_urls'] as List?)?.whereType<String>().toList() ?? const <String>[];

double? placeRating(dynamic place) => (place['rating'] as num?)?.toDouble();
int? placeReviewCount(dynamic place) => (place['review_count'] as num?)?.toInt();

/// "1.2k" style counts.
String compactCount(int n) {
  if (n >= 10000) return '${(n / 1000).round()}k';
  if (n >= 1000) return '${(n / 1000).toStringAsFixed(1).replaceAll('.0', '')}k';
  return '$n';
}

String priceSigns(dynamic place) {
  final p = (place['price_level'] as num?)?.toInt();
  if (p == null || p <= 0) return '';
  return '₾' * p.clamp(1, 4);
}

/// Photo, or the honest category artwork when there is none.
class PlacePhoto extends StatelessWidget {
  final dynamic place;
  final double height;
  final int index;
  const PlacePhoto({super.key, required this.place, required this.height, this.index = 0});

  @override
  Widget build(BuildContext context) {
    final images = placeImages(place);
    final style = placeCategoryStyle(place['category']?.toString());
    if (images.length <= index) return PlaceCategoryArt(style: style, height: height);
    return CachedNetworkImage(
      imageUrl: images[index],
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
      fadeInDuration: const Duration(milliseconds: 250),
      placeholder: (_, __) => SkeletonBox(height: height, radius: 0),
      errorWidget: (_, __, ___) => PlaceCategoryArt(style: style, height: height),
    );
  }
}

/// ★ 4.7 (1.2k)
class PlaceRatingPill extends StatelessWidget {
  final dynamic place;
  final bool onPhoto;
  const PlaceRatingPill({super.key, required this.place, this.onPhoto = false});

  @override
  Widget build(BuildContext context) {
    final r = placeRating(place);
    if (r == null) return const SizedBox.shrink();
    final n = placeReviewCount(place);
    final child = Row(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.star_rounded, size: 15, color: Color(0xFFF5A623)),
      const SizedBox(width: 3),
      Text(r.toStringAsFixed(1),
          style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700, color: Lk.ink)),
      if (n != null) ...[
        const SizedBox(width: 3),
        Text('(${compactCount(n)})', style: GoogleFonts.poppins(fontSize: 11, color: Lk.muted)),
      ],
    ]);
    if (!onPhoto) return child;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(20),
      ),
      child: child,
    );
  }
}

/// Green "Open now" / grey "Closed now" dot label.
class PlaceOpenBadge extends StatelessWidget {
  final dynamic place;
  const PlaceOpenBadge({super.key, required this.place});

  @override
  Widget build(BuildContext context) {
    final open = place['open_now'];
    if (open is! bool) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final color = open ? const Color(0xFF1E9E5A) : const Color(0xFF9A9A9A);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      open ? PulseDot(color: color) : Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 5),
      Text(open ? l10n.placesOpenNow : l10n.placesClosedNow,
          style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600, color: color)),
    ]);
  }
}

/// Tall photo card for carousels: photo with name and rating over it.
class PlacePosterCard extends StatelessWidget {
  final dynamic place;
  final VoidCallback onTap;
  final double width;
  final double height;
  final String? heroTag;
  const PlacePosterCard({
    super.key,
    required this.place,
    required this.onTap,
    this.width = 200,
    this.height = 250,
    this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    final style = placeCategoryStyle(place['category']?.toString());
    final sub = [place['type_label'] ?? place['category'], priceSigns(place)]
        .where((s) => s != null && '$s'.isNotEmpty)
        .join(' · ');
    return Pressable(
      onTap: onTap,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), boxShadow: Lk.shadow(1.2)),
        clipBehavior: Clip.antiAlias,
        child: Stack(fit: StackFit.expand, children: [
          heroTag == null
              ? PlacePhoto(place: place, height: height)
              : Hero(tag: heroTag!, child: PlacePhoto(place: place, height: height)),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.45, 1],
                colors: [Colors.transparent, Color(0xD9000000)],
              ),
            ),
          ),
          Positioned(top: 12, left: 12, child: PlaceRatingPill(place: place, onPhoto: true)),
          if (place['open_now'] == true)
            const Positioned(top: 14, right: 14, child: PulseDot(color: Color(0xFF2BD47A), size: 10, ring: true)),
          Positioned(
            left: 14,
            right: 14,
            bottom: 14,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(style.icon, size: 13, color: Colors.white70),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(sub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(fontSize: 11, color: Colors.white70)),
                ),
              ]),
              const SizedBox(height: 3),
              Text('${place['name'] ?? ''}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                      fontSize: 15.5, fontWeight: FontWeight.w700, color: Colors.white, height: 1.25)),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Wide list card: photo on top, name, rating, open state, distance.
class PlaceListCard extends StatelessWidget {
  final dynamic place;
  final VoidCallback onTap;
  final String? heroTag;
  const PlaceListCard({super.key, required this.place, required this.onTap, this.heroTag});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = placeCategoryStyle(place['category']?.toString());
    final hasPhoto = placeImages(place).isNotEmpty;
    final distance = place['distance_km'] != null ? l10n.placesKmAway('${place['distance_km']}') : null;
    final meta = [place['type_label'] ?? place['category'], priceSigns(place), place['address']]
        .where((s) => s != null && '$s'.trim().isNotEmpty && s != 'Nearby')
        .join(' · ');

    return Pressable(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: Lk.card(radius: 22),
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Stack(children: [
            heroTag == null
                ? PlacePhoto(place: place, height: hasPhoto ? 170 : 110)
                : Hero(tag: heroTag!, child: PlacePhoto(place: place, height: hasPhoto ? 170 : 110)),
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(style.icon, size: 12, color: style.color),
                  const SizedBox(width: 4),
                  Text('${place['type_label'] ?? place['category'] ?? ''}',
                      style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w600, color: style.color)),
                ]),
              ),
            ),
            if (distance != null)
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(distance,
                      style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w600, color: Colors.white)),
                ),
              ),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${place['name'] ?? ''}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 15.5, height: 1.3, color: Lk.ink)),
              const SizedBox(height: 6),
              Row(children: [
                PlaceRatingPill(place: place),
                if (placeRating(place) != null && place['open_now'] is bool) const SizedBox(width: 12),
                PlaceOpenBadge(place: place),
              ]),
              if (meta.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(fontSize: 12, color: Lk.muted)),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Horizontal row of poster cards with a title.
class PlaceCarousel extends StatelessWidget {
  final String title;
  final List<dynamic> places;
  final void Function(dynamic place, String heroTag) onOpen;
  final String? actionLabel;
  final VoidCallback? onAction;
  final double cardWidth;
  final double cardHeight;
  final String heroPrefix;
  const PlaceCarousel({
    super.key,
    required this.title,
    required this.places,
    required this.onOpen,
    this.actionLabel,
    this.onAction,
    this.cardWidth = 200,
    this.cardHeight = 250,
    this.heroPrefix = 'row',
  });

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: LkSectionHeader(title: title, actionLabel: actionLabel, onAction: onAction),
      ),
      const SizedBox(height: 12),
      SizedBox(
        height: cardHeight + 16,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          itemCount: places.length,
          separatorBuilder: (_, __) => const SizedBox(width: 14),
          itemBuilder: (_, i) => PlacePosterCard(
            place: places[i],
            width: cardWidth,
            height: cardHeight,
            heroTag: placeHeroTag(heroPrefix, places[i]),
            onTap: () => onOpen(places[i], placeHeroTag(heroPrefix, places[i])),
          ).cascadeIn(i),
        ),
      ),
    ]);
  }
}

/// Category chip row (icon + label), burgundy when selected.
class PlaceCatChips extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelect;
  final List<PlaceCat> cats;
  const PlaceCatChips({super.key, required this.selected, required this.onSelect, this.cats = placeCats});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      height: 42,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: cats.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final c = cats[i];
          final on = c.key == selected;
          return Pressable(
            onTap: () => onSelect(c.key),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: on ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.circular(21),
                boxShadow: on
                    ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.28), blurRadius: 12, offset: const Offset(0, 5))]
                    : Lk.shadow(0.8),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(c.icon, size: 16, color: on ? Colors.white : AppColors.primary),
                const SizedBox(width: 6),
                Text(c.label(l10n),
                    style: GoogleFonts.poppins(
                        fontSize: 12.5, fontWeight: FontWeight.w600, color: on ? Colors.white : Lk.ink)),
              ]),
            ),
          );
        },
      ),
    );
  }
}

/// Unique Hero tag for a place shown in a given row.
String placeHeroTag(String prefix, dynamic place) => 'place-$prefix-${place['id']}';

/// Small dot with a soft ring that keeps pulsing (used for "open now").
class PulseDot extends StatefulWidget {
  final Color color;
  final double size;
  final bool ring;
  const PulseDot({super.key, required this.color, this.size = 7, this.ring = false});

  @override
  State<PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<PulseDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return SizedBox(
      width: s * 2.4,
      height: s * 2.4,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => Stack(alignment: Alignment.center, children: [
          Container(
            width: s * (1 + 1.4 * _c.value),
            height: s * (1 + 1.4 * _c.value),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.color.withValues(alpha: 0.45 * (1 - _c.value)),
            ),
          ),
          Container(
            width: s,
            height: s,
            decoration: BoxDecoration(
              color: widget.color,
              shape: BoxShape.circle,
              border: widget.ring ? Border.all(color: Colors.white, width: 1.5) : null,
            ),
          ),
        ]),
      ),
    );
  }
}

/// Big swipeable featured cards: the centre card is full size, neighbours
/// shrink and fade; it moves on by itself every few seconds until touched.
class PlaceFeaturedCarousel extends StatefulWidget {
  final List<dynamic> places;
  final void Function(dynamic place, String heroTag) onOpen;
  final double height;
  final String heroPrefix;
  const PlaceFeaturedCarousel({
    super.key,
    required this.places,
    required this.onOpen,
    this.height = 320,
    this.heroPrefix = 'featured',
  });

  @override
  State<PlaceFeaturedCarousel> createState() => _PlaceFeaturedCarouselState();
}

class _PlaceFeaturedCarouselState extends State<PlaceFeaturedCarousel> {
  late final PageController _pc = PageController(viewportFraction: 0.8);
  double _page = 0;
  bool _touched = false;
  bool _alive = true;

  @override
  void initState() {
    super.initState();
    _pc.addListener(() => setState(() => _page = _pc.page ?? 0));
    _auto();
  }

  Future<void> _auto() async {
    while (_alive) {
      await Future.delayed(const Duration(seconds: 5));
      if (!_alive || !mounted || _touched || !_pc.hasClients || widget.places.length < 2) continue;
      final next = ((_pc.page ?? 0).round() + 1) % widget.places.length;
      _pc.animateToPage(next, duration: const Duration(milliseconds: 700), curve: Curves.easeOutCubic);
    }
  }

  @override
  void dispose() {
    _alive = false;
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.places.length;
    return Column(children: [
      SizedBox(
        height: widget.height,
        child: Listener(
          onPointerDown: (_) => _touched = true,
          child: PageView.builder(
            controller: _pc,
            itemCount: n,
            physics: const BouncingScrollPhysics(),
            itemBuilder: (_, i) {
              final d = (i - _page).abs().clamp(0.0, 1.0);
              final place = widget.places[i];
              final tag = placeHeroTag(widget.heroPrefix, place);
              return Transform.scale(
                scale: 1 - 0.08 * d,
                child: Opacity(
                  opacity: 1 - 0.35 * d,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                    child: PlacePosterCard(
                      place: place,
                      width: double.infinity,
                      height: widget.height - 12,
                      heroTag: tag,
                      onTap: () => widget.onOpen(place, tag),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < n; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: (_page.round() == i) ? 18 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: (_page.round() == i) ? AppColors.primary : AppColors.primary.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
      ]),
    ]);
  }
}

/// Shimmering placeholders shaped like a row of poster cards.
class PlaceCarouselSkeleton extends StatelessWidget {
  final double cardWidth;
  final double cardHeight;
  const PlaceCarouselSkeleton({super.key, this.cardWidth = 180, this.cardHeight = 230});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: cardHeight + 44,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 3,
          separatorBuilder: (_, __) => const SizedBox(width: 14),
          itemBuilder: (_, __) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SkeletonBox(width: 140, height: 18, radius: 9),
            const SizedBox(height: 14),
            SkeletonBox(width: cardWidth, height: cardHeight, radius: 24),
          ]),
        ),
      );
}
