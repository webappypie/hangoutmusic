import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/hangout_app.dart';
import 'core/persistence/prefs_store.dart';
import 'core/promotions/promotion_service.dart';
import 'core/services/billing_gateway.dart';
import 'core/state/hangout_providers.dart';
import 'core/state/radio_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await PrefsStore.open();
  final android = defaultTargetPlatform == TargetPlatform.android;
  runApp(
    ProviderScope(
      overrides: [
        prefsStoreProvider.overrideWithValue(store),
        stationListenerProvider.overrideWith(
          (ref) => ref.watch(stationListenerImplProvider),
        ),
        // Production services. Tests keep the safe defaults (no billing, no
        // promotions, no network).
        if (android) billingGatewayProvider.overrideWithValue(PlayBillingGateway()),
        promotionServiceProvider.overrideWithValue(PromotionService()),
      ],
      child: const HangoutApp(appServices: true, showSplash: true),
    ),
  );
}
