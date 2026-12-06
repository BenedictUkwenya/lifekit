import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../utils/category_icons.dart';

/// A listing's cover photo, or, when it has none, a soft gradient cover in
/// its category's colours with the category glyph. Never a grey box or a
/// "400 x 400" placeholder.
class ServiceCover extends StatelessWidget {
  final String? imageUrl;
  final String? categoryName;
  final double? height;
  final double? width;
  final BoxFit fit;

  const ServiceCover({
    super.key,
    required this.imageUrl,
    this.categoryName,
    this.height,
    this.width = double.infinity,
    this.fit = BoxFit.cover,
  });

  /// True for URLs that only render a size label, like via.placeholder.com.
  static bool isPlaceholder(String? url) {
    if (url == null || !url.startsWith('http')) return true;
    final u = url.toLowerCase();
    return u.contains('placeholder.com') ||
        u.contains('placehold.') ||
        u.contains('dummyimage.com') ||
        u.contains('fakeimg.pl');
  }

  /// Category name from a service row, whichever shape the API returned.
  static String? categoryOf(dynamic service) {
    if (service is! Map) return null;
    final c = service['service_categories'];
    if (c is Map && c['name'] != null) return c['name'].toString();
    if (c is List && c.isNotEmpty && c.first is Map) return c.first['name']?.toString();
    return (service['category_name'] ?? service['category'] ?? service['title'])?.toString();
  }

  @override
  Widget build(BuildContext context) {
    final fallback = _Fallback(categoryName: categoryName, height: height, width: width);
    if (isPlaceholder(imageUrl)) return fallback;
    return CachedNetworkImage(
      imageUrl: imageUrl!,
      height: height,
      width: width,
      fit: fit,
      fadeInDuration: const Duration(milliseconds: 250),
      placeholder: (_, __) => fallback,
      errorWidget: (_, __, ___) => fallback,
    );
  }
}

class _Fallback extends StatelessWidget {
  final String? categoryName;
  final double? height;
  final double? width;
  const _Fallback({this.categoryName, this.height, this.width});

  @override
  Widget build(BuildContext context) {
    final colors = CategoryIcons.cover(categoryName);
    return LayoutBuilder(
      builder: (context, box) {
        final h = height ?? (box.maxHeight.isFinite ? box.maxHeight : 120.0);
        return Container(
          height: height,
          width: width,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: colors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          clipBehavior: Clip.hardEdge,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                left: -h * 0.25,
                bottom: -h * 0.35,
                child: _Ring(size: h * 0.95, alpha: 0.18),
              ),
              Positioned(
                right: -h * 0.2,
                top: -h * 0.25,
                child: _Ring(size: h * 0.7, alpha: 0.14),
              ),
              CategoryIcons.glyph(categoryName, size: (h * 0.36).clamp(22.0, 64.0), stroke: 1.5),
            ],
          ),
        );
      },
    );
  }
}

class _Ring extends StatelessWidget {
  final double size;
  final double alpha;
  const _Ring({required this.size, required this.alpha});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: alpha),
        ),
      );
}
