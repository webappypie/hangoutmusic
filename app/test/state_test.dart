import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hangout_music/core/data/dev_fixtures.dart';
import 'package:hangout_music/core/models/music_models.dart';
import 'package:hangout_music/core/state/hangout_providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PlayerNotifier', () {
    test('plays track, toggles play/pause, seeks, and skips', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(playerProvider.notifier);
      notifier.playTrack(DevFixtures.tracks[1]);

      var state = container.read(playerProvider);
      expect(state.currentTrack?.id, 'trk_2');
      expect(state.isPlaying, isTrue);

      notifier.togglePlayPause();
      expect(container.read(playerProvider).isPlaying, isFalse);

      notifier.seek(const Duration(seconds: 45));
      expect(container.read(playerProvider).position, const Duration(seconds: 45));

      notifier.skipNext();
      expect(container.read(playerProvider).currentTrack?.id, 'trk_3');

      notifier.setSleepTimer(30);
      expect(container.read(playerProvider).sleepTimerMinutes, 30);
    });

    test('reorders, removes, and clears queue safely', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(playerProvider.notifier);
      notifier.reorderQueue(0, 2);
      expect(container.read(playerProvider).queue[2].id, 'trk_1');
      expect(container.read(playerProvider).currentIndex, 2);

      notifier.removeFromQueue(2);
      expect(
        container.read(playerProvider).queue.any((t) => t.id == 'trk_1'),
        isFalse,
      );

      notifier.clearQueue();
      expect(container.read(playerProvider).queue, isEmpty);
      expect(container.read(playerProvider).isPlaying, isFalse);
    });
  });

  group('LibraryNotifier', () {
    test('filters, sorts, toggles favorites, and manages playlists', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(libraryProvider.notifier);
      notifier.setSearchQuery('Midnight');
      expect(container.read(libraryProvider).filteredTracks.length, 1);

      notifier.setSearchQuery('');
      notifier.setSortOrder(LibrarySortOrder.titleAsc);
      expect(
        container.read(libraryProvider).filteredTracks.first.title,
        'Blossom Days',
      );

      notifier.createPlaylist('Study Beats', 'Focus');
      final created = container.read(libraryProvider).playlists.last;
      expect(created.name, 'Study Beats');

      notifier.addTrackToPlaylist(created.id, 'trk_1');
      expect(
        container.read(libraryProvider).playlists.last.trackIds,
        contains('trk_1'),
      );
    });
  });

  group('AudioStudioNotifier & AppSettingsNotifier', () {
    test('adjusts EQ bands, clamps range, resets, and saves preset', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(audioStudioProvider.notifier);
      notifier.setBandGain(0, 20);
      expect(container.read(audioStudioProvider).bandsDb[0], 12);

      notifier.saveCustomPreset('My Bass');
      expect(container.read(audioStudioProvider).presets.last.name, 'My Bass');

      notifier.reset();
      expect(container.read(audioStudioProvider).activePresetId, 'flat');
      expect(container.read(audioStudioProvider).bassBoostEnabled, isFalse);
    });

    test('switches themes and purchases premium', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final settings = container.read(appSettingsProvider.notifier);
      settings.setThemeMode(ThemeMode.light);
      expect(container.read(appSettingsProvider).themeMode, ThemeMode.light);

      await settings.purchasePremium();
      expect(container.read(appSettingsProvider).isPremium, isTrue);
    });
  });
}
