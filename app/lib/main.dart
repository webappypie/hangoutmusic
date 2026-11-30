import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/hangout_app.dart';
import 'core/persistence/prefs_store.dart';
import 'core/state/hangout_providers.dart';
import 'core/state/radio_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await PrefsStore.open();
  runApp(
    ProviderScope(
      overrides: [
        prefsStoreProvider.overrideWithValue(store),
        stationListenerProvider.overrideWith(
          (ref) => ref.watch(stationListenerImplProvider),
        ),
      ],
      child: const HangoutApp(),
    ),
  );
}
