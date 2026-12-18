import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../features/services/screens/service_booking_detail_screen.dart';
import '../../features/services/screens/skill_swap_screens.dart';
import '../services/api_service.dart';
import 'app_toast.dart';
import '../../l10n/app_localizations.dart';
import '../constants/app_colors.dart';
import 'motion.dart';
import 'service_cover.dart';

/// Small helpers for showing a listing the same way everywhere.
class Listing {
  Listing._();

  static String? image(Map s) {
    final raw = s['image_urls'];
    if (raw is List) {
      for (final i in raw) {
        if (i is String && i.startsWith('http')) return i;
      }
    }
    return null;
  }

  /// Lowest price a customer can pay: cheapest option, else the base price.
  static double? fromPrice(Map s) {
    final opts = s['service_options'];
    if (opts is List && opts.isNotEmpty) {
      final p = opts
          .whereType<Map>()
          .map((o) => double.tryParse('${o['price']}'))
          .whereType<double>()
          .where((v) => v > 0)
          .toList();
      if (p.isNotEmpty) return p.reduce((a, b) => a < b ? a : b);
    }
    return double.tryParse('${s['price']}');
  }

  static bool hasOptions(Map s) => s['service_options'] is List && (s['service_options'] as List).length > 1;

  static String gel(double v) =>
      '${v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2)} ₾';

  static String priceLabel(AppLocalizations l10n, Map s) {
    final p = fromPrice(s);
    if (p == null || p <= 0) return l10n.providerPriceVaries;
    if (hasOptions(s)) return l10n.sdFromPrice(gel(p));
    return s['pricing_type'] == 'hourly' ? '${gel(p)} ${l10n.serviceHourlyRate}' : gel(p);
  }

  /// Only real ratings: a listing nobody reviewed has none (never "1.3 from
  /// nothing").
  static double? rating(Map s) {
    final n = (s['total_reviews'] as num?)?.toInt() ?? 0;
    if (n <= 0) return null;
    final r = (s['average_rating'] as num?)?.toDouble();
    return (r == null || r <= 0) ? null : r;
  }

  static int reviews(Map s) => (s['total_reviews'] as num?)?.toInt() ?? 0;

  static Map? provider(Map s) => s['profiles'] is Map ? s['profiles'] as Map : null;

  static void open(BuildContext context, Map s, {String? heroTag}) {
    final p = provider(s);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ServiceBookingDetailScreen(
          providerId: '${s['provider_id'] ?? p?['id'] ?? ''}',
          serviceId: '${s['id']}',
          serviceTitle: '${s['title'] ?? ''}',
          providerName: '${p?['full_name'] ?? ''}'.isEmpty ? 'Provider' : '${p?['full_name']}',
          providerPic: p?['profile_picture_url']?.toString(),
          heroImageUrl: image(s),
          heroTag: heroTag,
          initialService: Map<String, dynamic>.from(s),
        ),
      ),
    );
  }
}

/// Opens the swap proposal for a listing: what a tap does on swap pages.
/// A listing that isn't open to swaps, or is the viewer's own, opens its
/// page instead.
Future<void> openSwap(BuildContext context, Map s, {String? heroTag}) async {
  if (s['is_skill_swap_available'] != true) {
    Listing.open(context, s, heroTag: heroTag);
    return;
  }
  final p = Listing.provider(s);
  final providerId = '${s['provider_id'] ?? p?['id'] ?? ''}';
  final token = await ApiService().storage.read(key: 'jwt_token');
  if (!context.mounted) return;
  if (ApiService.userIdFromToken(token) == providerId) {
    AppToast.info(context, AppLocalizations.of(context).homeMyServiceBadge);
    return;
  }
  final cat = s['service_categories'] is Map ? s['service_categories'] as Map : null;
  final name = '${p?['full_name'] ?? ''}';
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => SkillSwapBottomSheet(
      initialTargetCategoryId: '${s['category_id'] ?? cat?['id'] ?? ''}',
      initialTargetCategoryName: '${cat?['name'] ?? s['title'] ?? ''}',
      initialTargetCoverImageUrl: Listing.image(s),
      initialTargetServiceId: '${s['id']}',
      initialTargetProviderId: providerId,
      initialTargetProviderName: name.isEmpty ? null : name,
      initialTargetServiceTitle: '${s['title'] ?? ''}',
      initialTargetProviderPic: p?['profile_picture_url']?.toString(),
    ),
  );
}

