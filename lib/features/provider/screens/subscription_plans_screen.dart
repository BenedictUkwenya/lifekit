import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/legal_links.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/store_billing.dart';
import '../../../core/widgets/celebrate.dart';
import '../../../core/utils/error_handler.dart';
import '../../../core/utils/store_rules.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/lk_ui.dart';
import '../../../core/utils/category_icons.dart' show LineGlyph;
import '../../../l10n/app_localizations.dart';
import '../models/plan_catalog.dart';
import '../../profile/screens/verification_center_screen.dart';

/// Which side of LifeKit a plan belongs to.
enum PlanSide { newcomer, helper }

/// "Choose your plan": newcomer and Helper plans side by side, monthly or
/// yearly, priced in GEL from GET /plans. While paid plans are switched off
/// (settings.paid_plans_enabled) every paid button says "Coming soon".
class SubscriptionPlansScreen extends StatefulWidget {
  final String? currentTier;

  /// Opens on this side; by default Helpers see Helper plans first.
  final PlanSide? initialSide;

  const SubscriptionPlansScreen({super.key, this.currentTier, this.initialSide});

  @override
  State<SubscriptionPlansScreen> createState() => _SubscriptionPlansScreenState();
}

class _SubscriptionPlansScreenState extends State<SubscriptionPlansScreen> {
  final ApiService _api = ApiService();
  PlanCatalog _catalog = PlanCatalog.fallback();
  PlanSide _side = PlanSide.newcomer;
  bool _yearly = false;
  String? _rawTier;
  DateTime? _trialEnd;
  String? _buying;
  String? _selectedId;
  String? _newcomerTier;
  DateTime? _newcomerExpiry;
  StreamSubscription<StorePurchaseResult>? _storeSub;
  final _store = StoreBilling.instance;

  static const _gold = Color(0xFFF59E0B);
  static const _green = Color(0xFF10B981);

  @override
  void initState() {
    super.initState();
    _rawTier = widget.currentTier;
    if (widget.initialSide != null) _side = widget.initialSide!;
    _storeSub = _store.results.listen(_onStoreResult);
    _load();
  }

  @override
  void dispose() {
    _storeSub?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final catalog = await _api.getPlanCatalog();
    Map<String, dynamic>? profile;
    try {
      final data = await _api.getUserProfile();
      if (data['profile'] is Map) profile = Map<String, dynamic>.from(data['profile']);
    } catch (_) {}
    if (catalog.paidPlansEnabled) {
      // Loads store prices; buying stays off until the products exist.
      final ids = catalog.storeProducts.values
          .expand((plans) => plans.values)
          .expand((periods) => periods.values);
      await _store.init(ids);
    }
    if (!mounted) return;
    setState(() {
      _catalog = catalog;
      if (profile != null) {
        _rawTier = '${profile['subscription_tier'] ?? 'free'}';
        _newcomerTier = profile['newcomer_tier']?.toString();
        _newcomerExpiry = DateTime.tryParse('${profile['newcomer_expiry'] ?? ''}')?.toLocal();
        _trialEnd = DateTime.tryParse('${profile['trial_end_date'] ?? ''}')?.toLocal();
        if (widget.initialSide == null && profile['is_service_provider'] == true) {
          _side = PlanSide.helper;
        }
      }
    });
  }

  bool get _trialActive => _trialEnd != null && _trialEnd!.isAfter(DateTime.now());

  /// The plan this person is on for the side being shown. The launch trial
  /// counts as Helper Plus, matching the backend's listing limit.
  String get _currentId {
    if (_side == PlanSide.newcomer) {
      final included = PlanCatalog.newcomerTierOf(_rawTier);
      final ownPlus = _newcomerTier == 'plus' &&
          (_newcomerExpiry == null || _newcomerExpiry!.isAfter(DateTime.now()));
      return (included == 'plus' || ownPlus) ? 'plus' : 'free';
    }
    final t = PlanCatalog.helperTierOf(_rawTier);
    return (t == 'free' && _trialActive) ? 'plus' : t;
  }

