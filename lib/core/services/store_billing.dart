import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../utils/store_rules.dart';
import 'api_service.dart';

/// Outcome of a store purchase, after the backend confirmed it.
class StorePurchaseResult {
  final String productId;
  final bool ok;
  final bool cancelled;
  final Object? error;
  final Map<String, dynamic>? plan; // backend answer: side, tier, expires_at
  const StorePurchaseResult({required this.productId, this.ok = false, this.cancelled = false, this.error, this.plan});
}

/// Paid plans through Apple / Google (decided 3 Dec 2026).
///
/// The store takes the money; the backend re-checks every purchase with the
/// store before switching a plan on (POST /store/verify). Purchases carry the
/// LifeKit user id so a subscription can't move to another account.
class StoreBilling {
  StoreBilling._();
  static final StoreBilling instance = StoreBilling._();

  final InAppPurchase _iap = InAppPurchase.instance;
  final ApiService _api = ApiService();
  final _results = StreamController<StorePurchaseResult>.broadcast();
  final Map<String, ProductDetails> _products = {};
  StreamSubscription<List<PurchaseDetails>>? _sub;
  bool _available = false;

  Stream<StorePurchaseResult> get results => _results.stream;
  bool get available => _available;
  ProductDetails? product(String? id) => id == null ? null : _products[id];

  static String get _platform => Platform.isIOS ? 'apple' : 'google';

  /// Starts listening for purchases (also ones finished while the app was
  /// closed) and loads the given products. Safe to call more than once.
  Future<void> init(Iterable<String> productIds) async {
    if (kIsWeb || !(Platform.isIOS || Platform.isAndroid)) return;
    try {
      _available = await _iap.isAvailable();
    } catch (_) {
      _available = false;
    }
    if (!_available) return;
    _sub ??= _iap.purchaseStream.listen(_onPurchases, onError: (_) {});
    final missing = productIds.where((id) => !_products.containsKey(id)).toSet();
    if (missing.isEmpty) return;
    final res = await _iap.queryProductDetails(missing);
    for (final p in res.productDetails) {
      _products[p.id] = p;
    }
  }

  /// App start: if paid plans are on, load the products and start listening
  /// (the store re-delivers purchases that weren't confirmed yet).
  Future<void> bootstrap() async {
    try {
      final catalog = await _api.getPlanCatalog();
      if (!catalog.paidPlansEnabled) return;
      await init(catalog.storeProducts.values
          .expand((plans) => plans.values)
          .expand((periods) => periods.values));
      StoreRules.storeBillingLive = _available && _products.isNotEmpty;
    } catch (_) {
      // Offline or store unavailable: plans stay as they were.
    }
  }

  /// Opens the store sheet. The result arrives on [results].
  Future<bool> buy(String productId) async {
    final details = _products[productId];
    if (!_available || details == null) return false;
    final userId = await _api.getCurrentUserId();
    return _iap.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: details, applicationUserName: userId),
    );
  }

  /// Apple requires a way to restore purchases on a new phone.
  Future<void> restore() async {
    if (_available) await _iap.restorePurchases();
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      switch (p.status) {
        case PurchaseStatus.pending:
          break; // e.g. waiting for a parent's approval; the stream calls again
        case PurchaseStatus.canceled:
          _results.add(StorePurchaseResult(productId: p.productID, cancelled: true));
          await _finish(p);
        case PurchaseStatus.error:
          _results.add(StorePurchaseResult(productId: p.productID, error: p.error));
          await _finish(p);
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          try {
            final ref = Platform.isIOS
                ? (p.purchaseID ?? '')
                : p.verificationData.serverVerificationData; // Google purchase token
            final plan = await _api.verifyStorePurchase(
              platform: _platform,
              productId: p.productID,
              reference: ref,
            );
            _results.add(StorePurchaseResult(productId: p.productID, ok: true, plan: plan));
            await _finish(p);
          } catch (e) {
            // Not finished on purpose: the store re-delivers it and we retry.
            _results.add(StorePurchaseResult(productId: p.productID, error: e));
          }
      }
    }
  }

  Future<void> _finish(PurchaseDetails p) async {
    if (p.pendingCompletePurchase) await _iap.completePurchase(p);
  }
}
