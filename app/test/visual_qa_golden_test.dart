import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hangout_music/app/hangout_app.dart';
import 'package:hangout_music/core/persistence/prefs_store.dart';
import 'package:hangout_music/core/state/hangout_providers.dart';
import 'package:hangout_music/design_system/tokens.dart';

import 'screens_test.dart' show liveSource;
import 'support/harness.dart';

/// Visual QA renders for human review (small / medium / large phones, all
/// palettes, light and dark). Real Roboto + Material Icons are loaded from the
/// Flutter SDK when available so text is legible in the PNGs.
Future<void> _loadFonts() async {
  final flutterRoot =
      Platform.environment['FLUTTER_ROOT'] ??
      File(Platform.resolvedExecutable)
          .parent
          .parent
          .parent
          .parent
          .parent
          .parent
          .path;
  final dir = Directory('$flutterRoot/bin/cache/artifacts/material_fonts');
  if (!dir.existsSync()) return;
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      final file = File('${dir.path}/$f');
      if (file.existsSync()) {
        loader.addFont(
          Future.value(ByteData.view(file.readAsBytesSync().buffer)),
        );
      }
    }
    await loader.load();
  }

  await load('Roboto', [
    'roboto-regular.ttf',
    'roboto-medium.ttf',
    'roboto-bold.ttf',
  ]);
  await load('MaterialIcons', ['materialicons-regular.otf']);
}

void main() {
  setUpAll(_loadFonts);

  Future<void> capture(
    WidgetTester tester, {
    required String name,
    required Size size,
    ThemeMode mode = ThemeMode.dark,
    HangoutPalette palette = HangoutPalette.midnight,
    PrefsStore? store,
    Future<void> Function(ProviderContainer c)? navigate,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final prefs = store ?? onboardedStore(region: 'Maharashtra');
    if (palette.premium) {
      // Premium themes need Premium; keep the rest of the saved settings.
      final saved = prefs.getJson('settings.v1');
      prefs.setJson('settings.v1', {
        if (saved is Map) ...saved.cast<String, Object?>(),
        'premium': true,
      });
    }
    final container = ProviderContainer(
      overrides: testOverrides(store: prefs, source: liveSource()),
    );
    addTearDown(container.dispose);
    container.read(appSettingsProvider.notifier)
      ..setThemeMode(mode)
      ..setPalette(palette);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const HangoutApp(),
      ),
    );
    await tester.pumpAndSettle();
    if (navigate != null) {
      await navigate(container);
      await tester.pumpAndSettle();
    }
    await expectLater(
      find.byType(HangoutApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('Onboarding — dark small', (tester) async {
    await capture(
      tester,
      name: 'onboarding_dark_small',
      size: const Size(360, 740),
      store: PrefsStore.memory(),
    );
  });

  testWidgets('Home — midnight dark medium', (tester) async {
    await capture(
      tester,
      name: 'home_midnight_dark_medium',
      size: const Size(412, 915),
    );
  });

  testWidgets('Home — aurora light small', (tester) async {
    await capture(
      tester,
      name: 'home_aurora_light_small',
      size: const Size(360, 740),
      mode: ThemeMode.light,
      palette: HangoutPalette.aurora,
    );
  });

  testWidgets('Home — radio playing, ember dark large', (tester) async {
    await capture(
      tester,
      name: 'home_playing_ember_dark_large',
      size: const Size(480, 1040),
      palette: HangoutPalette.ember,
      navigate: (c) => c
          .read(playerProvider.notifier)
          .playStation(station(1, name: 'Mumbai FM 1', state: 'Maharashtra')),
    );
  });

  testWidgets('Radio tab — monsoon dark medium', (tester) async {
    await capture(
      tester,
      name: 'radio_monsoon_dark_medium',
      size: const Size(412, 915),
      palette: HangoutPalette.monsoon,
      navigate: (_) => tester.tap(_navTab('Radio')),
    );
  });

  testWidgets('Radio player — midnight light medium', (tester) async {
    await capture(
      tester,
      name: 'radio_player_midnight_light_medium',
      size: const Size(412, 915),
      mode: ThemeMode.light,
      navigate: (c) async {
        await c
            .read(playerProvider.notifier)
            .playStation(station(2, name: 'Mumbai FM 2', state: 'Maharashtra'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Mumbai FM 2').last);
      },
    );
  });

  testWidgets('Settings — ember light medium', (tester) async {
    await capture(
      tester,
      name: 'settings_ember_light_medium',
      size: const Size(412, 915),
      mode: ThemeMode.light,
      palette: HangoutPalette.ember,
      navigate: (_) => tester.tap(find.byKey(const Key('home_settings'))),
    );
  });

  testWidgets('Studio — aurora dark medium', (tester) async {
    await capture(
      tester,
      name: 'studio_aurora_dark_medium',
      size: const Size(412, 915),
      palette: HangoutPalette.aurora,
      navigate: (_) => tester.tap(find.text('Studio')),
    );
  });
}

/// The bottom navigation tab with [label] (Home also has a "Radio" button).
Finder _navTab(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));
