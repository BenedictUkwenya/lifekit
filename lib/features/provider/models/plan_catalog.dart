/// LifeKit plans (brief "LifeKit Plans and Pricing", Dec 2026), as served by
/// GET /plans. Prices and limits come from the backend's settings; the
/// [PlanCatalog.fallback] copy is only used offline so the screen never
/// shows an empty state.
class PlanOption {
  final String id; // free | plus | pro
  final double monthly;
  final double yearly;
  final int? listings; // helper side; null = unlimited
  final int? groupsCreated; // newcomer side; null = unlimited
  final bool popular;
  final bool includesLifekitPlus;
  final List<String> features;

  const PlanOption({
    required this.id,
    required this.monthly,
    required this.yearly,
    this.listings,
    this.groupsCreated,
    this.popular = false,
    this.includesLifekitPlus = false,
    this.features = const [],
  });

  bool get isFree => monthly <= 0;
  double price({required bool yearlyBilling}) => yearlyBilling ? yearly : monthly;

  factory PlanOption.fromJson(Map<String, dynamic> j) => PlanOption(
        id: '${j['id'] ?? 'free'}',
        monthly: _num(j['monthly']),
        yearly: _num(j['yearly']),
        listings: _intOrNull(j['listings']),
        groupsCreated: _intOrNull(j['groups_created']),
        popular: j['popular'] == true,
        includesLifekitPlus: j['includes_lifekit_plus'] == true,
        features: ((j['features'] as List?) ?? const []).map((e) => '$e').toList(),
      );
}

class PlanCatalog {
  final bool paidPlansEnabled;
  final String currency;
  final int yearlyMonths;
  final double serviceFeePercent;
  /// Bank card commission the customer pays when paying in the app.
  final double bankFeePercent;
  /// Helper commission on each successful booking.
  final double commissionPercent;
  final List<PlanOption> newcomer;
  final List<PlanOption> helper;
  final List<String> alwaysFree;
  /// Store product id per side → plan → 'monthly'|'yearly'.
  final Map<String, Map<String, Map<String, String>>> storeProducts;

  /// App Store / Google Play product for a plan, if the backend lists one.
  String? productId(String side, String plan, {required bool yearly}) =>
      storeProducts[side]?[plan]?[yearly ? 'yearly' : 'monthly'];

  const PlanCatalog({
    required this.paidPlansEnabled,
    required this.currency,
    required this.yearlyMonths,
    required this.serviceFeePercent,
    this.bankFeePercent = 3,
    this.commissionPercent = 0,
    required this.newcomer,
    required this.helper,
    required this.alwaysFree,
    this.storeProducts = const {},
  });

  /// "2 months free" when yearly billing charges 10 months.
  int get freeMonthsOnYearly => (12 - yearlyMonths).clamp(0, 12);

  factory PlanCatalog.fromJson(Map<String, dynamic> j) {
    List<PlanOption> list(dynamic v) => ((v as List?) ?? const [])
        .whereType<Map>()
        .map((e) => PlanOption.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return PlanCatalog(
      paidPlansEnabled: j['paid_plans_enabled'] == true,
      currency: '${j['currency'] ?? 'GEL'}',
      yearlyMonths: _intOrNull(j['yearly_months']) ?? 10,
      serviceFeePercent: _num(j['service_fee_percent'], 5),
      bankFeePercent: _num(j['bank_fee_percent'], 3),
      commissionPercent: _num(j['commission_percent'], 0),
      newcomer: list(j['newcomer']),
      helper: list(j['helper']),
      alwaysFree: ((j['always_free'] as List?) ?? const []).map((e) => '$e').toList(),
      storeProducts: _products(j['store_products']),
    );
  }

  /// Same shape and numbers as the backend defaults.
  static PlanCatalog fallback() => PlanCatalog.fromJson(const {
        'paid_plans_enabled': false,
        'currency': 'GEL',
        'yearly_months': 10,
        'service_fee_percent': 5,
        'bank_fee_percent': 3,
        'commission_percent': 0,
        'newcomer': [
          {
            'id': 'free', 'monthly': 0, 'yearly': 0, 'groups_created': 2,
            // No Gracy on Free for now (decided 3 Dec 2026).
            'features': ['join_groups', 'create_groups', 'book_helpers', 'skill_swap', 'explore_places'],
          },
          {
            'id': 'plus', 'monthly': 12, 'yearly': 120,
            'features': ['gracy_unlimited', 'unlimited_groups'],
          },
        ],
        'helper': [
          {'id': 'free', 'monthly': 0, 'yearly': 0, 'listings': 1, 'features': ['community', 'helper_profile', 'reviews']},
          {'id': 'plus', 'monthly': 15, 'yearly': 150, 'listings': 3, 'popular': true, 'features': ['gracy_listings']},
          {
            'id': 'pro', 'monthly': 39, 'yearly': 390, 'includes_lifekit_plus': true,
            'features': ['featured_spot', 'lifekit_plus_included'],
          },
        ],
        'always_free': ['verification', 'reviews', 'fair_price_checks'],
      });

  /// Helper plan held by a profile ("business" is the legacy name for Pro).
  static String helperTierOf(String? subscriptionTier) {
    final t = (subscriptionTier ?? 'free').toLowerCase();
    if (t == 'business') return 'pro';
    return const ['free', 'plus', 'pro'].contains(t) ? t : 'free';
  }

  /// Newcomer plan: Helper Pro includes LifeKit Plus.
  static String newcomerTierOf(String? subscriptionTier) =>
      helperTierOf(subscriptionTier) == 'pro' ? 'plus' : 'free';

  /// LifeKit Plus bought on its own and still running.
  static bool hasPlus(Map<String, dynamic> profile, {DateTime? now}) =>
      '${profile['newcomer_tier'] ?? ''}'.toLowerCase() == 'plus' &&
      (DateTime.tryParse('${profile['newcomer_expiry'] ?? ''}')?.isAfter(now ?? DateTime.now()) ?? true);

  /// Whether Gracy's chat is open for this profile: LifeKit Plus, Helper Pro
  /// (includes it) or a running trial. Same rule as the server's hasGracy.
  static bool hasGracy(Map<String, dynamic> profile, {DateTime? now}) {
    final at = now ?? DateTime.now();
    DateTime? date(String key) => DateTime.tryParse('${profile[key] ?? ''}');
    bool running(String key) => date(key)?.isAfter(at) ?? true;
    final pro = helperTierOf(profile['subscription_tier']?.toString()) == 'pro' &&
        running('subscription_expiry');
    return pro || hasPlus(profile, now: at) || (date('trial_end_date')?.isAfter(at) ?? false);
  }
}

Map<String, Map<String, Map<String, String>>> _products(dynamic v) {
  final out = <String, Map<String, Map<String, String>>>{};
  if (v is! Map) return out;
  v.forEach((side, plans) {
    if (plans is! Map) return;
    plans.forEach((plan, periods) {
      if (periods is! Map) return;
      (out['$side'] ??= {})['$plan'] = periods.map((k, id) => MapEntry('$k', '$id'));
    });
  });
  return out;
}

double _num(dynamic v, [double fallback = 0]) =>
    v is num ? v.toDouble() : double.tryParse('$v') ?? fallback;

int? _intOrNull(dynamic v) => v is num ? v.toInt() : int.tryParse('$v');

/// "3" for 3.0, "2.5" for 2.5.
String percentLabel(double v) => v % 1 == 0 ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
