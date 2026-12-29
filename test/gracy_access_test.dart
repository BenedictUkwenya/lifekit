import 'package:flutter_test/flutter_test.dart';
import 'package:lifekit_frontend/features/provider/models/plan_catalog.dart';

void main() {
  final now = DateTime.utc(2026, 12, 29);
  const later = '2027-01-29T00:00:00Z';
  const before = '2026-12-01T00:00:00Z';
  bool open(Map<String, dynamic> p) => PlanCatalog.hasGracy(p, now: now);

  test('Gracy opens for the plans that include it', () {
    expect(open({'subscription_tier': 'free', 'newcomer_tier': 'plus', 'newcomer_expiry': later}), isTrue);
    expect(open({'subscription_tier': 'pro', 'subscription_expiry': later}), isTrue);
    expect(open({'subscription_tier': 'business'}), isTrue);
    expect(open({'subscription_tier': 'free', 'trial_end_date': later}), isTrue);
  });

  test('Gracy stays closed on Free, Helper Plus and ended plans', () {
    expect(open({'subscription_tier': 'free', 'newcomer_tier': null}), isFalse);
    expect(open({'subscription_tier': 'plus', 'subscription_expiry': later}), isFalse);
    expect(open({'subscription_tier': 'free', 'newcomer_tier': 'plus', 'newcomer_expiry': before}), isFalse);
    expect(open({'subscription_tier': 'pro', 'subscription_expiry': before}), isFalse);
    expect(open({'subscription_tier': 'free', 'trial_end_date': before}), isFalse);
  });
}