  /// Store product for [plan] on the side and billing period shown.
  String? _productId(PlanOption plan) =>
      _catalog.productId(_side.name, plan.id, yearly: _yearly);

  /// Buyable once paid plans are on and the store knows the product.
  bool _canBuy(PlanOption plan) =>
      _catalog.paidPlansEnabled && _store.product(_productId(plan)) != null;

  bool get _storeLive => _catalog.paidPlansEnabled && _store.available;

  String get _storeName => Platform.isIOS ? 'App Store' : 'Google Play';

  // ── Copy ────────────────────────────────────────────────────────────────

  String _name(AppLocalizations l10n, PlanSide side, String id) => switch ((side, id)) {
        (PlanSide.newcomer, 'plus') => l10n.plansNameLifekitPlus,
        (PlanSide.newcomer, _) => l10n.plansNameLifekitFree,
        (PlanSide.helper, 'plus') => l10n.plansNameHelperPlus,
        (PlanSide.helper, 'pro') => l10n.plansNameHelperPro,
        _ => l10n.plansNameHelperFree,
      };

  String _tagline(AppLocalizations l10n, PlanSide side, String id) => switch ((side, id)) {
        (PlanSide.newcomer, 'plus') => l10n.plansTagLifekitPlus,
        (PlanSide.newcomer, _) => l10n.plansTagLifekitFree,
        (PlanSide.helper, 'plus') => l10n.plansTagHelperPlus,
        (PlanSide.helper, 'pro') => l10n.plansTagHelperPro,
        _ => l10n.plansTagHelperFree,
      };

  (IconData, String)? _feature(AppLocalizations l10n, String key, PlanOption plan) => switch (key) {
        'gracy_limited' => (Icons.auto_awesome_outlined, l10n.plansFeatGracyLimited),
        'gracy_unlimited' => (Icons.auto_awesome_rounded, l10n.plansFeatGracyUnlimited),
        'join_groups' => (Icons.groups_rounded, l10n.plansFeatJoinGroups),
        'create_groups' => (Icons.group_add_rounded, l10n.plansGroupsCreate(plan.groupsCreated ?? 2)),
        'book_helpers' => (Icons.handshake_rounded, l10n.plansFeatBookHelpers),
        'skill_swap' => (Icons.swap_horiz_rounded, l10n.plansFeatSkillSwap),
        'explore_places' => (Icons.explore_rounded, l10n.plansFeatExplorePlaces),
        'settling_plan' => (Icons.map_rounded, l10n.plansFeatSettlingPlan),
        'unlimited_groups' => (Icons.group_add_rounded, l10n.plansFeatUnlimitedGroups),
        'early_events' => (Icons.event_available_rounded, l10n.plansFeatEarlyEvents),
        'community' => (Icons.forum_rounded, l10n.plansFeatCommunity),
        'helper_profile' => (Icons.badge_rounded, l10n.plansFeatHelperProfile),
        'reviews' => (Icons.star_rounded, l10n.plansFeatReviews),
        'booking_insights' => (Icons.insights_rounded, l10n.plansFeatBookingInsights),
        'gracy_listings' => (Icons.auto_awesome_rounded, l10n.plansFeatGracyListings),
        'featured_spot' => (Icons.push_pin_rounded, l10n.plansFeatFeaturedSpot),
        'early_tools' => (Icons.rocket_launch_rounded, l10n.plansFeatEarlyTools),
        'lifekit_plus_included' => (Icons.workspace_premium_rounded, l10n.plansFeatLifekitPlusIncluded),
        _ => null, // unknown key from a newer backend: skip rather than show a raw id
      };

  String _money(double v) {
    final whole = v == v.roundToDouble();
    return '${whole ? v.toStringAsFixed(0) : v.toStringAsFixed(2)} ₾';
  }

  // ── Buying (only once paid plans are on) ───────────────────────────────