/// Five stars that can show halves.
class StarRow extends StatelessWidget {
  final double value;
  final double size;
  const StarRow(this.value, {super.key, this.size = 14});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(5, (k) {
          final f = (value - k).clamp(0.0, 1.0);
          return Icon(
            f >= 0.75
                ? Icons.star_rounded
                : f >= 0.25
                    ? Icons.star_half_rounded
                    : Icons.star_outline_rounded,
            size: size,
            color: f >= 0.25 ? Colors.amber : Colors.grey[350],
          );
        }),
      );
}

/// A listing as a tappable card: cover, swap badge, rating, title, provider
/// and price. Used by the Store and provider pages.
class ListingCard extends StatelessWidget {
  final Map service;
  final double width;
  final double imageHeight;
  final bool showProvider;
  final String heroPrefix;

  /// On swap pages a tap opens the swap proposal, not the booking page.
  final bool swapTap;

  const ListingCard({
    super.key,
    required this.service,
    this.width = 220,
    this.imageHeight = 140,
    this.showProvider = true,
    this.heroPrefix = 'listing',
    this.swapTap = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = service;
    final img = Listing.image(s);
    final rating = Listing.rating(s);
    final p = Listing.provider(s);
    final pic = '${p?['profile_picture_url'] ?? ''}';
    final tag = '$heroPrefix-${s['id']}';
    final swap = s['is_skill_swap_available'] == true;

    return Pressable(
      onTap: () => swapTap
          ? openSwap(context, s, heroTag: img == null ? null : tag)
          : Listing.open(context, s, heroTag: img == null ? null : tag),
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
              child: SizedBox(
                height: imageHeight,
                width: double.infinity,
                child: Stack(fit: StackFit.expand, children: [
                  img == null
                      ? ServiceCover(imageUrl: null, categoryName: ServiceCover.categoryOf(s), height: imageHeight)
                      : Hero(tag: tag, child: ServiceCover(imageUrl: img, height: imageHeight)),
                  Positioned(
                    left: 10,
                    top: 10,
                    child: Row(children: [
                      if (rating != null)
                        _pill(
                          Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.star_rounded, size: 13, color: Colors.amber),
                            const SizedBox(width: 3),
                            Text(rating.toStringAsFixed(1),
                                style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w700)),
                            Text(' (${Listing.reviews(s)})',
                                style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey[600])),
                          ]),
                        )
                      else
                        _pill(Text(l10n.sdNew,
                            style: GoogleFonts.poppins(
                                fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary))),
                    ]),
                  ),
                  if (swap)
                    Positioned(
                      right: 10,
                      top: 10,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: const BoxDecoration(color: Color(0xFFE8A020), shape: BoxShape.circle),
                        child: const Icon(Icons.swap_horiz_rounded, size: 15, color: Colors.white),
                      ),
                    ),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  '${s['title'] ?? ''}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w700, height: 1.3),
                ),
                if (showProvider && p != null) ...[
                  const SizedBox(height: 6),
                  Row(children: [
                    CircleAvatar(
                      radius: 9,
                      backgroundColor: const Color(0xFFEDEDF0),
                      backgroundImage: pic.startsWith('http') ? CachedNetworkImageProvider(pic) : null,
                      child: pic.startsWith('http')
                          ? null
                          : const Icon(Icons.person, size: 11, color: Colors.grey),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text('${p['full_name'] ?? ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.grey[700])),
                    ),
                  ]),
                ],
                const SizedBox(height: 6),
                Text(
                  Listing.priceLabel(l10n, s),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                      fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pill(Widget child) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(20),
        ),
        child: child,
      );
}
