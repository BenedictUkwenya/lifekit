import 'package:lifekit_frontend/core/widgets/skeleton.dart';
import 'package:lifekit_frontend/core/widgets/motion.dart';
import 'package:flutter/material.dart';
import '../../../core/services/app_cache.dart';
import '../../../core/constants/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/services/api_service.dart';
import 'category_items_screen.dart';
import '../../../core/utils/category_icons.dart';

class AllCategoriesScreen extends StatefulWidget {
  const AllCategoriesScreen({super.key});

  @override
  State<AllCategoriesScreen> createState() => _AllCategoriesScreenState();
}

class _AllCategoriesScreenState extends State<AllCategoriesScreen> {
  final ApiService _apiService = ApiService();

  List<dynamic> categories = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchCategories();
  }

  Future<void> _fetchCategories() async {
    try {
      final data = await _apiService.getCategories(withServicesOnly: true);
      if (mounted) {
        setState(() {
          categories = data;
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _openCategory(dynamic category) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CategoryItemsScreen(
          categoryId: category['id'],
          categoryName: category['name'],
        ),
      ),
    );
  }

  Widget _buildCategoryTile(dynamic cat) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(10),
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: CategoryIcons.background(cat['name']),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            CategoryIcons.icon(cat['name']),
            color: CategoryIcons.tint(cat['name']),
            size: 26,
          ),
        ),
        title: Text(
          cat['name'],
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15),
        ),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: () => _openCategory(cat),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAFAFA),
        elevation: 0,
        centerTitle: true,
        leading: const BackButton(color: Colors.black),
        title: Text(
          AppLocalizations.of(context).txAllCategories,
          style: GoogleFonts.poppins(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
      body: isLoading
          ? const SkeletonList()
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () {
                AppCache.instance.invalidatePrefix('categories_');
                return _fetchCategories();
              },
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                itemCount: categories.length,
                separatorBuilder: (_, __) => const SizedBox(height: 16),
                itemBuilder: (context, index) =>
                    _buildCategoryTile(categories[index]).cascadeIn(index),
              ),
            ),
    );
  }
}