  /// Paid plans need a verified account first: the customer checks for
  /// LifeKit Plus, a verified identity for Helper plans (a Helper plan is
  /// no use until the person can be booked).
  Future<bool> _verifiedFor(PlanSide side) async {
    try {
      final c = await _api.getAccountChecks();
      final steps = (c['steps'] as Map?) ?? const {};
      final ok = side == PlanSide.helper ? steps['identity'] == true : c['customer_ready'] == true;
      if (ok || !mounted) return ok;
    } catch (_) {
      return true; // can't check right now: don't block on our own error
    }
    final l10n = AppLocalizations.of(context);
    final go = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28)),
        child: SafeArea(
          top: false,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(color: Lk.blush, shape: BoxShape.circle),
              child: const Icon(Icons.verified_user_rounded, color: AppColors.primary, size: 32),
            ),
            const SizedBox(height: 14),
            Text(l10n.plansVerifyFirstTitle,
                textAlign: TextAlign.center, style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(side == PlanSide.helper ? l10n.plansVerifyFirstHelper : l10n.plansVerifyFirstNewcomer,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(fontSize: 13, height: 1.5, color: Colors.grey.shade600)),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(27)),
                ),
                child: Text(l10n.plansVerifyFirstCta,
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 15)),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel,
                  style: GoogleFonts.poppins(color: Colors.grey.shade700)),
            ),
          ]),
        ),
      ),
    );
    if (go == true && mounted) {
      await VerificationCenterScreen.open(context, provider: side == PlanSide.helper);
    }
    return false;
  }

  Future<void> _buy(PlanOption plan) async {
    final id = _productId(plan);
    if (id == null) return;
    HapticFeedback.selectionClick();
    if (!await _verifiedFor(_side)) return;
    if (!mounted) return;
    setState(() => _buying = plan.id);
    final opened = await _store.buy(id);
    if (!opened && mounted) setState(() => _buying = null);
  }

  Future<void> _onStoreResult(StorePurchaseResult r) async {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _buying = null);
    if (r.cancelled) return;
    if (!r.ok) {
      AppToast.error(context, appErrorMessage(context, r.error));
      return;
    }
    final side = '${r.plan?['side'] ?? ''}';
    final tier = '${r.plan?['tier'] ?? ''}';
    setState(() {
      if (side == 'helper') {
        _rawTier = tier;
      } else if (side == 'newcomer') {
        _newcomerTier = tier;
        _newcomerExpiry = DateTime.tryParse('${r.plan?['expires_at'] ?? ''}')?.toLocal();
      }
    });
    final name = _name(l10n, side == 'helper' ? PlanSide.helper : PlanSide.newcomer, tier);
    await Celebrate.show(context, title: l10n.plansWelcomeTitle(name), message: l10n.plansWelcomeBody);
  }

  Future<void> _restore() async {
    HapticFeedback.selectionClick();
    await _store.restore();
    if (mounted) AppToast.info(context, AppLocalizations.of(context).plansRestore);
  }

  // ── Build ───────────────────────────────────────────────────────────────

  /// The plan the big button acts on: the one tapped, else the current paid
  /// plan, else the popular one.
  PlanOption? _selected(List<PlanOption> plans) {
    if (plans.isEmpty) return null;
    for (final p in plans) {
      if (p.id == _selectedId) return p;
    }
    final current = plans.where((p) => p.id == _currentId && !p.isFree).firstOrNull;
    return current ?? plans.where((p) => p.popular).firstOrNull ?? plans.last;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final plans = _side == PlanSide.newcomer ? _catalog.newcomer : _catalog.helper;
    final selected = _selected(plans);

    return Scaffold(
      backgroundColor: Colors.transparent,
      bottomNavigationBar: selected == null ? null : _bottomBar(l10n, selected),
      body: LkBackground(
        child: SafeArea(
          bottom: false,
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
            children: [
              Row(children: [
                LkRoundButton(glyph: 'M15 5l-7 7 7 7', onTap: () => Navigator.maybePop(context)),
                const SizedBox(width: 14),
                Expanded(child: Text(l10n.plansTitle, style: Lk.title(24))),
              ]),
              const SizedBox(height: 18),
              _hero(l10n).fadeSlideIn(index: 0),
              const SizedBox(height: 16),
              _sideToggle(l10n).fadeSlideIn(index: 1),
              const SizedBox(height: 12),
              _billingToggle(l10n).fadeSlideIn(index: 2),
              if (_side == PlanSide.helper && _trialActive) ...[
                const SizedBox(height: 10),
                _note(
                  icon: Icons.card_giftcard_rounded,
                  text: l10n.plansTrialNote(
                    DateFormat.yMMMd(Localizations.localeOf(context).languageCode).format(_trialEnd!),
                  ),
                  bg: Lk.blush,
                  fg: AppColors.primary,
                  iconColor: AppColors.primary,
                ),
              ],
              const SizedBox(height: 16),
              AnimatedSwitcher(
                duration: Motion.medium,
                switchInCurve: Motion.curve,
                transitionBuilder: (child, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(begin: const Offset(0, 0.04), end: Offset.zero).animate(a),
                    child: child,
                  ),
                ),
                child: Column(
                  key: ValueKey(_side),
                  children: [
                    for (var i = 0; i < plans.length; i++)
                      _planCard(l10n, plans[i], previous: i > 0 ? plans[i - 1] : null, selected: identical(plans[i], selected))
                          .cascadeIn(i),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              _alwaysFree(l10n),
              const SizedBox(height: 22),
              _faq(l10n),
              const SizedBox(height: 16),
              _note(
                icon: Icons.receipt_long_rounded,
                // Each side sees only its own charges: helpers their commission,
                // customers the service (and bank) fee they pay at checkout.
                text: (_side == PlanSide.helper
                        ? [
                            if (_catalog.commissionPercent > 0)
                              l10n.plansCommissionNote(percentLabel(_catalog.commissionPercent)),
                          ]
                        : [
                            l10n.plansFeeNote(percentLabel(_catalog.serviceFeePercent)),
                            if (StoreRules.inAppPayments && _catalog.bankFeePercent > 0)
                              l10n.plansBankNote(percentLabel(_catalog.bankFeePercent)),
                          ])
                    .join(' '),
                bg: Colors.white,
                fg: Colors.grey.shade700,
                iconColor: Colors.grey.shade500,
              ),
              if (_storeLive)
                Center(
                  child: TextButton(
                    onPressed: _restore,
                    child: Text(l10n.plansRestore,
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: AppColors.primary)),
                  ),
                ),
              // Apple 3.1.2: Terms and Privacy must be reachable where
              // subscriptions are sold.
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  _legalLink(l10n.checkoutTermsLink, LegalLinks.termsOfService),
                  _legalLink(l10n.checkoutPrivacyLink, LegalLinks.privacyPolicy),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _legalLink(String label, String url) => TextButton(
        onPressed: () => launchUrl(
          Uri.parse(LegalLinks.inAppLanguage(context, url)),
          mode: LaunchMode.inAppBrowserView,
        ),
        child: Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 12,
            color: Colors.grey.shade700,
            decoration: TextDecoration.underline,
          ),
        ),
      );

  /// Outcome first: what this side of LifeKit gets you.
  Widget _hero(AppLocalizations l10n) {
    final helper = _side == PlanSide.helper;
    return AnimatedContainer(
      duration: Motion.medium,
      padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [Color(0xFF2B0B14), Color(0xFF6B1F33)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(color: const Color(0xFF2B0B14).withValues(alpha: 0.25), blurRadius: 24, offset: const Offset(0, 12)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  helper ? l10n.plansOutcomeHelper : l10n.plansOutcomeNewcomer,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700, height: 1.22),
                ),
                const SizedBox(height: 8),
                Text(
                  helper ? l10n.plansOutcomeHelperSub : l10n.plansOutcomeNewcomerSub,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(color: Colors.white.withValues(alpha: 0.78), fontSize: 12.5, height: 1.45),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), shape: BoxShape.circle),
            alignment: Alignment.center,
            child: LineGlyph(helper ? 'M3 17l6-6 4 4 8-8 M15 7h6v6' : Lk.gSparkle, size: 28, color: const Color(0xFFF6B3C1)),
          ).popIn(delay: const Duration(milliseconds: 200)),
        ],
      ),
    );
  }

  /// "I'm new here" / "I'm a Helper", as a white segmented pill.
  Widget _sideToggle(AppLocalizations l10n) {
    Widget option(PlanSide side, IconData icon, String label) {
      final selected = _side == side;
      return Expanded(
        child: GestureDetector(
          key: Key('plans_side_${side.name}'),
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (selected) return;
            HapticFeedback.selectionClick();
            setState(() {
              _side = side;
              _selectedId = null;
            });
          },
          child: AnimatedContainer(
            duration: Motion.fast,
            height: 44,
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 17, color: selected ? Colors.white : Lk.muted),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : Lk.muted,
                      )),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(27), boxShadow: Lk.shadow()),
      child: Row(children: [
        option(PlanSide.newcomer, Icons.waving_hand_rounded, l10n.plansSideNewcomer),
        option(PlanSide.helper, Icons.storefront_rounded, l10n.plansSideHelper),
      ]),
    );
  }

  /// Monthly / Yearly; the yearly saving sits on the Yearly option itself.
  Widget _billingToggle(AppLocalizations l10n) {
    final freeMonths = _catalog.freeMonthsOnYearly;
    Widget chip(bool yearly, String label) {
      final selected = _yearly == yearly;
      return GestureDetector(
        key: Key(yearly ? 'plans_yearly' : 'plans_monthly'),
        onTap: () {
          if (selected) return;
          HapticFeedback.selectionClick();
          setState(() => _yearly = yearly);
        },
        child: AnimatedContainer(
          duration: Motion.fast,
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: selected ? Lk.ink : Colors.transparent,
            borderRadius: BorderRadius.circular(19),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(label,
                style: GoogleFonts.poppins(
                    fontSize: 12.5, fontWeight: FontWeight.w600, color: selected ? Colors.white : Lk.muted)),
            if (yearly && freeMonths > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(color: const Color(0xFF22A060), borderRadius: BorderRadius.circular(10)),
                child: Text(l10n.plansFreeMonths(freeMonths),
                    style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white)),
              ),
            ],
          ]),
        ),
      );
    }

    // Scales down on narrow phones / long translations instead of overflowing.
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(23), boxShadow: Lk.shadow(0.8)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [chip(false, l10n.plansMonthly), chip(true, l10n.plansYearly)]),
        ),
      ),
    );
  }

  /// A selectable plan: tap to choose, the big button acts on the choice.
  Widget _planCard(AppLocalizations l10n, PlanOption plan, {PlanOption? previous, required bool selected}) {
    final isCurrent = plan.id == _currentId;
    final name = _name(l10n, _side, plan.id);
    final price = plan.price(yearlyBilling: _yearly);
    final storePrice = _store.product(_productId(plan))?.price;
    final accent = isCurrent ? _green : AppColors.primary;

    return GestureDetector(
      key: Key('plans_card_${_side.name}_${plan.id}'),
      onTap: () {
        if (selected) return;
        HapticFeedback.selectionClick();
        setState(() => _selectedId = plan.id);
      },
      child: AnimatedContainer(
        duration: Motion.fast,
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: selected ? accent : Colors.transparent, width: 2),
          boxShadow: selected
              ? [BoxShadow(color: accent.withValues(alpha: 0.16), blurRadius: 24, offset: const Offset(0, 10))]
              : Lk.shadow(),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (plan.popular || plan.includesLifekitPlus || isCurrent)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Wrap(spacing: 6, runSpacing: 6, children: [
                            if (isCurrent) _badge(Icons.check_circle_rounded, l10n.plansYourPlan, _green, const Color(0xFF047857)),
                            if (plan.popular) _badge(Icons.star_rounded, l10n.plansPopular, AppColors.primary, AppColors.primary),
                            if (plan.includesLifekitPlus)
                              _badge(Icons.workspace_premium_rounded, l10n.plansIncludesPlus, _gold, const Color(0xFF92400E)),
                          ]),
                        ),
                      Text(name, style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w700, color: Lk.ink)),
                      Text(_tagline(l10n, _side, plan.id),
                          style: GoogleFonts.poppins(fontSize: 12.5, color: Colors.grey.shade600)),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                // Radio: which plan the button below will get.
                AnimatedContainer(
                  duration: Motion.fast,
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? accent : Colors.transparent,
                    border: Border.all(color: selected ? accent : const Color(0xFFD9D2D4), width: 2),
                  ),
                  child: selected ? const Icon(Icons.check_rounded, size: 16, color: Colors.white) : null,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (storePrice != null)
                  Text(storePrice,
                      style: GoogleFonts.poppins(fontSize: 28, height: 1, fontWeight: FontWeight.w800, color: AppColors.primary))
                else
                  AnimatedCount(
                    value: price,
                    format: _money,
                    duration: Motion.slow,
                    style: GoogleFonts.poppins(
                      fontSize: 28,
                      height: 1,
                      fontWeight: FontWeight.w800,
                      color: plan.isFree ? Lk.ink : AppColors.primary,
                    ),
                  ),
                const SizedBox(width: 6),
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      plan.isFree ? l10n.plansFreeForever : (_yearly ? l10n.plansPerYear : l10n.plansPerMonth),
                      maxLines: 2,
                      style: GoogleFonts.poppins(fontSize: 12.5, color: Colors.grey.shade600, fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
              ],
            ),
            if (_yearly && !plan.isFree) ...[
              const SizedBox(height: 4),
              Text(
                '≈ ${_money((plan.yearly / 12 * 100).round() / 100)} ${l10n.plansPerMonth}',
                style: GoogleFonts.poppins(fontSize: 11.5, color: const Color(0xFF047857), fontWeight: FontWeight.w600),
              ),
            ],
            if (_side == PlanSide.helper) ...[
              const SizedBox(height: 12),
              _listingsStat(l10n, plan.listings),
            ],
            const SizedBox(height: 12),
            if (previous != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  l10n.plansEverythingIn(_name(l10n, _side, previous.id)),
                  style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade700),
                ),
              ),
            for (final key in plan.features)
              if (_feature(l10n, key, plan) case (final icon, final text)) _featureRow(icon, text),
          ],
        ),
      ),
    );
  }

  Widget _listingsStat(AppLocalizations l10n, int? listings) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(color: Lk.blush, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Icon(listings == null ? Icons.all_inclusive_rounded : Icons.view_agenda_rounded, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              listings == null ? l10n.plansListingsUnlimited : l10n.plansListings(listings),
              style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _featureRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(color: Color(0xFF8DC7A0), shape: BoxShape.circle),
            child: const Icon(Icons.check_rounded, size: 15, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(text, style: GoogleFonts.poppins(fontSize: 13, height: 1.4, color: Lk.ink)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(IconData icon, String label, Color tint, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: tint.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 4),
          Text(label, style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w700, color: fg)),
        ],
      ),
    );
  }

  /// One big button for the chosen plan, always within thumb reach.
  Widget _bottomBar(AppLocalizations l10n, PlanOption plan) {
    final isCurrent = plan.id == _currentId;
    final name = _name(l10n, _side, plan.id);
    final buyable = _canBuy(plan) && !plan.isFree && !isCurrent;
    final loading = _buying == plan.id;
    final storePrice = _store.product(_productId(plan))?.price;
    final priceText = storePrice ?? _money(plan.price(yearlyBilling: _yearly));
    final String label;
    if (isCurrent) {
      label = l10n.plansYourPlan;
    } else if (plan.isFree) {
      label = l10n.plansIncludedForAll;
    } else if (buyable) {
      label = '${l10n.plansGetPlan(name)} · $priceText';
    } else {
      label = l10n.plansComingSoon;
    }
    final String? note = buyable
        ? l10n.plansStoreNote(_storeName)
        : !_catalog.paidPlansEnabled
            ? l10n.plansComingSoonBanner
            : null;

    return Container(
      padding: EdgeInsets.fromLTRB(18, 12, 18, 12 + MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 24, offset: const Offset(0, -6))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Pressable(
            key: Key('plans_cta_${_side.name}_${plan.id}'),
            onTap: buyable && _buying == null ? () => _buy(plan) : null,
            child: AnimatedContainer(
              duration: Motion.fast,
              height: 56,
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: buyable ? AppColors.primary : (isCurrent ? _green.withValues(alpha: 0.12) : Lk.blush),
                borderRadius: BorderRadius.circular(28),
                boxShadow: buyable
                    ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 8))]
                    : null,
              ),
              child: loading
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                  : Row(mainAxisSize: MainAxisSize.min, children: [
                      if (isCurrent) ...[
                        const Icon(Icons.check_rounded, size: 19, color: Color(0xFF047857)),
                        const SizedBox(width: 6),
                      ] else if (!buyable && !plan.isFree) ...[
                        const Icon(Icons.schedule_rounded, size: 17, color: AppColors.primary),
                        const SizedBox(width: 6),
                      ],
                      Flexible(
                        child: Text(label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: buyable ? Colors.white : (isCurrent ? const Color(0xFF047857) : AppColors.primary),
                            )),
                      ),
                    ]),
            ),
          ),
          if (note != null) ...[
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(buyable ? Icons.verified_user_rounded : Icons.schedule_rounded,
                  size: 14, color: buyable ? const Color(0xFF22A060) : const Color(0xFFB7791F)),
              const SizedBox(width: 6),
              Flexible(
                child: Text(note,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.grey.shade600, height: 1.35)),
              ),
            ]),
          ],
        ],
      ),
    );
  }

  /// Common questions, answered before anyone has to ask.
  Widget _faq(AppLocalizations l10n) {
    final items = [
      (l10n.plansFaqCancelQ, l10n.plansFaqCancelA),
      (l10n.plansFaqDowngradeQ, l10n.plansFaqDowngradeA),
      (l10n.plansFaqFreeQ, l10n.plansFaqFreeA),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: const EdgeInsets.only(left: 4, bottom: 10), child: Text(l10n.plansFaqTitle, style: Lk.title(18))),
        Container(
          decoration: Lk.card(radius: 24),
          child: Column(children: [
            for (final (i, q) in items.indexed) ...[
              if (i > 0) const Divider(height: 1, thickness: 1, indent: 18, endIndent: 18, color: Color(0xFFF2ECEE)),
              Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent, splashColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(horizontal: 18),
                  childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
                  iconColor: AppColors.primary,
                  collapsedIconColor: Lk.muted,
                  title: Text(q.$1, style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w600, color: Lk.ink)),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(q.$2, style: GoogleFonts.poppins(fontSize: 12.5, height: 1.5, color: Colors.grey.shade700)),
                    ),
                  ],
                ),
              ),
            ],
          ]),
        ),
      ],
    );
  }

  Widget _alwaysFree(AppLocalizations l10n) {
    Widget item(IconData icon, String text) => Expanded(
          child: Column(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 20, color: AppColors.primary),
              ),
              const SizedBox(height: 6),
              Text(
                text,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.textDark),
              ),
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
      decoration: Lk.card(radius: 24),
      child: Column(
        children: [
          Text(
            l10n.plansAlwaysFreeTitle,
            style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textDark),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              item(Icons.verified_user_rounded, l10n.plansAlwaysVerification),
              item(Icons.reviews_rounded, l10n.plansAlwaysReviews),
              item(Icons.price_check_rounded, l10n.plansAlwaysFairPrice),
            ],
          ),
        ],
      ),
    );
  }

  Widget _note({
    required IconData icon,
    required String text,
    required Color bg,
    required Color fg,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: iconColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: GoogleFonts.poppins(fontSize: 12.5, height: 1.45, color: fg)),
          ),
        ],
      ),
    );
  }
}
