import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/share_text.dart';
import '../../../core/widgets/chunky.dart';
import '../../../core/widgets/lk_ui.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../l10n/app_localizations.dart';
import '../widgets/place_category_art.dart';
import '../widgets/place_widgets.dart';

/// One place. Google places load full details (photo gallery, reviews,
/// weekly hours, amenities); OpenStreetMap places show what the map has.
class PlaceDetailScreen extends StatefulWidget {
  final dynamic place;
  /// Hero tag of the photo the user tapped, so it flies into the gallery.
  final String? heroTag;
  const PlaceDetailScreen({super.key, required this.place, this.heroTag});

  @override
  State<PlaceDetailScreen> createState() => _PlaceDetailScreenState();
}

class _PlaceDetailScreenState extends State<PlaceDetailScreen> {
  late Map<String, dynamic> _place = Map<String, dynamic>.from(widget.place as Map);
  bool _loadingDetails = false;
  final _pager = PageController();
  int _photo = 0;
  bool _allHours = false;
  double _zoom = 1.0;

  bool get _isGoogle => _place['source'] == 'google' && _place['place_id'] != null;

  @override
  void initState() {
    super.initState();
    if (_isGoogle) _loadDetails();
    // Gentle Ken Burns zoom on the photos.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _zoom = 1.08);
    });
  }

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  Future<void> _loadDetails() async {
    setState(() => _loadingDetails = true);
    try {
      final d = await ApiService().getPlaceDetails('${_place['place_id']}');
      if (d != null && mounted) {
        setState(() => _place = {
              ...d,
              if (widget.place['distance_km'] != null) 'distance_km': widget.place['distance_km'],
            });
      }
    } catch (_) {}
    if (mounted) setState(() => _loadingDetails = false);
  }

  String? _str(String key) {
    final v = _place[key];
    if (v == null) return null;
    final s = '$v'.trim();
    return s.isEmpty || s == 'Nearby' || s == 'Detected' ? null : s;
  }

  Future<void> _launch(Uri uri) async {
    HapticFeedback.selectionClick();
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Uri get _directions {
    final lat = _place['latitude'], lng = _place['longitude'];
    final id = _place['place_id'];
    return Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng'
        '${id != null ? '&destination_place_id=$id' : ''}');
  }

  Uri get _mapsPage {
    final u = _str('google_maps_uri');
    if (u != null) return Uri.parse(u);
    return Uri.parse('https://www.google.com/maps/search/?api=1&query=${_place['latitude']},${_place['longitude']}');
  }

  String _amenityLabel(AppLocalizations l10n, String k) => switch (k) {
        'dine_in' => l10n.placesAmDineIn,
        'takeout' => l10n.placesAmTakeout,
        'delivery' => l10n.placesAmDelivery,
        'outdoor_seating' => l10n.placesAmOutdoor,
        'reservations' => l10n.placesAmReservations,
        'vegetarian' => l10n.placesAmVegetarian,
        'breakfast' => l10n.placesAmBreakfast,
        'brunch' => l10n.placesAmBrunch,
        'coffee' => l10n.placesAmCoffee,
        'wine' => l10n.placesAmWine,
        'kids' => l10n.placesAmKids,
        'groups' => l10n.placesAmGroups,
        'dogs' => l10n.placesAmDogs,
        'live_music' => l10n.placesAmLiveMusic,
        'wheelchair' => l10n.placesAmWheelchair,
        'cards' => l10n.placesAmCards,
        'parking' => l10n.placesAmParking,
        _ => k,
      };

  IconData _amenityIcon(String k) => switch (k) {
        'dine_in' => Icons.restaurant_rounded,
        'takeout' => Icons.takeout_dining_rounded,
        'delivery' => Icons.delivery_dining_rounded,
        'outdoor_seating' => Icons.deck_rounded,
        'reservations' => Icons.event_available_rounded,
        'vegetarian' => Icons.eco_rounded,
        'breakfast' || 'brunch' => Icons.egg_alt_rounded,
        'coffee' => Icons.coffee_rounded,
        'wine' => Icons.wine_bar_rounded,
        'kids' => Icons.child_care_rounded,
        'groups' => Icons.groups_rounded,
        'dogs' => Icons.pets_rounded,
        'live_music' => Icons.music_note_rounded,
        'wheelchair' => Icons.accessible_rounded,
        'cards' => Icons.credit_card_rounded,
        'parking' => Icons.local_parking_rounded,
        _ => Icons.check_circle_outline_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = placeCategoryStyle(_place['category']?.toString());
    final images = placeImages(_place);
    final address = _str('full_address') ??
        [_str('address'), _str('city')].whereType<String>().join(', ');
    final phone = _str('phone');
    String? website = _str('website');
    if (website != null && !website.startsWith('http')) website = 'https://$website';
    final summary = _str('summary') ?? _str('description');
    final hoursText = _str('opening_hours');
    final weekly = (_place['weekday_hours'] as List?)?.whereType<String>().toList() ?? const <String>[];
    final amenities = (_place['amenities'] as List?)?.whereType<String>().toList() ??
        (_place['features'] as List?)?.whereType<String>().toList() ??
        const <String>[];
    final reviews = (_place['reviews'] as List?)?.whereType<Map>().toList() ?? const <Map>[];
    final credits = (_place['photo_credits'] as List?)?.whereType<String>().toList() ?? const <String>[];
    final distance = _place['distance_km'] != null ? l10n.placesKmAway('${_place['distance_km']}') : null;
    final rating = placeRating(_place);
    final count = placeReviewCount(_place);
    final todayIdx = DateTime.now().weekday - 1; // Google lists Monday first

    Widget card(Widget child) => Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: Lk.card(radius: 22),
          child: child,
        );

    Widget heading(String t) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(t, style: Lk.title(17)),
        );

    Widget action(IconData icon, String label, VoidCallback onTap, {bool primary = false}) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: primary
                ? ElevatedButton.icon(
                    onPressed: onTap,
                    style: chunky(ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    )),
                    icon: Icon(icon, size: 18),
                    label: Text(label, style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 12.5)),
                  )
                : OutlinedButton.icon(
                    onPressed: onTap,
                    style: chunky(OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      backgroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      side: BorderSide(color: AppColors.primary.withValues(alpha: 0.3)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    )),
                    icon: Icon(icon, size: 18),
                    label: Text(label, style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 12.5)),
                  ),
          ),
        );

    Widget infoRow(IconData icon, String value, {VoidCallback? onTap}) => InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: style.color.withValues(alpha: 0.1), shape: BoxShape.circle),
                child: Icon(icon, size: 17, color: style.color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(value,
                    style: GoogleFonts.poppins(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: onTap != null ? AppColors.primary : Lk.ink)),
              ),
              if (onTap != null) const Icon(Icons.chevron_right_rounded, color: Colors.grey),
            ]),
          ),
        );

    final sections = <Widget>[
      // ── Title block ──
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(style.icon, size: 15, color: style.color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
                [_place['type_label'] ?? _place['category'], priceSigns(_place), distance]
                    .where((s) => s != null && '$s'.isNotEmpty)
                    .join('  ·  '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600, color: style.color)),
          ),
        ]),
        const SizedBox(height: 6),
        Text('${_place['name'] ?? ''}',
            style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.w800, height: 1.2, color: Lk.ink)),
        if (rating != null || _place['open_now'] is bool) ...[
          const SizedBox(height: 10),
          Row(children: [
            if (rating != null) ...[
              for (var i = 1; i <= 5; i++)
                Icon(
                  rating >= i - 0.25
                      ? Icons.star_rounded
                      : rating >= i - 0.75
                          ? Icons.star_half_rounded
                          : Icons.star_outline_rounded,
                  size: 19,
                  color: const Color(0xFFF5A623),
                ),
              const SizedBox(width: 6),
              Text(rating.toStringAsFixed(1),
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 14, color: Lk.ink)),
              if (count != null) ...[
                const SizedBox(width: 4),
                Text('· ${l10n.placesReviewsCount(compactCount(count))}',
                    style: GoogleFonts.poppins(fontSize: 12.5, color: Lk.muted)),
              ],
              const SizedBox(width: 14),
            ],
            PlaceOpenBadge(place: _place),
          ]),
        ],
      ]),
      // ── Actions ──
      Row(children: [
        action(Icons.directions_rounded, l10n.placesDirections, () => _launch(_directions), primary: true),
        if (phone != null)
          action(Icons.call_rounded, l10n.placesCall,
              () => _launch(Uri.parse('tel:${phone.split(RegExp(r'[;,]')).first.replaceAll(' ', '')}'))),
        if (website != null) action(Icons.language_rounded, l10n.placesWebsite, () => _launch(Uri.parse(website!))),
      ]),
      if (summary != null)
        card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          heading(l10n.placesAbout),
          Text(summary, style: GoogleFonts.poppins(fontSize: 13.5, height: 1.55, color: const Color(0xFF3A3A3A))),
        ])),
      if (address.isNotEmpty || phone != null || website != null)
        card(Column(children: [
          if (address.isNotEmpty) infoRow(Icons.location_on_rounded, address, onTap: () => _launch(_mapsPage)),
          if (phone != null)
            infoRow(Icons.call_rounded, phone,
                onTap: () => _launch(Uri.parse('tel:${phone.split(RegExp(r'[;,]')).first.replaceAll(' ', '')}'))),
          if (website != null)
            infoRow(Icons.language_rounded, Uri.parse(website).host.replaceFirst('www.', ''),
                onTap: () => _launch(Uri.parse(website!))),
        ])),
      if (weekly.length == 7)
        card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          heading(l10n.placesOpeningHours),
          for (final (i, line) in weekly.indexed)
            if (_allHours || i == todayIdx)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Text(i == todayIdx && !_allHours ? '${l10n.placesToday} — ${line.split(': ').skip(1).join(': ')}' : line,
                    style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: i == todayIdx ? FontWeight.w700 : FontWeight.w400,
                        color: i == todayIdx ? Lk.ink : Lk.muted)),
              ),
          GestureDetector(
            onTap: () => setState(() => _allHours = !_allHours),
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Icon(_allHours ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: AppColors.primary),
            ),
          ),
        ]))
      else if (hoursText != null)
        card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          heading(l10n.placesOpeningHours),
          Text(hoursText, style: GoogleFonts.poppins(fontSize: 13, color: Lk.muted)),
        ])),
      if (amenities.isNotEmpty)
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          heading(l10n.placesAmenities),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final a in amenities)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: Lk.shadow(0.6),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(_amenityIcon(a), size: 15, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Text(_isGoogle ? _amenityLabel(l10n, a) : a, style: GoogleFonts.poppins(fontSize: 12, color: Lk.ink)),
                ]),
              ),
          ]),
        ]),
      if (reviews.isNotEmpty)
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          heading(l10n.placesReviews),
          for (final r in reviews)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: Lk.blush,
                    backgroundImage: r['author_photo'] != null ? CachedNetworkImageProvider('${r['author_photo']}') : null,
                    child: r['author_photo'] == null
                        ? Text('${r['author'] ?? '?'}'.characters.first.toUpperCase(),
                            style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.primary))
                        : null,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${r['author'] ?? ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Lk.ink)),
                      Row(children: [
                        for (var i = 1; i <= 5; i++)
                          Icon(Icons.star_rounded,
                              size: 13,
                              color: ((r['rating'] as num?) ?? 0) >= i ? const Color(0xFFF5A623) : const Color(0xFFE3E3E3)),
                        if (r['when'] != null) ...[
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text('${r['when']}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(fontSize: 11, color: Lk.muted)),
                          ),
                        ],
                      ]),
                    ]),
                  ),
                ]),
                const SizedBox(height: 10),
                _ExpandableText('${r['text']}'),
              ])),
            ),
        ]),
      if (_loadingDetails && reviews.isEmpty) const SkeletonBox(height: 140, radius: 22),
      // ── Credits ──
      Column(children: [
        TextButton.icon(
          onPressed: () => _launch(_mapsPage),
          icon: const Icon(Icons.map_rounded, size: 18),
          label: Text(l10n.placesOpenInMaps, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
        ),
        Text(
          _isGoogle
              ? [l10n.placesGoogleCredit, if (credits.isNotEmpty) l10n.placesPhotoBy(credits.take(3).join(', '))].join('\n')
              : l10n.placesDataCredit,
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey[500], height: 1.5),
        ),
      ]),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF7F5F6),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            stretch: true,
            expandedHeight: images.isNotEmpty ? 340 : 220,
            backgroundColor: Colors.white,
            foregroundColor: Lk.ink,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: CircleAvatar(
                backgroundColor: Colors.white,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded, color: Lk.ink, size: 20),
                  onPressed: () => Navigator.maybePop(context),
                ),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: CircleAvatar(
                  backgroundColor: Colors.white,
                  child: Builder(
                    builder: (btn) => IconButton(
                      tooltip: l10n.placesShare,
                      icon: const Icon(Icons.ios_share_rounded, color: Lk.ink, size: 19),
                      onPressed: () => shareText(btn,
                          '${_place['name']}${address.isNotEmpty ? '\n$address' : ''}\n$_mapsPage'),
                    ),
                  ),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              stretchModes: const [StretchMode.zoomBackground],
              background: images.isEmpty
                  ? PlaceCategoryArt(style: style, height: 260)
                  : Stack(fit: StackFit.expand, children: [
                      AnimatedScale(
                        scale: _zoom,
                        duration: const Duration(seconds: 12),
                        curve: Curves.easeOut,
                        child: PageView.builder(
                        controller: _pager,
                        itemCount: images.length,
                        onPageChanged: (i) => setState(() => _photo = i),
                        itemBuilder: (_, i) => i == 0 && widget.heroTag != null
                            ? Hero(tag: widget.heroTag!, child: PlacePhoto(place: _place, height: 340, index: i))
                            : PlacePhoto(place: _place, height: 340, index: i),
                      ),
                      ),
                      if (images.length > 1)
                        Positioned(
                          bottom: 14,
                          left: 0,
                          right: 0,
                          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                            for (var i = 0; i < images.length; i++)
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                margin: const EdgeInsets.symmetric(horizontal: 3),
                                width: i == _photo ? 18 : 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: i == _photo ? Colors.white : Colors.white60,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                          ]),
                        ),
                    ]),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
            sliver: SliverList.separated(
              itemCount: sections.length,
              separatorBuilder: (_, __) => const SizedBox(height: 18),
              itemBuilder: (_, i) => sections[i].fadeSlideIn(index: i),
            ),
          ),
        ],
      ),
    );
  }
}

/// Review text that opens fully on tap.
class _ExpandableText extends StatefulWidget {
  final String text;
  const _ExpandableText(this.text);

  @override
  State<_ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<_ExpandableText> {
  bool _open = false;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => setState(() => _open = !_open),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 220),
          alignment: Alignment.topCenter,
          child: Text(widget.text,
              maxLines: _open ? null : 4,
              overflow: _open ? TextOverflow.visible : TextOverflow.ellipsis,
              style: GoogleFonts.poppins(fontSize: 13, height: 1.5, color: const Color(0xFF3A3A3A))),
        ),
      );
}
