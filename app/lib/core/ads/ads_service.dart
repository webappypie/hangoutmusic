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
import 'ad_pacing.dart';

/// Placement keys sent to WAPCentral with every ad event. They can be tuned or
/// switched off per placement in the WAPCentral dashboard without a release.
abstract final class AdPlacements {
  static const homeBanner = 'home_banner';
  static const radioListNative = 'radio_list_native';
  static const libraryListNative = 'library_list_native';
  static const studioSaveInterstitial = 'studio_save_interstitial';

  /// The user stopped the radio.
  static const radioStopInterstitial = 'radio_stop_interstitial';

  /// The user left Now Playing after a long listen, with nothing playing.
  static const playerExitInterstitial = 'player_exit_interstitial';

  static const rewardTheme = 'reward_theme';
  static const rewardPlayer = 'reward_player';
  static const rewardExport = 'reward_export';
  static const rewardSleep = 'reward_sleep';
  static const rewardAdFree = 'reward_ad_free';
  static const rewardPremiumHour = 'reward_premium_hour';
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
  if (ref.watch(appSettingsProvider.select((s) => s.adFreeNow))) return false;
  if (!ref.watch(runtimeAllowsProvider('ads'))) return false;
  final service = ref.watch(adsServiceProvider);
  void listener() => ref.invalidateSelf();
  service.ready.addListener(listener);
  ref.onDispose(() => service.ready.removeListener(listener));
  return service.ready.value;
});

/// Shows an interstitial at a natural break (a finished Studio save, the
/// radio stopped, leaving the player after a long listen), only when:
/// ads are allowed (not Premium, not in a rewarded ad-free hour, WAPCentral
/// on), nothing is playing, the user is past the first day and the first
/// minutes of this session, today's cap is not reached and the last one was
/// at least the minimum gap ago. Returns once the ad is closed, or at once.
Future<void> maybeShowBreakInterstitial(
  BuildContext context,
  WidgetRef ref,
  String placementKey,
) async {
  if (!ref.read(adsAllowedProvider)) return;
  if (ref.read(playerProvider).isPlaying) return;
  final pacing = ref.read(adPacingProvider.notifier);
  if (!pacing.canShowInterstitial(ref.read(adLimitsProvider))) return;
  try {
    final shown = await WapAds.showInterstitial(
      context,
      placementKey: placementKey,
    );
    if (shown) pacing.recordInterstitial();
  } catch (_) {}
}

/// After a finished save/download in Audio Studio.
Future<void> maybeShowSaveInterstitial(BuildContext context, WidgetRef ref) =>
    maybeShowBreakInterstitial(
      context,
      ref,
      AdPlacements.studioSaveInterstitial,
    );

/// A rewarded ad may be offered right now (the user always chooses to watch).
bool rewardedAdAvailable(WidgetRef ref) {
  final s = ref.read(appSettingsProvider);
  if (s.isPremium) return false;
  if (!ref.read(runtimeAllowsProvider('ads'))) return false;
  if (!ref.read(adsServiceProvider).ready.value) return false;
  return ref
      .read(adPacingProvider.notifier)
      .canShowRewarded(ref.read(adLimitsProvider));
}

/// Outcome of a rewarded ad the user chose to watch.
enum RewardOutcome { granted, notFinished, unavailable }

/// Plays a rewarded ad. [RewardOutcome.granted] only when the network
/// reports the reward as earned.
Future<RewardOutcome> showRewardedAd(
  BuildContext context,
  WidgetRef ref,
  String placementKey,
) async {
  if (!rewardedAdAvailable(ref)) return RewardOutcome.unavailable;
  try {
    final result = await WapAds.showRewarded(
      context,
      placementKey: placementKey,
    );
    if (result.success || result.rewardGranted) {
      ref.read(adPacingProvider.notifier).recordRewarded();
    }
    if (result.rewardGranted) return RewardOutcome.granted;
    return result.success
        ? RewardOutcome.notFinished
        : RewardOutcome.unavailable;
  } catch (_) {
    return RewardOutcome.unavailable;
  }
}
