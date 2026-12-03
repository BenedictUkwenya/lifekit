import 'package:lifekit_frontend/core/widgets/motion.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:lifekit_frontend/features/provider/screens/my_services_list_screen.dart';
import 'package:lifekit_frontend/features/provider/screens/provider_dashboard_screen.dart';
import 'package:lifekit_frontend/features/provider/screens/subscription_plans_screen.dart';

// --- CORE ---
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/legal_links.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/store_rules.dart';
import '../../../core/services/app_cache.dart';
import '../../../core/widgets/lifekit_loader.dart';

// --- SCREENS ---
import '../../auth/screens/login_screen.dart';
import '../../bookings/screens/bookings_screen.dart';
import 'edit_profile_screen.dart';
import 'wallet_screen.dart';
import 'payment_details_screen.dart';
import 'verification_center_screen.dart';
import '../../provider/screens/provider_onboarding_intro_screen.dart';
import '../../../core/widgets/nationality.dart';
import 'share_profile_screen.dart';
import 'settings_sub_screens.dart';
import '../../onboarding/screens/ai_onboarding_screen.dart';
import '../../admin/admin_strings.dart';
import '../../admin/screens/admin_home_screen.dart';
import '../../../l10n/app_localizations.dart';
import 'provider_statement_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ApiService _apiService = ApiService();
  Map<String, dynamic>? profile;
  bool isLoading = true;
  bool _isBalanceVisible = false;
  bool _isWalletLoading = true;
  bool _isUsageLoading = true;
  double? _walletBalance;
  int _activeServicesCount = 0;
  int _pendingRequests = 0;

  @override
  void initState() {
    super.initState();
    _fetchProfile();
    // Wallet + usage are independent of the profile fetch — kick them off
    // immediately so the cards never sit on a spinner if the profile fetch
    // path didn't trigger them (e.g. first load with no cache, or right after
    // a language change cleared the cache).
    _fetchMonetizationData();
    _fetchPendingRequests();
  }

  /// Booking requests waiting for this user's answer (badge on My Bookings).
  Future<void> _fetchPendingRequests() async {
    try {
      final reqs = await _apiService.getProviderRequests();
      final n = reqs.where((b) => b['status'] == 'pending').length;
      if (mounted) setState(() => _pendingRequests = n);
    } catch (_) {}
  }

  Map<String, dynamic>? _parseProfile(Map<String, dynamic> data) {
    final raw = data['profile'];
    final p = raw is Map<String, dynamic>
        ? Map<String, dynamic>.from(raw)
        : Map<String, dynamic>.from(data);
    p['subscription_tier'] = (p['subscription_tier'] ?? 'free').toString();
    p['subscription_expiry'] = p['subscription_expiry']?.toString();
    return p;
  }

  Future<void> _fetchProfile({bool forceRefresh = false}) async {
    // 1. If we already have profile data displayed, never show the full-page loader again.
    final hasCachedProfile =
        profile != null || AppCache.instance.has('user_profile');

    if (!hasCachedProfile) {
      // First ever load — show the page spinner
      if (mounted) setState(() => isLoading = true);
    }

    // 2. Paint from cache immediately if available
    if (!forceRefresh) {
      final cached = AppCache.instance.get<Map<String, dynamic>>(
        'user_profile',
      );
      if (cached != null && profile == null) {
        final parsed = _parseProfile(cached);
        if (mounted) {
          setState(() {
            profile = parsed;
            isLoading = false;
          });
        }
        // Also fill wallet from cache without waiting
        _fetchMonetizationData();
      }
    }

    // 3. Always revalidate in the background (SWR)
    try {
      // Force a fresh fetch by temporarily clearing cache when forceRefresh
      if (forceRefresh) AppCache.instance.invalidate('user_profile');
      final data = await _apiService.getUserProfile();
      final parsed = _parseProfile(data);
      if (mounted) {
        setState(() {
          profile = parsed;
          isLoading = false;
          // Only reset wallet loading if we're doing a full refresh
          if (forceRefresh) {
            _isWalletLoading = true;
            _isUsageLoading = true;
          }
        });
      }
      if (forceRefresh) _fetchMonetizationData();
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _fetchMonetizationData() async {
    try {
      final walletData = await _apiService.getWallet();
      final rawBalance = walletData['balance'];
      final parsedBalance = rawBalance is num
          ? rawBalance.toDouble()
          : double.tryParse(rawBalance?.toString() ?? '');
      if (mounted) {
        setState(() {
          _walletBalance = parsedBalance;
          _isWalletLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _walletBalance = null;
          _isWalletLoading = false;
        });
      }
    }

    try {
      final services = await _apiService.getMyServices();
      final activeCount = services
          .where((service) => service['status'] == 'active')
          .length;
      if (mounted) {
        setState(() {
          _activeServicesCount = activeCount;
          _isUsageLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _activeServicesCount = 0;
          _isUsageLoading = false;
        });
      }
    }
  }

  Widget _buildTrialUsageContent(
    int daysLeft,
    String endsOnFormatted,
    String tierKey,
  ) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFFFEF3C7),
            const Color(0xFFFDE68A).withOpacity(0.6),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.4)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withOpacity(0.18),
              shape: BoxShape.circle,
            ),
            child: const Text('\uD83D\uDE80', style: TextStyle(fontSize: 16)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.trialBannerTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF92400E),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.trialBannerSubtitle(daysLeft, endsOnFormatted),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFFB45309),
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    _buildTrialPerk(l10n.trialPerkServices),
                    // No commission while clients pay providers directly.
                    if (StoreRules.inAppPayments)
                      _buildTrialPerk(l10n.trialPerkCommission),
                    _buildTrialPerk(l10n.trialPerkAI),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrialPerk(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFF59E0B).withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 9,
          fontWeight: FontWeight.w600,
          color: const Color(0xFF92400E),
        ),
      ),
    );
  }

  void _logout() async {
    await _apiService.clearSession();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (isLoading) return const Scaffold(body: Center(child: LifeKitLoader()));

    if (profile == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text(AppLocalizations.of(context).msgProfileLoadFailed, style: GoogleFonts.poppins()),
              TextButton(
                onPressed: () {
                  setState(() => isLoading = true);
                  _fetchProfile();
                },
                child: Text(AppLocalizations.of(context).retry),
              ),
            ],
          ),
        ),
      );
    }

    final String name = profile!['full_name'] ?? 'User';
    // Business tools and verification are for providers only.
    final bool isProvider = profile!['is_service_provider'] == true;
    final String rawBio = (profile!['bio'] ?? '').toString().trim();
    final String bio = rawBio.isNotEmpty ? rawBio : l10n.profileNoBio;
    final String? pic = profile!['profile_picture_url'];
    final String tierKey = (profile!['subscription_tier'] ?? 'free')
        .toString()
        .toLowerCase();
    final String tierLabel = switch (tierKey) {
      'plus' => l10n.tierPlus,
      'pro' => l10n.tierPro,
      'business' => l10n.tierBusiness,
      _ => l10n.tierFree,
    };
    final bool isBusinessTier = tierKey == 'business';
    final DateTime? subscriptionExpiry = DateTime.tryParse(
      (profile!['subscription_expiry'] ?? '').toString(),
    )?.toLocal();
    final bool showRenewalCountdown =
        tierKey != 'free' && subscriptionExpiry != null;
    final int renewalDays = showRenewalCountdown
        ? (() {
            final diff = subscriptionExpiry.difference(DateTime.now());
            if (diff.isNegative) return 0;
            return ((diff.inHours + 23) ~/ 24);
          })()
        : 0;
    final int? tierServiceLimit = switch (tierKey) {
      'plus' => 1,
      'pro' => 5,
      'business' => null,
      _ => 0,
    };
    final String usageText = _isUsageLoading
        ? l10n.walletLoadingUsage
        : tierServiceLimit == null
        ? l10n.walletSlotsUsedUnlimited(_activeServicesCount)
        : l10n.walletSlotsUsedLimited(_activeServicesCount, tierServiceLimit);

    // Trial & founding member
    final String? trialEndDateStr = profile!['trial_end_date']?.toString();
    final DateTime? trialEndDate =
        (trialEndDateStr != null && trialEndDateStr.isNotEmpty)
        ? DateTime.tryParse(trialEndDateStr)?.toLocal()
        : null;
    final bool isTrialActive =
        trialEndDate != null && trialEndDate.isAfter(DateTime.now());
    final int trialDaysLeft = isTrialActive
        ? trialEndDate.difference(DateTime.now()).inDays + 1
        : 0;
    final bool isFoundingMember = profile!['is_founding_member'] == true;
    // Locale-aware (was a hard-coded English month list).
    final String trialEndFormatted = isTrialActive
        ? DateFormat.yMMMd(Localizations.localeOf(context).languageCode)
            .format(trialEndDate)
        : '';
    // A free account in its Pro trial showed "Free" under a "Pro Trial Active" banner.
    final String tierPill =
        (tierKey == 'free' && isTrialActive) ? l10n.tierProTrial : tierLabel;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => _fetchProfile(forceRefresh: true),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    l10n.profileTitle,
                    style: GoogleFonts.poppins(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.08),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Wallet balance only exists while LifeKit takes payments.
                      if (StoreRules.inAppPayments) ...[
                      Row(
                        children: [
                          Text(
                            l10n.walletBalance,
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey[700],
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: _isWalletLoading
                                ? null
                                : () {
                                    setState(() {
                                      _isBalanceVisible = !_isBalanceVisible;
                                    });
                                  },
                            icon: Icon(
                              _isBalanceVisible
                                  ? Icons.visibility_off_rounded
                                  : Icons.visibility_rounded,
                              color: AppColors.primary,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      _isWalletLoading
                          ? Row(
                              children: [
                                const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Flexible(
                                  child: Text(
                                    l10n.walletLoadingWallet,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.poppins(
                                      fontSize: 14,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : _isBalanceVisible
                              ? AnimatedCount(
                                  value: _walletBalance ?? 0,
                                  format: (v) => "${v.toStringAsFixed(2)} ₾",
                                  duration: const Duration(milliseconds: 900),
                                  style: GoogleFonts.poppins(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.black87,
                                  ),
                                )
                              : Text(
                                  "****",
                                  style: GoogleFonts.poppins(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.black87,
                                  ),
                                ),
                      const SizedBox(height: 14),
                      ],
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.06),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: isTrialActive
                            ? _buildTrialUsageContent(
                                trialDaysLeft,
                                trialEndFormatted,
                                tierKey,
                              )
                            : Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          l10n.walletAccountUsage,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.poppins(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.grey[700],
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          usageText,
                                          style: GoogleFonts.poppins(
                                            fontSize: 12,
                                            color: Colors.black87,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        if (showRenewalCountdown) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            l10n.walletRenewsInDays(renewalDays),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.poppins(
                                              fontSize: 11,
                                              color: renewalDays <= 3
                                                  ? Colors.orange.shade700
                                                  : Colors.grey.shade600,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  if (StoreRules.showUpgrades)
                                  GestureDetector(
                                    onTap: () async {
                                      await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              SubscriptionPlansScreen(
                                                currentTier: tierKey,
                                              ),
                                        ),
                                      );
                                      if (!mounted) return;
                                      _fetchProfile(forceRefresh: true);
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            Color(0xFF89273B),
                                            Color(0xFFA83B52),
                                          ],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.primary
                                                .withOpacity(0.25),
                                            blurRadius: 8,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: Text(
                                        l10n.walletUpgradePlan,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // 1. PROFILE CARD
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.08),
                        blurRadius: 20,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  EditProfileScreen(profile: profile!),
                            ),
                          );
                          _fetchProfile(forceRefresh: true);
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.primary.withOpacity(0.1),
                              width: 3,
                            ),
                          ),
                          child: Stack(
                            children: [
                              // A freshly uploaded photo takes a few seconds
                              // to load: show the person icon and a spinner
                              // instead of an empty circle, and the icon if
                              // the image fails.
                              CircleAvatar(
                                radius: 32,
                                backgroundColor: Colors.grey[100],
                                child: (pic == null || pic.isEmpty)
                                    ? const Icon(
                                        Icons.person,
                                        color: Colors.grey,
                                        size: 30,
                                      )
                                    : ClipOval(
                                        child: CachedNetworkImage(
                                          imageUrl: pic,
                                          width: 64,
                                          height: 64,
                                          fit: BoxFit.cover,
                                          placeholder: (_, _) => const Stack(
                                            alignment: Alignment.center,
                                            children: [
                                              Icon(Icons.person,
                                                  color: Colors.grey, size: 30),
                                              SizedBox(
                                                width: 60,
                                                height: 60,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: AppColors.primary,
                                                ),
                                              ),
                                            ],
                                          ),
                                          errorWidget: (_, _, _) => const Icon(
                                            Icons.person,
                                            color: Colors.grey,
                                            size: 30,
                                          ),
                                        ),
                                      ),
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                  width: 20,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.edit,
                                    color: Colors.white,
                                    size: 11,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    name,
                                    style: GoogleFonts.poppins(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black87,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                NationalityFlag(
                                  profile!['nationality'] as String?,
                                  size: 18,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isBusinessTier
                                        ? const Color(
                                            0xFF10B981,
                                          ).withOpacity(0.14)
                                        : AppColors.primary.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                  child: Text(
                                    tierPill,
                                    style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: isBusinessTier
                                          ? const Color(0xFF059669)
                                          : AppColors.primary,
                                    ),
                                  ),
                                ),
                                if (isBusinessTier) ...[
                                  const SizedBox(width: 6),
                                  const Icon(
                                    Icons.verified_rounded,
                                    size: 18,
                                    color: Color(0xFF059669),
                                  ),
                                ],
                                // On this row, not beside the name: there it squeezed the name to "TEST …".
                                if (isFoundingMember) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFFFBBF24),
                                          Color(0xFFF59E0B),
                                        ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(
                                            0xFFF59E0B,
                                          ).withOpacity(0.35),
                                          blurRadius: 6,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      l10n.profileFoundingMember,
                                      style: GoogleFonts.poppins(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              bio,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.ios_share, size: 22),
                        color: AppColors.primary,
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                ShareProfileScreen(profile: profile!),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 25),

                // ADMIN DASHBOARD — only for platform admins
                if (profile!['role'] == 'admin') ...[
                  _buildAdminEntry(name),
                  const SizedBox(height: 25),
                ],

                // 2. BUSINESS TOOLS — providers only; clients get an invite.
                if (!isProvider)
                  _buildBecomeProvider(l10n)
                else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF89273B), Color(0xFFA03348)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF89273B).withOpacity(0.3),
                        blurRadius: 15,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.profileBusinessTools,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // FLEXIBLE GRID LAYOUT
                      Wrap(
                        spacing: 20, // Horizontal space
                        runSpacing: 20, // Vertical space
                        alignment: WrapAlignment.start,
                        children: [
                          _buildToolItem(
                            Icons.dashboard_outlined,
                            l10n.profileToolDashboard,
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ProviderDashboardScreen(),
                              ),
                            ),
                          ),
                          _buildToolItem(
                            Icons.add_circle_outline,
                            l10n.profileToolServices,
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const MyServicesListScreen(),
                              ),
                            ),
                          ),
                          _buildToolItem(
                            Icons.receipt_long_outlined,
                            l10n.pcStatementTitle,
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ProviderStatementScreen(),
                              ),
                            ),
                          ),
                          if (StoreRules.inAppPayments)
                            _buildToolItem(
                              Icons.account_balance_wallet_outlined,
                              l10n.walletTitle,
                              () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const WalletScreen(),
                                ),
                              ),
                            )
                          else
                            // Clients pay providers directly: say how.
                            _buildToolItem(
                              Icons.account_balance_outlined,
                              l10n.payDetailsTitle,
                              () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const PaymentDetailsScreen(),
                                ),
                              ),
                            ),
                          if (StoreRules.showPlans)
                            _buildToolItem(
                              Icons.workspace_premium_outlined,
                              l10n.profileToolPlans,
                              () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const SubscriptionPlansScreen(),
                                ),
                              ),
                            ),
                          _buildToolItem(
                            Icons.verified_user_outlined,
                            l10n.checksTitle,
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const VerificationCenterScreen(),
                              ),
                            ),
                          ),
                          _buildToolItem(
                            Icons.edit_outlined,
                            l10n.profileEdit,
                            () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      EditProfileScreen(profile: profile!),
                                ),
                              );
                              _fetchProfile(forceRefresh: true);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 30),

                // 3. SETTINGS SECTION
                _buildSectionHeader(l10n.profileGeneralSettings),
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.05),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      _buildSettingTile(
                        Icons.calendar_month_rounded,
                        l10n.profileBookings,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const BookingsScreen(),
                          ),
                        ).then((_) => _fetchPendingRequests()),
                        badge: _pendingRequests,
                      ),
                      _buildDivider(),
                      _buildSettingTile(
                        Icons.auto_awesome,
                        l10n.profileAISetupGuide,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AIOnboardingScreen(),
                          ),
                        ),
                        iconColor: AppColors.primary,
                        subtitle: l10n.profileAISetupSubtitle,
                      ),
                      _buildDivider(),
                      _buildSettingTile(
                        Icons.person_outline,
                        l10n.profilePersonalInfo,
                        () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  EditProfileScreen(profile: profile!),
                            ),
                          );
                          _fetchProfile(forceRefresh: true);
                        },
                      ),
                      _buildDivider(),
                      _buildSettingTile(
                        Icons.lock_outline,
                        l10n.settingsSecurity,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SecurityScreen(),
                          ),
                        ),
                      ),
                      _buildDivider(),
                      _buildSettingTile(
                        Icons.notifications_none_rounded,
                        l10n.settingsNotifications,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const NotificationSettingsScreen(),
                          ),
                        ),
                      ),
                      _buildDivider(),
                      _buildSettingTile(
                        Icons.language,
                        l10n.settingsLanguage,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LanguageScreen(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 25),

                _buildSectionHeader(l10n.profileSupport),
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.05),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      _buildSettingTile(
                        Icons.help_outline_rounded,
                        l10n.settingsHelp,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const HelpCenterScreen(),
                          ),
                        ),
                      ),
                      _buildDivider(),
                      _buildSettingTile(
                        Icons.privacy_tip_outlined,
                        l10n.profilePrivacyPolicy,
                        () => launchUrl(
                          Uri.parse(LegalLinks.privacyPolicy),
                          mode: LaunchMode.inAppBrowserView,
                        ),
                      ),
                      _buildDivider(),
                      _buildSettingTile(
                        Icons.description_outlined,
                        l10n.profileTermsOfService,
                        () => launchUrl(
                          Uri.parse(LegalLinks.termsOfService),
                          mode: LaunchMode.inAppBrowserView,
                        ),
                      ),
                      _buildDivider(),
                      _buildSettingTile(
                        Icons.logout_rounded,
                        l10n.profileLogout,
                        _logout,
                        isDestructive: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- WIDGET HELPERS ---

  Widget _buildAdminEntry(String name) {
    final t = AdminStrings.of(context);
    return Material(
      color: const Color(0xFF1F2937),
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => AdminHomeScreen(adminName: name)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.admin_panel_settings_rounded,
                  color: Colors.white,
                  size: 26,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t('adminDashboard'),
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      t('adminDashboardSubtitle'),
                      style: GoogleFonts.poppins(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.white70),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 5),
      child: Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Colors.grey[700],
        ),
      ),
    );
  }

  /// Shown to clients instead of Business Tools.
  Widget _buildBecomeProvider(AppLocalizations l10n) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryBright],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.profileBecomeProviderTitle,
                  style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.profileBecomeProviderBody,
                  style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600], height: 1.4),
                ),
                const SizedBox(height: 10),
                Pressable(
                  key: const Key('profile_become_provider'),
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ProviderOnboardingIntroScreen()),
                    );
                    _fetchProfile(forceRefresh: true);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      l10n.profileBecomeProviderCta,
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolItem(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 55,
            height: 55,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.1)),
            ),
            child: Icon(icon, color: Colors.white, size: 26),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: 60,
            child: Text(
              label,
              textAlign: TextAlign.center,
              // Two lines: one line cut every label ("Dashboa…", "Verificati…").
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                color: Colors.white.withOpacity(0.9),
                fontSize: 10.5,
                height: 1.2,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingTile(
    IconData icon,
    String title,
    VoidCallback onTap, {
    bool isDestructive = false,
    Color? iconColor,
    String? subtitle,
    int badge = 0,
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isDestructive
              ? Colors.red.withOpacity(0.1)
              : iconColor != null
              ? iconColor.withOpacity(0.1)
              : const Color(0xFFF5F5F5),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          icon,
          color: isDestructive ? Colors.red : iconColor ?? Colors.grey[700],
          size: 20,
        ),
      ),
      title: Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: isDestructive ? Colors.red : Colors.black87,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[500]),
            )
          : null,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (badge > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$badge',
                style: GoogleFonts.poppins(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ),
          Icon(Icons.chevron_right_rounded, color: Colors.grey[400], size: 22),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Divider(
      height: 1,
      thickness: 1,
      color: Colors.grey[100],
      indent: 20,
      endIndent: 20,
    );
  }
}
