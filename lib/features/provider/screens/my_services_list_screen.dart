import 'package:flutter/material.dart';
import 'package:lifekit_frontend/core/widgets/chunky.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/utils/error_handler.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/store_rules.dart';
import '../../../core/widgets/motion.dart';
import 'select_main_category_screen.dart';
import '../start_listing.dart';
import 'edit_service_screen.dart';
import 'subscription_plans_screen.dart';
import '../../wallet/screens/add_money_screen.dart';
import 'package:lifekit_frontend/core/services/app_cache.dart';

// PREMIUM POLISHED VERSION
// Features: Enhanced design, better image handling, modern cards

class MyServicesListScreen extends StatefulWidget {
  const MyServicesListScreen({super.key});

  @override
  State<MyServicesListScreen> createState() => _MyServicesListScreenState();
}

class _MyServicesListScreenState extends State<MyServicesListScreen> {
  final ApiService _apiService = ApiService();
  List<dynamic> myServices = [];
  bool isLoading = true;
  bool _isOpeningCreateFlow = false;
  List<dynamic> aiSuggestions = [];
  List<dynamic> _mainCategories = [];
  bool isAiLoading = false;
  /// Plan limits from the backend: {limit, live, hidden_by_plan, ...}.
  Map<String, dynamic> _limits = const {};

  @override
  void initState() {
    super.initState();
    _fetchMyServices();
  }

