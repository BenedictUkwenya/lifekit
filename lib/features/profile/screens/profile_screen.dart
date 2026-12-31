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
import '../../../core/utils/tile_label.dart';
import '../../../core/widgets/lk_ui.dart';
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
import 'about_screen.dart';
import 'favourite_providers_screen.dart';
import 'settings_sub_screens.dart';
import '../../onboarding/screens/ai_onboarding_screen.dart';
import '../../admin/admin_strings.dart';
import '../../admin/screens/admin_home_screen.dart';
import '../../../l10n/app_localizations.dart';
import '../../services/widgets/swap_wants.dart';
import 'provider_statement_screen.dart';
import '../../provider/models/plan_catalog.dart';
import '../../provider/widgets/plus_card.dart';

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
  /// Listing limit from the backend (null = unlimited); see config/plans.js.
  int? _serviceLimit;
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
      final limits = await _apiService.getMyServiceLimits();
      final activeCount = services
          .where((service) => service['status'] == 'active')
          .length;
      if (mounted) {
        setState(() {
          _activeServicesCount = activeCount;
          _serviceLimit = limits.containsKey('limit')
              ? (limits['limit'] as num?)?.toInt()
              : 1;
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

  Future<void> _openEditProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => EditProfileScreen(profile: profile!)),
    );
    _fetchProfile(forceRefresh: true);
  }

  Widget _roundIconButton(String glyph, VoidCallback onTap) =>
      LkRoundButton(glyph: glyph, onTap: onTap);

  static const _gShare = 'M4 12v7h16v-7 M12 3v12 M8 7l4-4 4 4';
  static const _gEdit = 'M4 20h4L19 9l-4-4L4 16z M14 6l4 4';

  /// Soft circle colour per menu icon, from the same palette as categories.
  static Color _tone(IconData icon) {
    final map = <IconData, Color>{
      Icons.calendar_month_rounded: Color(0xFFF4A086),
      Icons.auto_awesome: Color(0xFFD98A9B),
      Icons.person_outline: Color(0xFFA99BE0),
      Icons.lock_outline: Color(0xFF8FB1E6),
      Icons.notifications_none_rounded: Color(0xFFEFBE63),
      Icons.language: Color(0xFF7ECFDA),
      Icons.help_outline_rounded: Color(0xFF8DC7A0),
      Icons.privacy_tip_outlined: Color(0xFFA7B4C6),
      Icons.description_outlined: Color(0xFFC9A98C),
      Icons.dashboard_outlined: Color(0xFFF4A086),
      Icons.add_circle_outline: Color(0xFF8DC7A0),
      Icons.receipt_long_outlined: Color(0xFFEFBE63),
      Icons.account_balance_wallet_outlined: Color(0xFF7ECFDA),
      Icons.account_balance_outlined: Color(0xFF7ECFDA),
      Icons.workspace_premium_outlined: Color(0xFFD98A9B),
      Icons.verified_user_outlined: Color(0xFF8FB1E6),
    };
    return map[icon] ?? const Color(0xFFA7B4C6);
  }

  /// Burgundy card with the photo, name, nationality flag, bio and badges.
  Widget _buildHero({
    required String name,
    required String bio,
    required bool hasBio,
    required String? pic,
    required String? tierPill,
    required bool isBusinessTier,
    required bool isFoundingMember,
  }) {
    Widget chip(String label, {Color? bg, Color? fg, IconData? icon}) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: bg ?? Lk.blush,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[
              Icon(icon, size: 13, color: fg ?? AppColors.primary),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: fg ?? AppColors.primary,
              ),
            ),
          ]),
        );

    final avatar = Container(
      padding: const EdgeInsets.all(3),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [AppColors.primary, Color(0xFFEF9A9E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(2.5),
        decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
        child: CircleAvatar(
        radius: 38,
        backgroundColor: const Color(0xFFF3E8EB),
        child: (pic == null || pic.isEmpty)
            ? const Icon(Icons.person_rounded, color: AppColors.primary, size: 36)
            : ClipOval(
                child: CachedNetworkImage(
                  imageUrl: pic,
                  width: 76,
                  height: 76,
                  fit: BoxFit.cover,
                  // A fresh upload takes a moment: icon + spinner, not a blank circle.
                  placeholder: (_, _) => const Stack(
                    alignment: Alignment.center,
                    children: [
                      Icon(Icons.person_rounded, color: AppColors.primary, size: 36),
                      SizedBox(
                        width: 70,
                        height: 70,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                      ),
                    ],
                  ),
                  errorWidget: (_, _, _) =>
                      const Icon(Icons.person_rounded, color: AppColors.primary, size: 36),
                ),
              ),
        ),
      ),
    );

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: Lk.card(radius: 28),
      child: Stack(
        children: [
          // Soft decorative circles.
          Positioned(
            right: -40,
            top: -40,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Lk.blush.withValues(alpha: 0.7),
              ),
            ),
          ),
          Positioned(
            left: -30,
            bottom: -50,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Lk.blush.withValues(alpha: 0.45),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Pressable(
                  onTap: _openEditProfile,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      avatar,
                      Positioned(
                        right: 0,
                        bottom: 2,
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2.5),
                          ),
                          child: const Icon(Icons.camera_alt_rounded,
                              size: 12, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Flexible(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Lk.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        NationalityFlag(profile!['nationality'] as String?, size: 18),
                        if (isBusinessTier) ...[
                          const SizedBox(width: 4),
                          const Icon(Icons.verified_rounded, size: 18, color: AppColors.primary),
                        ],
                      ]),
                      const SizedBox(height: 4),
                      Text(
                        bio,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          height: 1.4,
                          color: hasBio ? Lk.muted : Colors.grey[500],
                          fontStyle: hasBio ? FontStyle.normal : FontStyle.italic,
                        ),
                      ),
                      if (tierPill != null || isFoundingMember) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            if (tierPill != null)
                              chip(tierPill, icon: Icons.workspace_premium_rounded),
                            if (isFoundingMember)
                              chip(
                                AppLocalizations.of(context).profileFoundingMember,
                                bg: const Color(0xFFFBBF24),
                                fg: const Color(0xFF5B3A00),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// One calm card for the provider's plan: trial progress, or usage + upgrade.
  Widget _buildPlanCard({
    required bool isTrialActive,
    required int trialDaysLeft,
    required String trialEndFormatted,
    required String tierKey,
    required String tierLabel,
    required String usageText,
    required int? renewalDays,
    required AppLocalizations l10n,
  }) {
    // The trial is 30 days (older accounts had 90); never show a negative or overfull bar.
    final total = trialDaysLeft > 30 ? trialDaysLeft : 30;
    final progress = isTrialActive ? (trialDaysLeft / total).clamp(0.0, 1.0) : 0.0;
    final gold = const Color(0xFFF59E0B);

    return Pressable(
      onTap: StoreRules.showPlans
          ? () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SubscriptionPlansScreen(currentTier: tierKey),
                ),
              );
              if (mounted) _fetchProfile(forceRefresh: true);
            }
          : null,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: (isTrialActive ? gold : AppColors.primary).withValues(alpha: 0.18),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isTrialActive
                      ? [const Color(0xFFFBBF24), gold]
                      : [AppColors.primary, AppColors.primaryBright],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                isTrialActive ? Icons.rocket_launch_rounded : Icons.workspace_premium_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isTrialActive ? l10n.trialBannerTitle : tierLabel,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isTrialActive
                        ? l10n.trialBannerSubtitle(trialDaysLeft, trialEndFormatted)
                        : usageText,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600]),
                  ),
                  if (isTrialActive) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: progress),
                        duration: const Duration(milliseconds: 900),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, _) => LinearProgressIndicator(
                          value: v,
                          minHeight: 6,
                          backgroundColor: gold.withValues(alpha: 0.15),
                          color: gold,
                        ),
                      ),
                    ),
                  ] else if (renewalDays != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      l10n.walletRenewsInDays(renewalDays),
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: renewalDays <= 3 ? Colors.orange.shade700 : Colors.grey.shade600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (StoreRules.showPlans) ...[
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, color: Colors.grey[400]),
            ],
          ],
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
    // Helper plan names from the plans brief ("business" is legacy Pro).
    final String tierLabel = switch (tierKey) {
      'plus' => l10n.plansNameHelperPlus,
      'pro' || 'business' => l10n.plansNameHelperPro,
      _ => l10n.plansNameHelperFree,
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
    final int? tierServiceLimit = _serviceLimit;
    final String usageText = _isUsageLoading
        ? l10n.walletLoadingUsage
        : tierServiceLimit == null
        ? l10n.walletSlotsUsedUnlimited(_activeServicesCount)
        : l10n.walletSlotsUsedLimited(_activeServicesCount, tierServiceLimit);

    final bool hasPlus = PlanCatalog.hasPlus(profile!);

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
      backgroundColor: Colors.transparent,
      body: LkBackground(
        child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => _fetchProfile(forceRefresh: true),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Top bar ─────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(2, 6, 0, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.profileTitle,
                          style: Lk.title(),
                        ),
                      ),
                      _roundIconButton(
                        _gShare,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ShareProfileScreen(profile: profile!),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      _roundIconButton(_gEdit, _openEditProfile),
                    ],
                  ),
                ),

                // ── Hero card ───────────────────────────────────────
                _buildHero(
                  name: name,
                  bio: bio,
                  hasBio: rawBio.isNotEmpty,
                  pic: pic,
                  tierPill: isProvider ? tierPill : null,
                  isBusinessTier: isBusinessTier,
                  isFoundingMember: isFoundingMember,
                ).fadeSlideIn(index: 0),

                // ── LifeKit Plus (clients) ──────────────────────────
                if (!isProvider && PlusCard.visible(active: hasPlus, showPlans: StoreRules.showPlans)) ...[
                  const SizedBox(height: 14),
                  PlusCard(
                    active: hasPlus,
                    until: DateTime.tryParse('${profile!['newcomer_expiry'] ?? ''}')?.toLocal(),
                    onSeePlans: StoreRules.showPlans ? _openPlusPlans : null,
                  ).fadeSlideIn(index: 1),
                ],

                // ── Plan card (providers) ───────────────────────────
                if (isProvider) ...[
                  const SizedBox(height: 14),
                  _buildPlanCard(
                    isTrialActive: isTrialActive,
                    trialDaysLeft: trialDaysLeft,
                    trialEndFormatted: trialEndFormatted,
                    tierKey: tierKey,
                    tierLabel: tierLabel,
                    usageText: usageText,
                    renewalDays: showRenewalCountdown ? renewalDays : null,
                    l10n: l10n,
                  ).fadeSlideIn(index: 1),
                  // Skill Swap: what I'm looking for (edit in place).
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8A020).withValues(alpha: 0.14),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.swap_horiz_rounded, color: Color(0xFFE8A020), size: 18),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(l10n.swapWantsProfileTitle,
                                      style: GoogleFonts.poppins(fontSize: 14.5, fontWeight: FontWeight.w700)),
                                  Text(l10n.swapWantsSub,
                                      style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey[600])),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const SwapWantsEditor(compact: true),
                      ],
                    ),
                  ).fadeSlideIn(index: 1),
                ],
                if (StoreRules.inAppPayments) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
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
                    ),
                  ),
                ],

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
                  padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
                  // Light card: the burgundy hero above already carries the
                  // brand colour; two heavy blocks in a row felt crowded.
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: Text(
                          l10n.profileBusinessTools,
                          style: GoogleFonts.poppins(
                            color: AppColors.textDark,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Even 4-column grid: labels get the full cell width,
                      // so words no longer break mid-way ("Dashboar-d").
                      GridView.count(
                        crossAxisCount: 4,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        // No inherited padding: the page extends under the
                        // floating nav bar, which left a big empty gap here.
                        padding: EdgeInsets.zero,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 4,
                        childAspectRatio: 0.95,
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
                  decoration: Lk.card(),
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
                        Icons.favorite_border_rounded,
                        l10n.favTitle,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const FavouriteProvidersScreen()),
                        ),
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
                  decoration: Lk.card(),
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
                          Uri.parse(LegalLinks.inAppLanguage(context, LegalLinks.privacyPolicy)),
                          mode: LaunchMode.inAppBrowserView,
                        ),
                      ),
                      _buildDivider(),
                      _buildSettingTile(
                        Icons.description_outlined,
                        l10n.profileTermsOfService,
                        () => launchUrl(
                          Uri.parse(LegalLinks.inAppLanguage(context, LegalLinks.termsOfService)),
                          mode: LaunchMode.inAppBrowserView,
                        ),
                      ),
                      _buildDivider(),
                      _buildSettingTile(
                        Icons.info_outline_rounded,
                        l10n.aboutTitle,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AboutScreen()),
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
                const SizedBox(height: 120),
              ],
            ),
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
      padding: const EdgeInsets.only(left: 4),
      child: Text(title, style: Lk.title(18)),
    );
  }

  /// Shown to clients instead of Business Tools: the way into the Helper
  /// side ("Switch to a professional account").
  Future<void> _openPlusPlans() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SubscriptionPlansScreen(initialSide: PlanSide.newcomer)),
    );
    if (mounted) _fetchProfile(forceRefresh: true);
  }

  Widget _buildBecomeProvider(AppLocalizations l10n) {
    Future<void> open() async {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ProviderOnboardingIntroScreen()),
      );
      _fetchProfile(forceRefresh: true);
    }

    return Pressable(
      onTap: open,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            colors: [
              AppColors.primary.withValues(alpha: 0.06),
              AppColors.primaryBright.withValues(alpha: 0.12),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.18)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.primaryBright],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.25),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    l10n.proSwitchCardTitle,
                    style: GoogleFonts.poppins(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              l10n.proSwitchCardBody,
              style: GoogleFonts.poppins(fontSize: 12.5, color: Colors.grey[700], height: 1.45),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    l10n.proSwitchBadge,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF047857),
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  key: const Key('profile_become_provider'),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.proSwitchCardCta,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 16),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToolItem(IconData icon, String label, VoidCallback onTap) {
    return Pressable(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _tone(icon),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: _tone(icon).withValues(alpha: 0.35),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 21),
          ),
          const SizedBox(height: 7),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              color: AppColors.textDark,
              fontSize: tileLabelSize(label, base: 10.5),
              height: 1.2,
              fontWeight: FontWeight.w500,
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
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: isDestructive ? const Color(0xFFEF9A9E) : _tone(icon),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
      title: Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: isDestructive ? const Color(0xFFC0392B) : Lk.ink,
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
                color: AppColors.primary,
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
      color: const Color(0xFFF2ECEE),
      indent: 72,
      endIndent: 16,
    );
  }
}
