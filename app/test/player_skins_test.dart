import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hangout_music/core/models/music_models.dart';
import 'package:hangout_music/core/models/player_style.dart';
import 'package:hangout_music/core/persistence/prefs_store.dart';
import 'package:hangout_music/core/state/hangout_providers.dart';
import 'package:hangout_music/features/player/player_skins.dart';

import 'support/harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Player style setting', () {
    test('Premium styles are locked for free users', () {
      final c = ProviderContainer(overrides: testOverrides());
      addTearDown(c.dispose);
      final n = c.read(appSettingsProvider.notifier);
      expect(n.setPlayerStyle(PlayerStyle.boombox), isFalse);
      expect(
        c.read(appSettingsProvider).effectivePlayerStyle,
        PlayerStyle.classic,
      );
      expect(n.setPlayerStyle(PlayerStyle.cd), isTrue);
      expect(c.read(appSettingsProvider).effectivePlayerStyle, PlayerStyle.cd);
      expect(n.setPlayerStyle(PlayerStyle.classic), isTrue);
    });

    test('Premium keeps the choice; it falls back to Classic without it', () {
      final store = PrefsStore.memory()
        ..setJson('settings.v1', {'premium': true});
      final c = ProviderContainer(overrides: testOverrides(store: store));
      addTearDown(c.dispose);
      expect(
        c
            .read(appSettingsProvider.notifier)
            .setPlayerStyle(PlayerStyle.cassette),
        isTrue,
      );
      final again = ProviderContainer(overrides: testOverrides(store: store));
      addTearDown(again.dispose);
      expect(again.read(appSettingsProvider).playerStyle, PlayerStyle.cassette);
      final lapsed = again
          .read(appSettingsProvider)
          .copyWith(premiumState: PremiumPurchaseState.notPurchased);
      expect(lapsed.effectivePlayerStyle, PlayerStyle.classic);
    });
  });

  testWidgets('every drawn player draws for songs and live radio', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            backgroundColor: const Color(0xFF09090D),
            body: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                for (final style in PlayerStyle.values.where(
                  (s) => s != PlayerStyle.classic,
                ))
                  for (final radio in [false, true])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: SizedBox(
                        width: 180,
                        child: PlayerSkin(
                          style: style,
                          title: radio ? 'Mixadance FM' : 'City Lights',
                          subtitle: '',
                          playing: true,
                          progress: radio ? null : 0.35,
                          elapsed: const Duration(minutes: 1, seconds: 24),
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byType(PlayerSkin), findsWidgets);
  });

  testWidgets('player skins golden', (tester) async {
    tester.view.physicalSize = const Size(760, 780);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(
            backgroundColor: const Color(0xFF09090D),
            body: Padding(
              padding: const EdgeInsets.all(10),
              child: GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: PlayerSkin.aspect,
                children: [
                  for (final style in PlayerStyle.values.where(
                    (s) => s != PlayerStyle.classic,
                  ))
                    PlayerSkin(
                      style: style,
                      title: 'City Lights',
                      subtitle: 'Demo Sessions',
                      playing: true,
                      progress: 0.35,
                      elapsed: const Duration(minutes: 1, seconds: 24),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await expectLater(
      find.byType(GridView),
      matchesGoldenFile('goldens/player_skins.png'),
    );
  });
}
