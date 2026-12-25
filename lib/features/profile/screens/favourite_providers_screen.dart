import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/lk_ui.dart';
import '../../../core/widgets/motion.dart';
import '../../../l10n/app_localizations.dart';
import 'provider_profile_screen.dart';

/// Profile → Favourite providers: the providers a customer saved with the
/// heart on their profile, so booking them again is one tap away.
class FavouriteProvidersScreen extends StatefulWidget {
  const FavouriteProvidersScreen({super.key});

  @override
  State<FavouriteProvidersScreen> createState() => _FavouriteProvidersScreenState();
}

class _FavouriteProvidersScreenState extends State<FavouriteProvidersScreen> {
  final ApiService _api = ApiService();
  List<Map<String, dynamic>>? _items; // null = loading
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final items = await _api.getFavouriteProviders();
      if (mounted) setState(() { _items = items; _failed = false; });
    } catch (_) {
      if (mounted) setState(() { _items = const []; _failed = true; });
    }
  }

  Future<void> _remove(Map<String, dynamic> item) async {
    final l10n = AppLocalizations.of(context);
    final before = List<Map<String, dynamic>>.from(_items ?? const []);
    setState(() => _items = before.where((e) => e['provider_id'] != item['provider_id']).toList());
    try {
      await _api.setFavouriteProvider('${item['provider_id']}', false);
      if (mounted) AppToast.success(context, l10n.favRemoved);
    } catch (_) {
      if (!mounted) return;
      setState(() => _items = before);
      AppToast.error(context, l10n.favError);
    }
  }

  Future<void> _openProfile(Map<String, dynamic> item) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProviderProfileScreen(
          providerId: '${item['provider_id']}',
          providerName: '${item['full_name'] ?? ''}',
          providerPic: item['profile_picture_url'] as String?,
        ),
      ),
    );
    _load(); // they may have un-favourited from the profile
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items = _items;
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        title: Text(l10n.favTitle,
            style: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: const Color(0xFFFAFAFA),
        elevation: 0,
        leading: const BackButton(color: Colors.black),
      ),
      body: items == null
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _load,
              child: items.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(32, 80, 32, 40),
                      children: [
                        Center(
                          child: Container(
                            width: 76,
                            height: 76,
                            decoration: const BoxDecoration(color: Lk.blush, shape: BoxShape.circle),
                            child: const Icon(Icons.favorite_border_rounded, size: 36, color: AppColors.primary),
                          ),
                        ).popIn(),
                        const SizedBox(height: 18),
                        Text(_failed ? l10n.favError : l10n.favEmpty,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(fontSize: 14, height: 1.5, color: Colors.grey[700])),
                      ],
                    )
                  : ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) => _tile(items[i], l10n).fadeSlideIn(index: i),
                    ),
            ),
    );
  }

  Widget _tile(Map<String, dynamic> item, AppLocalizations l10n) {
    final name = '${item['full_name'] ?? ''}'.trim();
    final pic = item['profile_picture_url'] as String?;
    return Pressable(
      onTap: () => _openProfile(item),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
        decoration: Lk.card(radius: 20),
        child: Row(children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: Lk.blush,
            backgroundImage: pic != null && pic.isNotEmpty ? CachedNetworkImageProvider(pic) : null,
            child: pic == null || pic.isEmpty
                ? Text(name.isEmpty ? '?' : name[0].toUpperCase(),
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w800, color: AppColors.primary))
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600)),
          ),
          IconButton(
            tooltip: l10n.favRemove,
            onPressed: () => _remove(item),
            icon: const Icon(Icons.favorite_rounded, color: AppColors.primary),
          ),
        ]),
      ),
    );
  }
}
