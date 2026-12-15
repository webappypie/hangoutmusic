import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/hangout_app.dart';
import 'app/router.dart';
import 'core/ads/ads_service.dart';
import 'core/persistence/prefs_store.dart';
import 'core/promotions/promotion_service.dart';
import 'core/services/analytics_service.dart';
import 'core/services/billing_gateway.dart';
import 'core/services/runtime_config_service.dart';
import 'core/state/hangout_providers.dart';
import 'core/state/radio_providers.dart';
import 'features/home/home_stage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await PrefsStore.open();
  final android = defaultTargetPlatform == TargetPlatform.android;
  // Firebase + Google Analytics (WAPCentral App Traffic). Fails soft.
  final settings = store.getJson('settings.v1');
  await HangoutAnalytics.init(
    enabled: !(settings is Map && settings['usageAnalytics'] == false),
  );
  runApp(
    ProviderScope(
      overrides: [
        prefsStoreProvider.overrideWithValue(store),
        stationListenerProvider.overrideWith(
          (ref) => ref.watch(stationListenerImplProvider),
        ),
        // Production services. Tests keep the safe defaults (no billing, no
        // promotions, no ads, no network).
        if (android)
          billingGatewayProvider.overrideWithValue(PlayBillingGateway()),
        promotionServiceProvider.overrideWithValue(PromotionService()),
        runtimeConfigServiceProvider.overrideWithValue(RuntimeConfigService()),
        if (android) adsServiceProvider.overrideWithValue(AdsService()),
        routerObserversProvider.overrideWithValue(HangoutAnalytics.observers()),
        homeAmbientMotionProvider.overrideWithValue(true),
      ],
      child: const HangoutApp(appServices: true, showSplash: true),
    ),
  );
}
