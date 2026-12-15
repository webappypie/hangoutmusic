import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wap_promo_sdk/wap_promo_sdk.dart';

import '../services/runtime_config_service.dart';
import '../services/wapcentral_client.dart';

/// WAPCentral house promotions (WebAppyPie custom campaigns) for Hangout.
///
/// - Controlled entirely by the WAPCentral dashboard: when the campaign is
///   disabled, expired, unsigned or frequency-capped, nothing is shown.
/// - Cache-first and non-blocking: startup never waits on the network, and
///   any failure (offline, 5xx, bad JSON, bad signature) simply hides it.
/// - Never shown to Premium users, never inside the player or over controls,
///   and always labelled as sponsored.
class PromotionService {
  PromotionService({this.enabled = true});

  final bool enabled;
  final ValueNotifier<PromoPayload?> current = ValueNotifier(null);
  bool _started = false;
  final _impressed = <String>{};

  Future<void> start() async {
    if (_started || !enabled || !WapCentralConfig.hasKey) return;
    _started = true;
    try {
      await WapPromoSdk.init(
        PromoConfig(
          appId: WapCentralConfig.appId,
          appKey: WapCentralConfig.appKey,
          // The SDK appends `/v1/promotion` and `/v1/analytics/{impression,click}`.
          baseUrl: '${WapCentralConfig.origin}/api/platform',
          verificationKeys: {
            for (final e in WapCentralConfig.promoVerificationKeys.entries)
              e.key: PromoRsaPublicKey.fromJwk(n: e.value.n, e: e.value.e),
          },
          appVersion: WapCentralConfig.appVersion,
          platform: 'android',
        ),
      );
      final source = WapPromoSdk.promoNotifier;
      void push() => current.value = source.value;
      source.addListener(push);
      push();
    } catch (_) {
      debugPrint('WAPCentral promotions unavailable (hidden)');
    }
  }

  /// Re-checks WAPCentral (e.g. on app resume) so a campaign switched off in
  /// the dashboard disappears without a reinstall.
  Future<void> refresh() async {
    if (!_started) return;
    try {
      await WapPromoSdk.refresh();
    } catch (_) {}
  }

  /// One impression per campaign per app session. The Home list rebuilds the
  /// card whenever it scrolls back into view; counting those would burn
  /// through the dashboard's frequency cap and over-report views.
  void recordImpression(String campaignId) {
    if (_started && _impressed.add(campaignId)) {
      WapPromoSdk.recordImpression(campaignId);
    }
  }

  void recordClick(String campaignId) {
    if (_started) WapPromoSdk.recordClick(campaignId);
  }
}

final promotionServiceProvider = Provider<PromotionService>(
  (ref) => PromotionService(enabled: false),
);

/// The campaign to show right now, or null. House promotions (our own
/// apps and offers) show to everyone, Premium included; Premium removes
/// third-party ads only.
final activePromotionProvider = Provider<PromoPayload?>((ref) {
  if (!ref.watch(runtimeAllowsProvider('promotion'))) return null;
  final service = ref.watch(promotionServiceProvider);
  void listener() => ref.invalidateSelf();
  service.current.addListener(listener);
  ref.onDispose(() => service.current.removeListener(listener));
  final promo = service.current.value;
  return promo != null && promo.hasContent ? promo : null;
});
