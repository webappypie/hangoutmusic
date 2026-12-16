import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hangout_music/core/data/dev_fixtures.dart';
import 'package:hangout_music/core/models/music_models.dart';
import 'package:hangout_music/core/persistence/prefs_store.dart';
import 'package:hangout_music/core/platform/android_bridges.dart';
import 'package:hangout_music/core/state/hangout_providers.dart';
import 'package:hangout_music/design_system/tokens.dart';

import 'support/harness.dart';

PrefsStore _store({required bool premium}) {
  final s = PrefsStore.memory();
  s.setJson('settings.v1', {'premium': premium});
  return s;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Premium themes', () {
    test('free users cannot pick Ember, Monsoon, Gold or Neon', () {
      final c = ProviderContainer(
        overrides: testOverrides(store: _store(premium: false)),
      );
      addTearDown(c.dispose);
      final n = c.read(appSettingsProvider.notifier);
      for (final p in [
        HangoutPalette.ember,
        HangoutPalette.monsoon,
        HangoutPalette.gold,
        HangoutPalette.neon,
      ]) {
        expect(n.setPalette(p), isFalse);
      }
      expect(c.read(appSettingsProvider).palette, HangoutPalette.midnight);
      expect(n.setPalette(HangoutPalette.aurora), isTrue);
    });

    test(
      'Premium users can, and lose them back to Midnight if Premium goes',
      () {
        final c = ProviderContainer(
          overrides: testOverrides(store: _store(premium: true)),
        );
        addTearDown(c.dispose);
        expect(
          c.read(appSettingsProvider.notifier).setPalette(HangoutPalette.neon),
          isTrue,
        );
        expect(
          c.read(appSettingsProvider).effectivePalette,
          HangoutPalette.neon,
        );
        final lapsed = c
            .read(appSettingsProvider)
            .copyWith(premiumState: PremiumPurchaseState.notPurchased);
        expect(lapsed.effectivePalette, HangoutPalette.midnight);
      },
    );

    test('six themes: Midnight and Aurora free, four Premium', () {
      expect(HangoutPalette.values, hasLength(6));
      expect(
        HangoutPalette.values.where((p) => !p.premium).map((p) => p.name),
        ['midnight', 'aurora'],
      );
      for (final p in HangoutPalette.values) {
        expect(p.dark, isNotNull, reason: '${p.name} dark');
        expect(p.light, isNotNull, reason: '${p.name} light');
      }
    });
  });

  group('Sleep timer extras', () {
    test('fade-out lowers the volume over 30 s, pauses, then restores it', () {
      fakeAsync((async) {
        final bridge = FakePlaybackBridge();
        final c = ProviderContainer(
          overrides: testOverrides(bridge: bridge, native: true),
        );
        final n = c.read(playerProvider.notifier);
        n.playTrack(DevFixtures.tracks[0], newQueue: DevFixtures.tracks);
        async.flushMicrotasks();
        n.setSleepTimer(5, fadeOut: true);
        async.elapse(const Duration(minutes: 4, seconds: 29));
        expect(bridge.calls.where((x) => x.startsWith('volume')), isEmpty);
        async.elapse(const Duration(seconds: 16));
        expect(bridge.calls, contains('volume:0.50'));
        expect(c.read(playerProvider).isPlaying, isTrue);
        async.elapse(const Duration(seconds: 16));
        expect(c.read(playerProvider).isPlaying, isFalse);
        expect(bridge.calls, contains('pause'));
        expect(bridge.calls.last, 'volume:1.00');
        expect(c.read(playerProvider).hasSleepTimer, isFalse);
        c.dispose();
      });
    });

    test('"end of this song" stops when the next song starts', () async {
      final bridge = FakePlaybackBridge();
      final c = ProviderContainer(
        overrides: testOverrides(bridge: bridge, native: true),
      );
      addTearDown(c.dispose);
      final n = c.read(playerProvider.notifier);
      await n.playTrack(DevFixtures.tracks[0], newQueue: DevFixtures.tracks);
      bridge.emit(
        const NativePlaybackEvent(
          isPlaying: true,
          state: 'ready',
          mediaId: 'trk_1',
          position: Duration(seconds: 3),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      n.setSleepAfterCurrentTrack();
      expect(c.read(playerProvider).hasSleepTimer, isTrue);
      bridge.emit(
        const NativePlaybackEvent(
          isPlaying: true,
          state: 'ready',
          mediaId: 'trk_2',
          position: Duration.zero,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(c.read(playerProvider).isPlaying, isFalse);
      expect(bridge.calls, contains('pause'));
      expect(c.read(playerProvider).hasSleepTimer, isFalse);
    });
  });

  group('Custom EQ presets', () {
    test('free users cannot save; Premium saves are kept after restart', () {
      final free = ProviderContainer(
        overrides: testOverrides(store: _store(premium: false)),
      );
      addTearDown(free.dispose);
      final before = free.read(audioStudioProvider).presets.length;
      free.read(audioStudioProvider.notifier).saveCustomPreset('Mine');
      expect(free.read(audioStudioProvider).presets.length, before);

      final store = _store(premium: true);
      final a = ProviderContainer(overrides: testOverrides(store: store));
      addTearDown(a.dispose);
      a.read(audioStudioProvider.notifier).setBandGain(0, 6);
      a.read(audioStudioProvider.notifier).saveCustomPreset('Bass night');
      final b = ProviderContainer(overrides: testOverrides(store: store));
      addTearDown(b.dispose);
      final saved = b
          .read(audioStudioProvider)
          .presets
          .where((p) => p.isCustom)
          .single;
      expect(saved.name, 'Bass night');
      expect(saved.bandsDb.first, 6);
      b.read(audioStudioProvider.notifier).deleteCustomPreset(saved.id);
      expect(
        b.read(audioStudioProvider).presets.where((p) => p.isCustom),
        isEmpty,
      );
    });
  });
}
