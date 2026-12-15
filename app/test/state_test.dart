import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hangout_music/core/context/listening_modes.dart';
import 'package:hangout_music/core/data/dev_fixtures.dart';
import 'package:hangout_music/core/location/location_context.dart';
import 'package:hangout_music/core/models/music_models.dart';
import 'package:hangout_music/core/persistence/prefs_store.dart';
import 'package:hangout_music/core/platform/android_bridges.dart';
import 'package:hangout_music/core/services/billing_gateway.dart';
import 'package:hangout_music/core/state/hangout_providers.dart';
import 'package:hangout_music/core/state/radio_providers.dart';
import 'package:hangout_music/design_system/tokens.dart';

import 'support/harness.dart';

NativePlaybackEvent ev(
  String mediaId, {
  bool playing = false,
  String state = 'ready',
  String? title,
  String? error,
}) => NativePlaybackEvent(
  isPlaying: playing,
  state: state,
  mediaId: mediaId,
  streamTitle: title,
  errorCode: error,
  errorMessage: error == null ? null : 'Network connection failed',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Player — local tracks', () {
    test('starts empty: no fixture library is ever presented as real', () {
      final c = ProviderContainer(overrides: testOverrides());
      addTearDown(c.dispose);
      expect(c.read(playerProvider).queue, isEmpty);
      expect(c.read(libraryProvider).tracks, isEmpty);
    });

    test(
      'plays, toggles, seeks and skips (fallback without native player)',
      () async {
        final c = ProviderContainer(
          overrides: testOverrides(bridge: FakePlaybackBridge(accepts: false)),
        );
        addTearDown(c.dispose);
        final n = c.read(playerProvider.notifier);
        await n.playTrack(DevFixtures.tracks[1], newQueue: DevFixtures.tracks);
        expect(c.read(playerProvider).currentTrack?.id, 'trk_2');
        expect(c.read(playerProvider).isPlaying, isTrue);
        n.togglePlayPause();
        expect(c.read(playerProvider).isPlaying, isFalse);
        n.seek(const Duration(seconds: 45));
        expect(c.read(playerProvider).position, const Duration(seconds: 45));
        n.skipNext();
        expect(c.read(playerProvider).currentTrack?.id, 'trk_3');
      },
    );

    test(
      'delegates to the native player when available and follows its events',
      () async {
        final bridge = FakePlaybackBridge();
        final c = ProviderContainer(
          overrides: testOverrides(bridge: bridge, native: true),
        );
        addTearDown(c.dispose);
        final n = c.read(playerProvider.notifier);
        await n.playTrack(DevFixtures.tracks[0], newQueue: DevFixtures.tracks);
        expect(bridge.calls, contains('setQueue:trk_1'));
        n.skipNext();
        expect(bridge.calls, contains('skipNext'));
        bridge.emit(
          const NativePlaybackEvent(
            isPlaying: true,
            state: 'ready',
            mediaId: 'trk_3',
            position: Duration(seconds: 12),
          ),
        );
        await Future<void>.delayed(Duration.zero);
        expect(c.read(playerProvider).currentTrack?.id, 'trk_3');
        expect(c.read(playerProvider).position, const Duration(seconds: 12));
      },
    );

    test('reorders, removes and clears the queue safely', () async {
      final c = ProviderContainer(
        overrides: testOverrides(bridge: FakePlaybackBridge(accepts: false)),
      );
      addTearDown(c.dispose);
      final n = c.read(playerProvider.notifier);
      await n.playTrack(DevFixtures.tracks[0], newQueue: DevFixtures.tracks);
      n.togglePlayPause();
      n.reorderQueue(0, 2);
      expect(c.read(playerProvider).queue[2].id, 'trk_1');
      expect(c.read(playerProvider).currentIndex, 2);
      n.removeFromQueue(2);
      expect(c.read(playerProvider).queue.any((t) => t.id == 'trk_1'), isFalse);
      n.clearQueue();
      expect(c.read(playerProvider).queue, isEmpty);
    });

    test('sleep timer really pauses playback when it fires', () {
      fakeAsync((async) {
        final bridge = FakePlaybackBridge();
        final c = ProviderContainer(
          overrides: testOverrides(bridge: bridge, native: true),
        );
        final n = c.read(playerProvider.notifier);
        n.playTrack(DevFixtures.tracks[0], newQueue: DevFixtures.tracks);
        async.flushMicrotasks();
        n.setSleepTimer(15);
        expect(c.read(playerProvider).sleepTimerEndsAt, isNotNull);
        async.elapse(const Duration(minutes: 14));
        expect(c.read(playerProvider).isPlaying, isTrue);
        async.elapse(const Duration(minutes: 1, seconds: 1));
        expect(c.read(playerProvider).isPlaying, isFalse);
        expect(bridge.calls, contains('pause'));
        expect(c.read(playerProvider).sleepTimerMinutes, isNull);
        c.dispose();
      });
    });
  });

  group('Player — live radio', () {
    test('plays a station, shows live titles, records recents and counts one click', () async {
      final bridge = FakePlaybackBridge();
      final clicks = <Uri>[];
      final c = ProviderContainer(
        overrides: testOverrides(
          bridge: bridge,
          native: true,
          clickLog: clicks,
        ),
      );
      addTearDown(c.dispose);
      final s = station(1, name: 'Radio One');
      await c.read(playerProvider.notifier).playStation(s);
      expect(bridge.calls, contains('playStream:radio:${s.uuid}'));
      expect(c.read(playerProvider).status, PlaybackStatus.buffering);
      expect(c.read(playerProvider).currentTrack, isNull);

      bridge.emit(ev('radio:${s.uuid}', playing: true, title: 'Artist – Song'));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      final p = c.read(playerProvider);
      expect(p.status, PlaybackStatus.playing);
      expect(p.liveTitle, 'Artist – Song');
      expect(c.read(radioUserProvider).recents.single.uuid, s.uuid);
      expect(
        clicks.where((u) => u.path == '/json/url/${s.uuid}'),
        hasLength(1),
      );

      // Repeated "playing" events must not inflate the provider's click count.
      bridge.emit(ev('radio:${s.uuid}', playing: true, title: 'Next Song'));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(
        clicks.where((u) => u.path == '/json/url/${s.uuid}'),
        hasLength(1),
      );
    });

    test('reconnects with backoff, then reports failure and remembers it', () {
      fakeAsync((async) {
        final bridge = FakePlaybackBridge();
        final c = ProviderContainer(
          overrides: testOverrides(bridge: bridge, native: true),
        );
        final s = station(2);
        c.read(playerProvider.notifier).playStation(s);
        async.flushMicrotasks();
        for (
          var attempt = 0;
          attempt < PlayerNotifier.retryDelays.length;
          attempt++
        ) {
          bridge.emit(
            ev(
              'radio:${s.uuid}',
              state: 'idle',
              error: 'ERROR_CODE_IO_NETWORK_CONNECTION_FAILED',
            ),
          );
          async.flushMicrotasks();
          expect(c.read(playerProvider).status, PlaybackStatus.reconnecting);
          async.elapse(PlayerNotifier.retryDelays[attempt]);
        }
        expect(
          bridge.calls.where((x) => x == 'playStream:radio:${s.uuid}'),
          hasLength(1 + PlayerNotifier.retryDelays.length),
        );
        bridge.emit(
          ev(
            'radio:${s.uuid}',
            state: 'idle',
            error: 'ERROR_CODE_IO_NETWORK_CONNECTION_FAILED',
          ),
        );
        async.flushMicrotasks();
        expect(c.read(playerProvider).status, PlaybackStatus.error);
        expect(c.read(radioUserProvider).recentlyFailed, contains(s.uuid));
        c.dispose();
      });
    });

    test('ignores events for a station that is no longer current', () async {
      final bridge = FakePlaybackBridge();
      final c = ProviderContainer(
        overrides: testOverrides(bridge: bridge, native: true),
      );
      addTearDown(c.dispose);
      await c.read(playerProvider.notifier).playStation(station(1));
      await c.read(playerProvider.notifier).playStation(station(2));
      bridge.emit(ev('radio:${uuidFor(1)}', state: 'idle', error: 'X'));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(c.read(playerProvider).status, PlaybackStatus.buffering);
    });

    test(
      'stopping radio clears the station and stops native playback',
      () async {
        final bridge = FakePlaybackBridge();
        final c = ProviderContainer(
          overrides: testOverrides(bridge: bridge, native: true),
        );
        addTearDown(c.dispose);
        await c.read(playerProvider.notifier).playStation(station(1));
        c.read(playerProvider.notifier).stopRadio();
        expect(c.read(playerProvider).hasMedia, isFalse);
        expect(bridge.calls.last, 'stop');
      },
    );

    test('playing a local track replaces the station', () async {
      final bridge = FakePlaybackBridge();
      final c = ProviderContainer(
        overrides: testOverrides(bridge: bridge, native: true),
      );
      addTearDown(c.dispose);
      await c.read(playerProvider.notifier).playStation(station(1));
      await c
          .read(playerProvider.notifier)
          .playTrack(DevFixtures.tracks[0], newQueue: DevFixtures.tracks);
      expect(c.read(playerProvider).isRadio, isFalse);
      expect(c.read(playerProvider).currentTrack?.id, 'trk_1');
    });
  });

  group('Radio user state', () {
    test('favourites, hide and data saver persist across app restarts', () {
      final store = PrefsStore.memory();
      final c1 = ProviderContainer(overrides: testOverrides(store: store));
      final u = c1.read(radioUserProvider.notifier);
      u.toggleFavorite(station(1));
      u.hide(station(2));
      u.setDataSaver(true);
      u.toggleLanguage('Tamil');
      c1.dispose();

      final c2 = ProviderContainer(overrides: testOverrides(store: store));
      addTearDown(c2.dispose);
      final s = c2.read(radioUserProvider);
      expect(s.isFavorite(uuidFor(1)), isTrue);
      expect(s.hidden, contains(uuidFor(2)));
      expect(s.dataSaver, isTrue);
      expect(s.preferredLanguages, ['tamil']);
    });

    test('recents are capped and most-recent first', () {
      final c = ProviderContainer(overrides: testOverrides());
      addTearDown(c.dispose);
      final u = c.read(radioUserProvider.notifier);
      for (var i = 0; i < 25; i++) {
        u.recordPlayed(station(i));
      }
      u.recordPlayed(station(3));
      final recents = c.read(radioUserProvider).recents;
      expect(recents, hasLength(RadioUserNotifier.maxRecents));
      expect(recents.first.uuid, uuidFor(3));
    });
  });

  group('Location and regional honesty', () {
    test('first run uses the phone region, with no permission', () {
      final c = ProviderContainer(overrides: testOverrides());
      addTearDown(c.dispose);
      final loc = c.read(locationProvider);
      expect(
        loc.source,
        anyOf(LocationSource.phoneRegion, LocationSource.none),
      );
    });

    test('denied device location keeps the previous area', () async {
      final bridge = FakeLocationBridge(
        const DeviceLocationDenied(permanently: false),
      );
      final c = ProviderContainer(
        overrides: testOverrides(
          store: onboardedStore(),
          locationBridge: bridge,
        ),
      );
      addTearDown(c.dispose);
      final r = await c.read(locationProvider.notifier).useDeviceArea();
      expect(r, isA<DeviceLocationDenied>());
      expect(c.read(locationProvider).countryCode, 'IN');
      expect(c.read(locationProvider).source, LocationSource.manual);
    });

    test('device area is saved as region only; reset forgets it', () async {
      final store = PrefsStore.memory();
      final bridge = FakeLocationBridge(
        DeviceLocationFound(
          LocationContext(
            source: LocationSource.device,
            countryCode: 'DE',
            countryName: 'Germany',
            region: 'Bavaria',
            locality: 'Munich',
            updatedAt: DateTime(2026),
          ),
        ),
      );
      final c = ProviderContainer(
        overrides: testOverrides(store: store, locationBridge: bridge),
      );
      addTearDown(c.dispose);
      await c.read(locationProvider.notifier).useDeviceArea();
      expect(c.read(locationProvider).shortLabel, 'Bavaria, DE');
      final saved = store.getJson('location.v1') as Map;
      expect(saved.containsKey('latitude'), isFalse);
      c.read(locationProvider.notifier).reset();
      expect(store.getJson('location.v1'), isNull);
    });

    test(
      'labels a section regional only when enough stations list that region',
      () async {
        final source = FakeRadioSource((q) {
          if (q.state == 'Maharashtra') {
            return [
              for (var i = 0; i < 5; i++) station(i, state: 'Maharashtra'),
            ];
          }
          return [station(10), station(11)];
        });
        final c = ProviderContainer(
          overrides: testOverrides(
            store: onboardedStore(region: 'Maharashtra'),
            source: source,
          ),
        );
        addTearDown(c.dispose);
        final local = await c.read(localStationsProvider.future);
        expect(local.scope, LocalScope.region);
        expect(local.title, 'On air in Maharashtra');
      },
    );

    test(
      'falls back to country — and says so — when the region is sparse',
      () async {
        final source = FakeRadioSource((q) {
          if (q.state != null) {
            // Substring matches from the provider must not count as the region.
            return [
              station(1, state: 'Maharashtra'),
              station(2, state: 'North Maharashtra Region'),
            ];
          }
          return [station(10), station(11), station(12)];
        });
        final c = ProviderContainer(
          overrides: testOverrides(
            store: onboardedStore(region: 'Maharashtra'),
            source: source,
          ),
        );
        addTearDown(c.dispose);
        final local = await c.read(localStationsProvider.future);
        expect(local.scope, LocalScope.country);
        expect(local.title, 'On air in India');
        expect(local.regionHadTooFew, isTrue);
      },
    );

    test('modes fall back to worldwide and explain why', () async {
      final source = FakeRadioSource(
        (q) => q.countryCode == null
            ? [
                for (var i = 0; i < 8; i++) station(i, tags: ['lofi']),
              ]
            : [
                station(50, tags: ['lofi']),
              ],
      );
      final c = ProviderContainer(
        overrides: testOverrides(store: onboardedStore(), source: source),
      );
      addTearDown(c.dispose);
      final m = await c.read(modeStationsProvider(ListeningMode.focus).future);
      expect(
        m.scopeLabel,
        startsWith('Worldwide · few Focus stations in India'),
      );
      expect(m.stations, hasLength(8));
    });
  });

  group('Settings, library and premium', () {
    test('theme mode and palette persist', () {
      final store = PrefsStore.memory();
      final c1 = ProviderContainer(overrides: testOverrides(store: store));
      c1.read(appSettingsProvider.notifier).setThemeMode(ThemeMode.light);
      c1.read(appSettingsProvider.notifier).setPalette(HangoutPalette.aurora);
      c1.dispose();
      final c2 = ProviderContainer(overrides: testOverrides(store: store));
      addTearDown(c2.dispose);
      expect(c2.read(appSettingsProvider).themeMode, ThemeMode.light);
      expect(c2.read(appSettingsProvider).palette, HangoutPalette.aurora);
    });

    test('premium is never granted without a billing gateway', () async {
      final c = ProviderContainer(overrides: testOverrides());
      addTearDown(c.dispose);
      await c.read(appSettingsProvider.notifier).purchasePremium();
      expect(
        c.read(appSettingsProvider).premiumState,
        PremiumPurchaseState.unavailable,
      );
      expect(c.read(appSettingsProvider).isPremium, isFalse);
    });

    test(
      'premium follows the billing gateway result when one exists',
      () async {
        final c = ProviderContainer(
          overrides: [
            ...testOverrides(),
            billingGatewayProvider.overrideWithValue(LocalDevBillingGateway()),
          ],
        );
        addTearDown(c.dispose);
        await c.read(appSettingsProvider.notifier).purchasePremium();
        expect(c.read(appSettingsProvider).isPremium, isTrue);
      },
    );

    test('library filters, favourites persist and playlists work', () {
      final store = PrefsStore.memory();
      final c = ProviderContainer(overrides: testOverrides(store: store));
      final lib = c.read(libraryProvider.notifier);
      lib.setTracks(DevFixtures.tracks);
      lib.setSearchQuery('Midnight');
      expect(c.read(libraryProvider).filteredTracks, hasLength(1));
      lib.setSearchQuery('');
      lib.setSortOrder(LibrarySortOrder.titleAsc);
      expect(
        c.read(libraryProvider).filteredTracks.first.title,
        'Blossom Days',
      );
      lib.toggleFavorite('trk_1');
      lib.createPlaylist('Study Beats', 'Focus');
      final created = c.read(libraryProvider).playlists.last;
      lib.addTrackToPlaylist(created.id, 'trk_1');
      c.dispose();

      final c2 = ProviderContainer(overrides: testOverrides(store: store));
      addTearDown(c2.dispose);
      expect(c2.read(libraryProvider).favoriteIds, contains('trk_1'));
      expect(c2.read(libraryProvider).playlists.single.trackIds, ['trk_1']);
    });

    test('audio studio clamps gains, resets and saves presets (Premium)', () {
      final store = PrefsStore.memory()
        ..setJson('settings.v1', {'premium': true});
      final c = ProviderContainer(overrides: testOverrides(store: store));
      addTearDown(c.dispose);
      final n = c.read(audioStudioProvider.notifier);
      n.setBandGain(0, 20);
      expect(c.read(audioStudioProvider).bandsDb[0], 12);
      n.saveCustomPreset('My Bass');
      expect(c.read(audioStudioProvider).presets.last.name, 'My Bass');
      n.reset();
      expect(c.read(audioStudioProvider).activePresetId, 'flat');
    });
  });
}