  Future<void> _fetchMyServices() async {
    try {
      final data = await _apiService.getMyServices();
      final limits = await _apiService.getMyServiceLimits();
      if (mounted) {
        setState(() {
          myServices = data;
          _limits = limits;
          isLoading = false;
        });
        if (data.isEmpty) _fetchAiSuggestions();
      }
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _fetchAiSuggestions() async {
    if (!mounted) return;
    setState(() => isAiLoading = true);
    try {
      final results = await Future.wait([
        _apiService.getAiOpportunities(),
        _apiService.getCategories(),
      ]);
      if (mounted) {
        setState(() {
          aiSuggestions =
              ((results[0] as Map)['opportunities'] as List<dynamic>?) ?? [];
          _mainCategories = results[1] as List<dynamic>;
          isAiLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => isAiLoading = false);
    }
  }

  /// Tries to find the best-matching main category for an AI suggestion.
  /// Strategy: exact name → fuzzy name → searchCategories(categoryName) →
  /// searchCategories(title) → null (fallback to main screen).
  Future<dynamic> _findCategory(String categoryName, String title) async {
    // 1. Exact match from cached categories
    if (categoryName.isNotEmpty) {
      final exact = _mainCategories.cast<dynamic?>().firstWhere(
        (c) =>
            (c?['name']?.toString() ?? '').toLowerCase() ==
            categoryName.toLowerCase(),
        orElse: () => null,
      );
      if (exact != null) return exact;

      // 2. Partial match (AI name contains our name or vice versa)
      final partial = _mainCategories.cast<dynamic?>().firstWhere((c) {
        final n = (c?['name']?.toString() ?? '').toLowerCase();
        return n.contains(categoryName.toLowerCase()) ||
            categoryName.toLowerCase().contains(n);
      }, orElse: () => null);
      if (partial != null) return partial;
    }

    // 3. Use searchCategories API with category name
    for (final query in [categoryName, title]) {
      if (query.isEmpty) continue;
      try {
        final results = await _apiService.searchCategories(query);
        // Find the first result that is a main category (no parent)
        final mainCat = (results as List<dynamic>).cast<dynamic?>().firstWhere(
          (c) => c?['parent_category_id'] == null,
          orElse: () => null,
        );
        if (mainCat != null) return mainCat;
        // Or use a sub-category's parent
        final subCat = (results as List<dynamic>).cast<dynamic?>().firstWhere(
          (c) => c?['parent_category_id'] != null,
          orElse: () => null,
        );
        if (subCat != null) {
          // Return a synthetic main category from the sub's parent info
          return {
            'id': subCat['parent_category_id'],
            'name': subCat['parent']?['name'] ?? query,
          };
        }
      } catch (_) {}
    }
    return null;
  }

  Future<void> _openCreateFromSuggestion(dynamic opp) async {
    final title = opp['title']?.toString() ?? '';
    final categoryName = opp['category']?.toString() ?? '';
    final reason = opp['reason']?.toString() ?? '';
    // Parse a numeric price from the suggested_price string (e.g. "$20 - $40 per hour" → 20)
    final rawPrice = opp['suggested_price']?.toString() ?? '';
    final priceMatch = RegExp(r'\d+').firstMatch(rawPrice);
    final parsedPrice = priceMatch != null
        ? int.tryParse(priceMatch.group(0)!)
        : null;

    final prefill = <String, dynamic>{
      if (title.isNotEmpty) 'title': title,
      if (reason.isNotEmpty) 'description': reason,
      if (parsedPrice != null) 'price': parsedPrice,
    };

    setState(() => _isOpeningCreateFlow = true);
    final matched = await _findCategory(categoryName, title);
    if (!mounted) return;
    setState(() => _isOpeningCreateFlow = false);

    dynamic result;
    if (matched != null) {
      result = await startListing(
        context,
        categoryId: (matched['parent_category_id'] ?? matched['id']).toString(),
        prefill: prefill,
      );
    } else {
      // Fallback: open main category screen pre-searched
      result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SelectMainCategoryScreen(
            initialQuery: categoryName.isNotEmpty ? categoryName : title,
          ),
        ),
      );
    }
    if (mounted && result == true) _fetchMyServices();
  }

  String _getSafeImage(dynamic service) {
    if (service['image_urls'] != null &&
        service['image_urls'] is List &&
        (service['image_urls'] as List).isNotEmpty) {
      var first = (service['image_urls'] as List)[0];
      if (first is String && first.startsWith('http')) return first;
      if (first is List && first.isNotEmpty) {
        var nested = first[0];
        if (nested is String && nested.startsWith('http')) return nested;
      }
    }
    return ""; // Return empty to trigger placeholder
  }

  Future<void> _confirmDeleteService(dynamic service) async {
    final serviceId = service['id']?.toString();
    if (serviceId == null || serviceId.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          AppLocalizations.of(context).txDeleteService,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
        ),
        content: Text(
          AppLocalizations.of(context).txThisWillFreeUpASlot,
          style: GoogleFonts.poppins(height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              AppLocalizations.of(context).cancel,
              style: GoogleFonts.poppins(color: Colors.grey.shade700),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: chunky(ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            )),
            child: Text(
              AppLocalizations.of(context).delete,
              style: GoogleFonts.poppins(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _apiService.deleteService(serviceId);
      if (mounted) {
        AppToast.info(context, AppLocalizations.of(context).msgServiceDeleted);
        _fetchMyServices();
      }
    } catch (e) {
      if (mounted) {
        AppToast.error(context, appErrorMessage(context, e));
      }
    }
  }

  Future<void> _openCreateServiceFlow() async {
    if (_isOpeningCreateFlow) return;
    setState(() => _isOpeningCreateFlow = true);
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SelectMainCategoryScreen()),
    );
    if (!mounted) return;
    setState(() => _isOpeningCreateFlow = false);

    if (result == true) {
      _fetchMyServices();
      return;
    }

    if (result is Map && result['plan_limit'] == true) {
      await _showPlanLimitDialog(message: result['message']?.toString());
    }
  }

  Future<void> _showPlanLimitDialog({String? message}) async {
    // iOS: no upgrade prompts until Apple In-App Purchase exists (see StoreRules).
    if (!StoreRules.showUpgrades) {
      AppToast.info(context, AppLocalizations.of(context).planLimitReached);
      return;
    }
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          AppLocalizations.of(context).planLimitReached,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
        ),
        // Localized copy; the server's message is English-only.
        content: Text(
          AppLocalizations.of(context).planLimitBody,
          style: GoogleFonts.poppins(height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              AppLocalizations.of(context).txLater,
              style: GoogleFonts.poppins(color: Colors.grey.shade700),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const SubscriptionPlansScreen(),
                ),
              );
            },
            style: chunky(ElevatedButton.styleFrom(backgroundColor: AppColors.primary)),
            child: Text(
              AppLocalizations.of(context).txViewPlans,
              style: GoogleFonts.poppins(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddMoneyPrompt() async {
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          AppLocalizations.of(context).subscriptionInsufficientFundsTitle,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
        ),
        content: Text(
          AppLocalizations.of(context).txYouNeedMoreWalletBalanceTo,
          style: GoogleFonts.poppins(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              AppLocalizations.of(context).cancel,
              style: GoogleFonts.poppins(color: Colors.grey.shade700),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddMoneyScreen()),
              );
            },
            style: chunky(ElevatedButton.styleFrom(backgroundColor: AppColors.primary)),
            child: Text(
              AppLocalizations.of(context).addMoney,
              style: GoogleFonts.poppins(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showBoostSheet(dynamic service) async {
    if (!StoreRules.showUpgrades) return;
    final serviceId = service['id']?.toString();
    if (serviceId == null || serviceId.isEmpty) return;

    String? selectedDuration;
    bool isSubmitting = false;
    final options = [
      {"duration": "24h", "price": "\$2.99"},
      {"duration": "3d", "price": "\$6.99"},
      {"duration": "7d", "price": "\$14.99"},
    ];

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 48,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                AppLocalizations.of(context).txBoostServiceVisibility,
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                AppLocalizations.of(context).txChooseABoostDurationToRank,
                style: GoogleFonts.poppins(color: Colors.black54, fontSize: 13),
              ),
              const SizedBox(height: 16),
              ...options.map(
                (option) => RadioListTile<String>(
                  value: option["duration"]!,
                  groupValue: selectedDuration,
                  activeColor: AppColors.primary,
                  onChanged: isSubmitting
                      ? null
                      : (value) {
                          setSheetState(() => selectedDuration = value);
                        },
                  title: Text(
                    option["duration"]!,
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    option["price"]!,
                    style: GoogleFonts.poppins(color: AppColors.primary),
                  ),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: (selectedDuration == null || isSubmitting)
                      ? null
                      : () async {
                          setSheetState(() => isSubmitting = true);
                          try {
                            await _apiService.buyBoost(
                              targetId: serviceId,
                              boostDuration: selectedDuration!,
                            );
                            if (!context.mounted) return;
                            Navigator.pop(context);
                            if (!context.mounted) return;
                            AppToast.success(context, AppLocalizations.of(context).msgBoostActivated);
                            _fetchMyServices();
                          } catch (e) {
                            if (e is ApiException && e.statusCode == 402) {
                              if (!context.mounted) return;
                              if (mounted) Navigator.pop(context);
                              if (mounted) await _showAddMoneyPrompt();
                            } else {
                              setSheetState(() => isSubmitting = false);
                              if (context.mounted) {
                                AppToast.error(context, appErrorMessage(context, e));
                              }
                            }
                          }
                        },
                  style: chunky(ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  )),
                  child: isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          AppLocalizations.of(context).txBuyBoost,
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        shadowColor: Colors.black.withOpacity(0.05),
        surfaceTintColor: Colors.white,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Colors.black87,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          AppLocalizations.of(context).txMyServices,
          style: GoogleFonts.poppins(
            color: Colors.black87,
            fontWeight: FontWeight.w600,
            fontSize: 17,
            letterSpacing: -0.3,
          ),
        ),
      ),
      body: isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(
                    color: AppColors.primary,
                    strokeWidth: 3,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppLocalizations.of(context).txLoadingYourServices,
                    style: GoogleFonts.poppins(
                      color: Colors.black54,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () {
        AppCache.instance.clear(); // a pull means fresh data
        return _fetchMyServices();
      },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Create Service Banner
                    _buildCreateServiceBanner(),

                    const SizedBox(height: 28),

                    // Services Header
                    if (myServices.isNotEmpty) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            AppLocalizations.of(context).txYourServices,
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              AppLocalizations.of(context).servicesCount(myServices.length),
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],

                    if (_pausedByPlan > 0) ...[
                      _buildPlanPausedBanner(),
                      const SizedBox(height: 16),
                    ],

                    // Services List or Empty State
                    if (myServices.isEmpty)
                      _buildAiEmptyState()
                    else
                      ...myServices.map(
                        (service) => _buildServiceItem(service),
                      ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildCreateServiceBanner() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary.withOpacity(0.05), Colors.white],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withOpacity(0.1), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.add_business_rounded,
              size: 48,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            AppLocalizations.of(context).txExpandYourReach,
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppLocalizations.of(context).txCreateNewServicesToShowcaseYour,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: Colors.black54,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _isOpeningCreateFlow ? null : _openCreateServiceFlow,
              style: chunky(ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shadowColor: AppColors.primary.withOpacity(0.3),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              )),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_isOpeningCreateFlow) ...[
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      AppLocalizations.of(context).txOpening,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                  ] else ...[
                    const Icon(Icons.add_circle_outline, size: 20),
                    const SizedBox(width: 10),
                    Text(
                      AppLocalizations.of(context).txCreateNewService,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAiEmptyState() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Hero header
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF2B0B14), Color(0xFF6B1F33)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Color(0xFF6B1F33),
                blurRadius: 20,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text('\u2728', style: TextStyle(fontSize: 20)),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    AppLocalizations.of(context).txAiPoweredSuggestions,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white70,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                AppLocalizations.of(context).txPostYourFirstServiceStartEarning,
                style: GoogleFonts.poppins(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppLocalizations.of(context).hcInDemand,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: Colors.white60,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        if (isAiLoading)
          _buildAiLoadingState()
        else if (aiSuggestions.isEmpty)
          _buildNoSuggestionsState()
        else
          ...aiSuggestions.asMap().entries.map(
            (e) => _buildSuggestionCard(e.value, e.key),
          ),
      ],
    );
  }

  Widget _buildAiLoadingState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withOpacity(0.15)),
      ),
      child: Column(
        children: [
          const SizedBox(
            width: 40,
            height: 40,
            child: CircularProgressIndicator(
              color: AppColors.primary,
              strokeWidth: 3,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            AppLocalizations.of(context).txAiIsAnalysingYourProfile,
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            AppLocalizations.of(context).txFindingTheBestOpportunitiesForYou,
            style: GoogleFonts.poppins(fontSize: 12, color: Colors.black45),
          ),
        ],
      ),
    );
  }

  Widget _buildNoSuggestionsState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          const Icon(Icons.search_off_rounded, size: 40, color: Colors.grey),
          const SizedBox(height: 12),
          Text(
            AppLocalizations.of(context).txNoAiSuggestionsRightNow,
            style: GoogleFonts.poppins(fontSize: 14, color: Colors.black54),
          ),
          const SizedBox(height: 4),
          Text(
            AppLocalizations.of(context).txTryUpdatingYourProfileBioAnd,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(fontSize: 12, color: Colors.black38),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestionCard(dynamic opp, int index) {
    final title = opp['title']?.toString() ?? 'Untitled';
    final reason = opp['reason']?.toString() ?? '';
    final price = opp['suggested_price']?.toString() ?? '';
    final isHigh =
        (opp['demand_level']?.toString() ?? '').toLowerCase() == 'high';
    final categoryName = opp['category']?.toString() ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isHigh
              ? AppColors.primary.withOpacity(0.25)
              : Colors.grey.shade200,
        ),
        boxShadow: [
          BoxShadow(
            color: isHigh
                ? AppColors.primary.withOpacity(0.07)
                : Colors.black.withOpacity(0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top accent stripe
          Container(
            height: 4,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isHigh
                    ? [AppColors.primary, AppColors.primaryBright]
                    : [Colors.grey.shade300, Colors.grey.shade200],
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(18),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isHigh
                            ? AppColors.primary.withOpacity(0.1)
                            : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        isHigh ? '\uD83D\uDD25 High' : '\uD83D\uDCC8 Medium',
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isHigh
                              ? AppColors.primary
                              : Colors.grey.shade600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  reason,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: Colors.black54,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.sell_outlined,
                              size: 13,
                              color: Color(0xFF059669),
                            ),
                            Flexible(
                              child: Text(
                                price,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF059669),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 36,
                      child: ElevatedButton(
                        onPressed: _isOpeningCreateFlow
                            ? null
                            : () => _openCreateFromSuggestion(opp),
                        style: chunky(ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        )),
                        child: Text(
                          AppLocalizations.of(context).txCreateService,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  int get _pausedByPlan => (_limits['hidden_by_plan'] as num?)?.toInt() ?? 0;
  int? get _planLimit => (_limits['limit'] as num?)?.toInt();

  /// "N listings are paused" after a downgrade: nothing is lost, and the
  /// Helper picks which stay live (or upgrades).
  Widget _buildPlanPausedBanner() {
    final l10n = AppLocalizations.of(context);
    final limit = _planLimit ?? 1;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7E6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF5C26B)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.pause_circle_rounded, color: Color(0xFFB7791F), size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.planPausedTitle(_pausedByPlan),
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF7A5200),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l10n.planPausedBody(limit),
            style: GoogleFonts.poppins(fontSize: 12.5, height: 1.45, color: const Color(0xFF7A5200)),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Pressable(
                  key: const Key('plan_choose_live'),
                  onTap: _openChooseLive,
                  child: Container(
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      l10n.planPausedChoose,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
              if (StoreRules.showPlans) ...[
                const SizedBox(width: 8),
                Pressable(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SubscriptionPlansScreen(initialSide: PlanSide.helper),
                    ),
                  ),
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      l10n.proSwitchSeePlans,
                      style: GoogleFonts.poppins(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  /// Pick up to [limit] listings to keep live; the others stay saved but hidden.
  Future<void> _openChooseLive() async {
    final l10n = AppLocalizations.of(context);
    final limit = _planLimit ?? 1;
    final candidates = myServices.where((s) {
      final st = s['status'];
      return st == 'active' || (st == 'hidden' && s['hidden_reason'] == 'plan_limit');
    }).toList();
    final selected = <String>{
      for (final s in candidates)
        if (s['status'] == 'active') '${s['id']}',
    };
    var saving = false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.8),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.planChooseTitle,
                    style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.planChooseCount(selected.length, limit),
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: selected.length > limit ? Colors.red.shade600 : AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final s in candidates)
                          Builder(builder: (_) {
                            final id = '${s['id']}';
                            final on = selected.contains(id);
                            final full = !on && selected.length >= limit;
                            return Opacity(
                              opacity: full ? 0.45 : 1,
                              child: CheckboxListTile(
                                value: on,
                                onChanged: full
                                    ? null
                                    : (v) => setSheet(() => v == true ? selected.add(id) : selected.remove(id)),
                                activeColor: AppColors.primary,
                                contentPadding: EdgeInsets.zero,
                                controlAffinity: ListTileControlAffinity.trailing,
                                title: Text(
                                  '${s['title'] ?? ''}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600),
                                ),
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: saving || selected.isEmpty || selected.length > limit
                          ? null
                          : () async {
                              setSheet(() => saving = true);
                              try {
                                await _apiService.setLiveListings(selected.toList());
                                if (ctx.mounted) Navigator.pop(ctx, true);
                              } catch (e) {
                                setSheet(() => saving = false);
                                if (mounted) AppToast.error(context, appErrorMessage(context, e));
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        disabledBackgroundColor: Colors.grey.shade300,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                            )
                          : Text(
                              l10n.planChooseSave,
                              style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (saved == true && mounted) {
      AppToast.success(context, l10n.planChooseSaved);
      _fetchMyServices();
    }
  }

  Widget _buildServiceItem(dynamic service) {
    String imgUrl = _getSafeImage(service);

    // STATUS BADGE LOGIC
    String status = service['status'] ?? 'draft';
    bool isDraft = service['price'] == 0;

    Color badgeColor = Colors.grey;
    String badgeText = status;
    IconData badgeIcon = Icons.circle;

    final l10n = AppLocalizations.of(context);
    if (isDraft) {
      badgeColor = const Color(0xFFF59E0B);
      badgeText = l10n.listingDraft;
      badgeIcon = Icons.edit_note_rounded;
    } else if (status == 'pending') {
      badgeColor = const Color(0xFF3B82F6);
      badgeText = l10n.listingInReview;
      badgeIcon = Icons.schedule_rounded;
    } else if (status == 'rejected') {
      badgeColor = const Color(0xFFEF4444);
      badgeText = l10n.listingRejected;
      badgeIcon = Icons.cancel_rounded;
    } else if (status == 'hidden' && service['hidden_reason'] == 'plan_limit') {
      // Saved but hidden after a plan downgrade.
      badgeColor = const Color(0xFFB7791F);
      badgeText = l10n.listingPlanPaused;
      badgeIcon = Icons.pause_circle_rounded;
    } else if (status == 'hidden') {
      badgeColor = const Color(0xFF6B7280);
      badgeText = l10n.listingHidden;
      badgeIcon = Icons.visibility_off_outlined;
    } else if (status == 'active' && service['pending_changes'] != null) {
      // Live as before; the edit waits for approval (brief task 9).
      badgeColor = const Color(0xFF3B82F6);
      badgeText = l10n.listingChangesInReview;
      badgeIcon = Icons.schedule_rounded;
    } else if (status == 'active') {
      badgeColor = const Color(0xFF10B981);
      badgeText = l10n.listingActive;
      badgeIcon = Icons.check_circle_rounded;
    }

    return GestureDetector(
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => EditServiceScreen(service: service),
          ),
        );
        if (result == true) {
          _fetchMyServices();
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Service Image
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: imgUrl.isEmpty
                  ? Container(
                      height: 70,
                      width: 70,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.image_outlined,
                        size: 32,
                        color: AppColors.primary.withOpacity(0.5),
                      ),
                    )
                  : CachedNetworkImage(
                      imageUrl: imgUrl,
                      height: 70,
                      width: 70,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        color: Colors.grey.shade200,
                        child: const Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      errorWidget: (c, u, e) => Container(
                        color: AppColors.primary.withOpacity(0.1),
                        child: Icon(
                          Icons.image_outlined,
                          size: 32,
                          color: AppColors.primary.withOpacity(0.5),
                        ),
                      ),
                    ),
            ),
            const SizedBox(width: 14),

            // Service Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    service['title'] ?? 'Untitled Service',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      color: Colors.black87,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  if (service['price'] != null && service['price'] != 0)
                    Row(
                      children: [
                        Icon(
                          Icons.sell_outlined,
                          size: 14,
                          color: AppColors.primary,
                        ),
                        Text(
                          "${service['price']} ₾",
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    )
                  else
                    Text(
                      AppLocalizations.of(context).txPriceNotSet,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(width: 12),

            // Status Badge
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Long statuses wrap instead of squeezing the listing's name.
                Container(
                  constraints: const BoxConstraints(maxWidth: 118),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: badgeColor.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(badgeIcon, size: 12, color: badgeColor),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                        badgeText,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: badgeColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.edit_outlined,
                        size: 16,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => _confirmDeleteService(service),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.delete_outline_rounded,
                          size: 16,
                          color: Color(0xFFEF4444),
                        ),
                      ),
                    ),
                  ],
                ),
                if (status == 'active' && !isDraft && StoreRules.showUpgrades) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 28,
                    child: ElevatedButton(
                      onPressed: () => _showBoostSheet(service),
                      style: chunky(ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        elevation: 0,
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      )),
                      child: Text(
                        "🚀 Boost",
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
