import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity_levelplay_mediation/unity_levelplay_mediation.dart';
import 'package:wap_ads_levelplay/wap_ads_levelplay.dart';
import 'package:wap_ads_sdk/wap_ads_sdk.dart';

import '../services/runtime_config_service.dart';
import '../services/wapcentral_client.dart';
import '../state/hangout_providers.dart';

/// Placement keys sent to WAPCentral with every ad event. They can be tuned or
/// switched off per placement in the WAPCentral dashboard without a release.
abstract final class AdPlacements {
  static const homeBanner = 'home_banner';
  static const radioListNative = 'radio_list_native';
  static const libraryListNative = 'library_list_native';
  static const studioSaveInterstitial = 'studio_save_interstitial';
}

/// Third-party ads for the free tier, served by Unity LevelPlay through the
/// WAPCentral ads SDK (`GET /api/platform/v1/ads/config`).
///
/// - Ad Unit IDs, the LevelPlay App Key, formats, frequency caps and test mode
///   all come from WAPCentral; nothing is hard-coded here.
/// - Never blocks startup; any failure leaves every ad slot empty.
/// - Premium users and a WAPCentral `ads` kill switch see no ads.
/// - House promotions are separate (`PromotionService`) and never fill ad slots.
class AdsService {
  AdsService({this.enabled = true});

  final bool enabled;
  final ValueNotifier<bool> ready = ValueNotifier(false);
  bool _started = false;

  Future<void> start() async {
    if (_started || !enabled || !WapCentralConfig.hasKey) return;
    _started = true;
    try {
      if (_testSuite) {
        // Must be set before LevelPlay init (LevelPlay docs).
        await LevelPlay.setMetaData({
          'is_test_suite': ['enable'],
        });
        await LevelPlay.setAdaptersDebug(true);
      }
      await WapAds.initialize(
        WapAdsOptions(
          appId: WapCentralConfig.appId,
          appKey: WapCentralConfig.appKey,
          baseUrl: WapCentralConfig.origin,
          configStore: _PrefsAdsConfigStore(),
          telemetryListener: _logAds ? _log : null,
        ),
        customProviders: [LevelPlayAdProvider()],
      );
      ready.value = WapAds.isInitialized;
      if (_testSuite && ready.value) {
        // Give LevelPlay a moment to finish its own init before opening the suite.
        Future<void>.delayed(const Duration(seconds: 6), () {
          LevelPlay.launchTestSuite().catchError((_) {});
        });
      }
    } catch (_) {
      debugPrint('WAPCentral ads unavailable (slots hidden)');
    }
  }

  /// Device QA only: `--dart-define=HANGOUT_ADS_LOG=true` prints ad events
  /// (format, placement, network, failure reason) to logcat. Off in store builds.
  static const _logAds = bool.fromEnvironment('HANGOUT_ADS_LOG');

  /// Device QA only: `--dart-define=HANGOUT_ADS_TEST_SUITE=true` opens the
  /// LevelPlay Integration Test Suite after start (per-network test ads and
  /// adapter status). Never set in store builds.
  static const _testSuite = bool.fromEnvironment('HANGOUT_ADS_TEST_SUITE');

  static void _log(AdEvent e) => debugPrint(
    '[hangout-ads] ${e.type.name} ${e.format?.name ?? '-'} '
    '${e.placementKey ?? '-'} ${e.provider ?? ''} ${e.metadata}',
  );

  /// Picks up dashboard changes (formats, caps, kill switch) on app resume.
  Future<void> refresh() async {
    if (!ready.value) return;
    try {
      await WapAds.refreshConfig();
    } catch (_) {}
  }
}

/// Last good `/ads/config` response, so an offline cold start keeps the same setup.
class _PrefsAdsConfigStore implements WapAdsConfigStore {
  static const _key = 'wap_ads_config_v1';

  @override
  Future<String?> read() async =>
      (await SharedPreferences.getInstance()).getString(_key);

  @override
  Future<void> write(String value) async =>
      (await SharedPreferences.getInstance()).setString(_key, value);
}

final adsServiceProvider = Provider<AdsService>(
  (ref) => AdsService(enabled: false),
);

/// True when this user may see third-party ads right now.
final adsAllowedProvider = Provider<bool>((ref) {
  if (ref.watch(appSettingsProvider.select((s) => s.isPremium))) return false;
  if (!ref.watch(runtimeAllowsProvider('ads'))) return false;
  final service = ref.watch(adsServiceProvider);
  void listener() => ref.invalidateSelf();
  service.ready.addListener(listener);
  ref.onDispose(() => service.ready.removeListener(listener));
  return service.ready.value;
});

/// Shows the interstitial after a finished save/download in Audio Studio.
///
/// Skipped while music or radio is playing (ads must never interrupt
/// playback), for Premium, and whenever WAPCentral's caps say no. Returns
/// once the ad is closed (or immediately when none is shown).
Future<void> maybeShowSaveInterstitial(
  BuildContext context,
  WidgetRef ref,
) async {
  if (!ref.read(adsAllowedProvider)) return;
  if (ref.read(playerProvider).isPlaying) return;
  try {
    await WapAds.showInterstitial(
      context,
      placementKey: AdPlacements.studioSaveInterstitial,
    );
  } catch (_) {}
}
