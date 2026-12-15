import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import '../models/music_models.dart';

/// Abstraction over Google Play Billing for Hangout Premium (non-consumable INAPP).
abstract class BillingGateway {
  /// Play's view of ownership. [PremiumPurchaseState.unavailable] when Play
  /// cannot be reached (the caller keeps its cached entitlement then).
  Future<PremiumPurchaseState> queryEntitlement();
  Future<PremiumPurchaseState> purchaseLifetime();
  Future<PremiumPurchaseState> restorePurchases();

  /// Localized price from Play (e.g. "₹299.00"), or null if unknown.
  Future<String?> lifetimePrice();

  /// Purchase changes that arrive later (pending → purchased, refunds…).
  Stream<PremiumPurchaseState> get updates;
}

/// Lifetime Premium on Google Play, using `in_app_purchase`.
///
/// Premium is granted only for a purchase Play reports as PURCHASED and owned;
/// purchases are acknowledged (Play refunds unacknowledged ones after 3 days).
/// The product id must exist as an active one-time product in Play Console;
/// until it does, the purchase button honestly reports "unavailable".
class PlayBillingGateway implements BillingGateway {
  PlayBillingGateway({this.productId = defaultProductId});

  static const defaultProductId = String.fromEnvironment(
    'HANGOUT_PREMIUM_PRODUCT_ID',
    defaultValue: 'hangout_premium_lifetime',
  );

  final String productId;
  InAppPurchase get _iap => InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;
  final _updates = StreamController<PremiumPurchaseState>.broadcast();
  Completer<PremiumPurchaseState>? _purchase;
  ProductDetails? _product;

  @override
  Stream<PremiumPurchaseState> get updates {
    _listen();
    return _updates.stream;
  }

  void _listen() {
    _sub ??= _iap.purchaseStream.listen(
      _onPurchases,
      onError: (_) => _finish(PremiumPurchaseState.error),
    );
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      if (p.productID != productId) {
        if (p.pendingCompletePurchase) await _iap.completePurchase(p);
        continue;
      }
      switch (p.status) {
        case PurchaseStatus.pending:
          _finish(PremiumPurchaseState.pending);
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          if (p.pendingCompletePurchase) {
            try {
              await _iap.completePurchase(p);
            } catch (_) {}
          }
          final owned = await queryEntitlement();
          _finish(
            owned == PremiumPurchaseState.unavailable
                ? PremiumPurchaseState.purchased
                : owned,
          );
        case PurchaseStatus.canceled:
          _finish(PremiumPurchaseState.notPurchased);
        case PurchaseStatus.error:
          _finish(PremiumPurchaseState.error);
      }
    }
  }

  void _finish(PremiumPurchaseState s) {
    final c = _purchase;
    _purchase = null;
    if (c != null && !c.isCompleted) c.complete(s);
    _updates.add(s);
  }

  Future<ProductDetails?> _loadProduct() async {
    if (_product != null) return _product;
    if (!await _iap.isAvailable()) return null;
    final res = await _iap.queryProductDetails({productId});
    return _product = res.productDetails
        .where((p) => p.id == productId)
        .firstOrNull;
  }

  @override
  Future<String?> lifetimePrice() async {
    try {
      return (await _loadProduct())?.price;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<PremiumPurchaseState> queryEntitlement() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return PremiumPurchaseState.unavailable;
    }
    try {
      if (!await _iap.isAvailable()) return PremiumPurchaseState.unavailable;
      final addition = _iap
          .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
      final res = await addition.queryPastPurchases();
      if (res.error != null) return PremiumPurchaseState.unavailable;
      var pending = false;
      for (final p in res.pastPurchases) {
        if (p.productID != productId) continue;
        final s = p.billingClientPurchase.purchaseState;
        if (s == PurchaseStateWrapper.purchased) {
          if (!p.billingClientPurchase.isAcknowledged) {
            try {
              await _iap.completePurchase(p);
            } catch (_) {}
          }
          return PremiumPurchaseState.purchased;
        }
        if (s == PurchaseStateWrapper.pending) pending = true;
      }
      return pending
          ? PremiumPurchaseState.pending
          : PremiumPurchaseState.notPurchased;
    } catch (_) {
      return PremiumPurchaseState.unavailable;
    }
  }

  @override
  Future<PremiumPurchaseState> purchaseLifetime() async {
    _listen();
    try {
      final product = await _loadProduct();
      if (product == null) return PremiumPurchaseState.unavailable;
      final completer = _purchase = Completer<PremiumPurchaseState>();
      final started = await _iap.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
      );
      if (!started) {
        _purchase = null;
        return PremiumPurchaseState.error;
      }
      return await completer.future.timeout(
        const Duration(minutes: 10),
        onTimeout: () => PremiumPurchaseState.notPurchased,
      );
    } catch (_) {
      _purchase = null;
      return PremiumPurchaseState.error;
    }
  }

  @override
  Future<PremiumPurchaseState> restorePurchases() => queryEntitlement();
}

/// TEST FAKE: grants Premium without Google Play. Never wired in production
/// builds (see `main.dart`); used by automated tests only.
@visibleForTesting
class LocalDevBillingGateway implements BillingGateway {
  PremiumPurchaseState _state = PremiumPurchaseState.notPurchased;
  final _updates = StreamController<PremiumPurchaseState>.broadcast();

  @override
  Stream<PremiumPurchaseState> get updates => _updates.stream;

  @override
  Future<String?> lifetimePrice() async => null;

  @override
  Future<PremiumPurchaseState> queryEntitlement() async => _state;

  @override
  Future<PremiumPurchaseState> purchaseLifetime() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    _state = PremiumPurchaseState.purchased;
    return _state;
  }

  @override
  Future<PremiumPurchaseState> restorePurchases() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return _state;
  }
}
