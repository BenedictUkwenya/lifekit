import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/category_icons.dart';
import '../../../core/widgets/app_lottie.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../l10n/app_localizations.dart';
import 'store_screen.dart';

/// Every main category in a searchable list (Home → Services → See all).
/// A category opens the Marketplace filtered to it; a search hit on a
/// suggested service ("Socket repair") opens its main category.
class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final _api = ApiService();
  final _search = TextEditingController();
  Timer? _debounce;

  List<dynamic> _categories = [];
  List<dynamic> _results = [];
  bool _loading = true;
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await _api.getCategories(withServicesOnly: true);
      if (mounted) setState(() => _categories = data);
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  void _onSearch(String q) {
    _debounce?.cancel();
    if (q.trim().isEmpty) {
      setState(() {
        _searching = false;
        _results = [];
      });
      return;
    }
    // Main categories match instantly; the server adds suggested services.
    final local = _categories
        .where((c) => '${c['name']}'.toLowerCase().contains(q.trim().toLowerCase()))
        .toList();
    setState(() {
      _searching = true;
      _results = local;
    });
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      try {
        final remote = await _api.searchCategories(q.trim());
        if (!mounted || _search.text.trim() != q.trim()) return;
        final seen = local.map((c) => '${c['id']}').toSet();
        setState(() => _results = [...local, ...remote.where((c) => seen.add('${c['id']}'))]);
      } catch (_) {}
    });
  }

  void _open(dynamic cat) {
    final id = '${cat['parent_category_id'] ?? cat['id']}';
    Navigator.push(context, MaterialPageRoute(builder: (_) => StoreScreen(initialCategoryId: id)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final list = _searching ? _results : _categories;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        centerTitle: true,
        leading: const BackButton(color: AppColors.textDark),
        title: Text(l10n.catTitle,
            style: GoogleFonts.poppins(color: AppColors.textDark, fontWeight: FontWeight.w700, fontSize: 18)),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
          child: Container(
            decoration: BoxDecoration(color: const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(30)),
            child: TextField(
              controller: _search,
              onChanged: _onSearch,
              textInputAction: TextInputAction.search,
              style: GoogleFonts.poppins(fontSize: 14),
              decoration: InputDecoration(
                hintText: l10n.catSearchHint,
                hintStyle: GoogleFonts.poppins(color: Colors.grey, fontSize: 14),
                prefixIcon: const Icon(Icons.search_rounded, color: Colors.grey),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded, color: Colors.grey, size: 20),
                        onPressed: () {
                          _search.clear();
                          _onSearch('');
                        },
                      ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ),
        Expanded(
          child: _loading
              ? ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: 7,
                  separatorBuilder: (_, _) => const SizedBox(height: 14),
                  itemBuilder: (_, _) => const Shimmer(child: SkeletonBox(height: 72, radius: 16)),
                )
              : list.isEmpty
                  ? ListView(children: [
                      const SizedBox(height: 40),
                      AppLottie(AppAnim.search, size: 150),
                      const SizedBox(height: 8),
                      Center(
                        child: Text(l10n.noResults,
                            style: GoogleFonts.poppins(fontSize: 14, color: AppColors.textGrey)),
                      ),
                    ])
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 14),
                      itemBuilder: (_, i) => _tile(list[i], l10n).cascadeIn(i),
                    ),
        ),
      ]),
    );
  }

  Widget _tile(dynamic cat, AppLocalizations l10n) {
    final parent = cat['parent']?['name'];
    return Pressable(
      onTap: () => _open(cat),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade100),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.035), blurRadius: 8, offset: const Offset(0, 3))],
        ),
        child: Row(children: [
          CategoryIcons.bubble(parent ?? cat['name'], size: 50),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${cat['name']}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15, color: AppColors.textDark)),
              if (parent != null)
                Text(l10n.catInParent('$parent'),
                    style: GoogleFonts.poppins(fontSize: 12, color: AppColors.primary)),
            ]),
          ),
          const Icon(Icons.chevron_right_rounded, color: Colors.grey),
        ]),
      ),
    );
  }
}
