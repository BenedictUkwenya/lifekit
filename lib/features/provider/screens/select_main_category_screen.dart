import 'package:flutter/material.dart';
import 'package:lifekit_frontend/core/widgets/motion.dart';
import 'package:lifekit_frontend/core/widgets/chunky.dart';
import '../../../core/widgets/lifekit_loader.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/utils/error_handler.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/services/api_service.dart';
import '../../../core/constants/app_colors.dart';
import 'select_sub_category_screen.dart';
import '../../../core/utils/category_icons.dart';

class SelectMainCategoryScreen extends StatefulWidget {
  final String? initialQuery;
  const SelectMainCategoryScreen({super.key, this.initialQuery});

  @override
  State<SelectMainCategoryScreen> createState() =>
      _SelectMainCategoryScreenState();
}

class _SelectMainCategoryScreenState extends State<SelectMainCategoryScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();

  List<dynamic> mainCategories = []; // Default list
  List<dynamic> searchResults = []; // Search results
  bool isLoading = true;
  bool isSearching = false;

  @override
  void initState() {
    super.initState();
    _fetchMainCategories();
    if (widget.initialQuery != null && widget.initialQuery!.isNotEmpty) {
      _searchController.text = widget.initialQuery!;
      // Run search after categories load
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _onSearchChanged(widget.initialQuery!);
      });
    }
  }

  Future<void> _fetchMainCategories() async {
    try {
      final data = await _apiService.getCategories();
      if (mounted) {
        setState(() {
          mainCategories = data;
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
      print(e);
    }
  }

  // --- SEARCH LOGIC ---
  void _onSearchChanged(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        isSearching = false;
        searchResults = [];
      });
      return;
    }

    setState(() => isSearching = true);

    try {
      final results = await _apiService.searchCategories(query);
      if (mounted) {
        setState(() => searchResults = results);
      }
    } catch (e) {
      print("Search Error: $e");
    }
  }

  // --- NAVIGATION LOGIC ---
  Future<void> _handleCategorySelection(dynamic cat) async {
    String parentId;
    String parentName;

    // Check if the selected item is a Sub-Category (has a parent)
    if (cat['parent_category_id'] != null && cat['parent'] != null) {
      // It's a sub-category (e.g. Socket Repair)
      // We navigate to the Parent (Electrical) so the provider can see all options
      parentId = cat['parent_category_id'];
      parentName = cat['parent']['name'];

      AppToast.info(context, AppLocalizations.of(context).msgFoundInParent(parentName));
    } else {
      // It's a Main Category
      parentId = cat['id'];
      parentName = cat['name'];
    }

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            SelectSubCategoryScreen(parentId: parentId, parentName: parentName),
      ),
    );

    if (!mounted) return;
    if (result is Map && result['plan_limit'] == true) {
      Navigator.pop(context, result);
    }
  }

  // --- HELPER: Get Image for Category ---
  // --- HELPER: Get Background Color ---
  // --- NEW: REQUEST CATEGORY SHEET LOGIC ---
  // --- NEW: REQUEST CATEGORY SHEET LOGIC ---
  void _showRequestCategorySheet() {
    final TextEditingController nameCtrl = TextEditingController();
    final TextEditingController descCtrl = TextEditingController();
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // Needed for keyboard spacing
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Container(
          // 1. We ONLY put the viewInsets.bottom here to push the sheet above the keyboard
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          // 2. Added SingleChildScrollView here to fix the overflow!
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(
              24,
            ), // Moved the standard padding here
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context).txRequestACategory,
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "Can't find your exact service? Let us know and our team will add it.",
                  style: GoogleFonts.poppins(color: Colors.grey, fontSize: 12),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    hintText: "Category Name (e.g. Dog Walking)",
                    filled: true,
                    fillColor: Colors.grey[100],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: "Brief description of the service...",
                    filled: true,
                    fillColor: Colors.grey[100],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: chunky(ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    )),
                    onPressed: isSubmitting
                        ? null
                        : () async {
                            if (nameCtrl.text.trim().isEmpty) return;
                            setSheetState(() => isSubmitting = true);
                            try {
                              await _apiService.requestNewCategory(
                                nameCtrl.text.trim(),
                                descCtrl.text.trim(),
                              );
                              if (context.mounted) {
                                Navigator.pop(context);
                                if (!context.mounted) return;
                                AppToast.success(context, AppLocalizations.of(context).msgRequestSent);
                              }
                            } catch (e) {
                              setSheetState(() => isSubmitting = false);
                              if (!context.mounted) return;
                              AppToast.info(context, appErrorMessage(context, e));
                            }
                          },
                    child: isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            AppLocalizations.of(context).txSubmitRequest,
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        centerTitle: true,
        leading: const BackButton(color: Colors.black),
        title: Text(
          AppLocalizations.of(context).txChooseCategory,
          style: GoogleFonts.poppins(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Column(
        children: [
          // 1. SEARCH BAR
          Padding(
            padding: const EdgeInsets.all(20),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF5F5F5),
                borderRadius: BorderRadius.circular(30),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText: "Search e.g. Socket, Cleaning...",
                  hintStyle: GoogleFonts.poppins(color: Colors.grey),
                  prefixIcon: const Icon(Icons.search, color: Colors.grey),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),

          // 2. LIST
          Expanded(
            child: isLoading
                ? const Center(child: LifeKitLoader(showSlowHint: false))
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: isSearching
                        ? searchResults.length
                        : mainCategories.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 16),
                    itemBuilder: (context, index) => Builder(builder: (context) {
                      final cat = isSearching
                          ? searchResults[index]
                          : mainCategories[index];
                      return _buildCategoryTile(cat);
                    }).cascadeIn(index),
                  ),
          ),

          // 3. NEW: "CAN'T FIND IT?" BUTTON
          if (!isLoading)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: InkWell(
                onTap: _showRequestCategorySheet,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.help_outline,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "Can't find your service? Request it.",
                      style: GoogleFonts.poppins(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCategoryTile(dynamic cat) {
    // If searching, show Parent Name for context (e.g. "Socket Repair (Electrical)")
    String displayName = cat['name'];
    String? subtitle;

    // Logic to show parent name if this is a subcategory result from search
    if (cat['parent'] != null) {
      subtitle = "in ${cat['parent']['name']}";
    }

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
          displayName,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15),
        ),
        subtitle: subtitle != null
            ? Text(
                subtitle,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: AppColors.primary,
                ),
              )
            : null,
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: () => _handleCategorySelection(cat),
      ),
    );
  }
}
