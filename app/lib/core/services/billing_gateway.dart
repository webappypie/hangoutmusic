import '../models/music_models.dart';

/// Abstraction over Google Play Billing for Hangout Premium (non-consumable INAPP).
abstract class BillingGateway {
  Future<PremiumPurchaseState> queryEntitlement();
  Future<PremiumPurchaseState> purchaseLifetime();
  Future<PremiumPurchaseState> restorePurchases();
}

/// Local development billing gateway for Phase 1–7 automated testing.
class LocalDevBillingGateway implements BillingGateway {
  PremiumPurchaseState _state = PremiumPurchaseState.notPurchased;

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
