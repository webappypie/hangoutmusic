import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/dev_fixtures.dart';
import '../models/music_models.dart';
import '../platform/android_bridges.dart';
import '../services/wapcentral_client.dart';

@immutable
class AppSettingsState {
  const AppSettingsState({
    this.themeMode = ThemeMode.dark,
    this.reducedMotion = false,
    this.onboardingComplete = false,
    this.permissionState = MediaPermissionState.granted,
    this.libraryLoadState = LibraryLoadState.ready,
    this.discoverOffline = false,
    this.audioEffectsSupported = true,
    this.premiumState = PremiumPurchaseState.notPurchased,
    this.gaplessPlayback = true,
    this.pauseOnUnplug = true,
  });

  final ThemeMode themeMode;
  final bool reducedMotion;
  final bool onboardingComplete;
  final MediaPermissionState permissionState;
  final LibraryLoadState libraryLoadState;
  final bool discoverOffline;
  final bool audioEffectsSupported;
  final PremiumPurchaseState premiumState;
  final bool gaplessPlayback;
  final bool pauseOnUnplug;

  bool get isPremium => premiumState == PremiumPurchaseState.purchased;

  AppSettingsState copyWith({
    ThemeMode? themeMode,
    bool? reducedMotion,
    bool? onboardingComplete,
    MediaPermissionState? permissionState,
    LibraryLoadState? libraryLoadState,
    bool? discoverOffline,
    bool? audioEffectsSupported,
    PremiumPurchaseState? premiumState,
    bool? gaplessPlayback,
    bool? pauseOnUnplug,
  }) {
    return AppSettingsState(
      themeMode: themeMode ?? this.themeMode,
      reducedMotion: reducedMotion ?? this.reducedMotion,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      permissionState: permissionState ?? this.permissionState,
      libraryLoadState: libraryLoadState ?? this.libraryLoadState,
      discoverOffline: discoverOffline ?? this.discoverOffline,
      audioEffectsSupported:
          audioEffectsSupported ?? this.audioEffectsSupported,
      premiumState: premiumState ?? this.premiumState,
      gaplessPlayback: gaplessPlayback ?? this.gaplessPlayback,
      pauseOnUnplug: pauseOnUnplug ?? this.pauseOnUnplug,
    );
  }
}

class AppSettingsNotifier extends Notifier<AppSettingsState> {
  @override
  AppSettingsState build() => const AppSettingsState();

  void setThemeMode(ThemeMode mode) => state = state.copyWith(themeMode: mode);
  void setReducedMotion(bool value) =>
      state = state.copyWith(reducedMotion: value);
  void completeOnboarding(MediaPermissionState permission) => state = state.copyWith(
        onboardingComplete: true,
        permissionState: permission,
      );
  void setPermissionState(MediaPermissionState permission) =>
      state = state.copyWith(permissionState: permission);
  void setLibraryLoadState(LibraryLoadState loadState) =>
      state = state.copyWith(libraryLoadState: loadState);
  void setDiscoverOffline(bool offline) =>
      state = state.copyWith(discoverOffline: offline);
  void setAudioEffectsSupported(bool supported) =>
      state = state.copyWith(audioEffectsSupported: supported);
  void setGaplessPlayback(bool value) =>
      state = state.copyWith(gaplessPlayback: value);
  void setPauseOnUnplug(bool value) =>
      state = state.copyWith(pauseOnUnplug: value);

  Future<void> purchasePremium() async {
    state = state.copyWith(premiumState: PremiumPurchaseState.pending);
    await Future<void>.delayed(const Duration(milliseconds: 600));
    state = state.copyWith(premiumState: PremiumPurchaseState.purchased);
  }

  Future<void> restorePremium() async {
    state = state.copyWith(premiumState: PremiumPurchaseState.pending);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    state = state.copyWith(premiumState: PremiumPurchaseState.purchased);
  }

  void resetPremiumForTesting() =>
      state = state.copyWith(premiumState: PremiumPurchaseState.notPurchased);
}

final appSettingsProvider =
    NotifierProvider<AppSettingsNotifier, AppSettingsState>(
  AppSettingsNotifier.new,
);

@immutable
class LibraryState {
  const LibraryState({
    required this.tracks,
    required this.favoriteIds,
    required this.playlists,
    this.searchQuery = '',
    this.sortOrder = LibrarySortOrder.recentlyAdded,
    this.excludedFolders = const [],
  });

  final List<Track> tracks;
  final Set<String> favoriteIds;
  final List<Playlist> playlists;
  final String searchQuery;
  final LibrarySortOrder sortOrder;
  final List<String> excludedFolders;

  List<Track> get filteredTracks {
    final q = searchQuery.trim().toLowerCase();
    final visible = tracks.where((t) {
      if (excludedFolders.contains(t.folder)) return false;
      if (q.isEmpty) return true;
      return t.title.toLowerCase().contains(q) ||
          t.artist.toLowerCase().contains(q) ||
          t.album.toLowerCase().contains(q);
    }).toList();

    switch (sortOrder) {
      case LibrarySortOrder.recentlyAdded:
        return visible;
      case LibrarySortOrder.titleAsc:
        visible.sort((a, b) => a.title.compareTo(b.title));
        return visible;
      case LibrarySortOrder.artistAsc:
        visible.sort((a, b) => a.artist.compareTo(b.artist));
        return visible;
      case LibrarySortOrder.durationDesc:
        visible.sort((a, b) => b.duration.compareTo(a.duration));
        return visible;
    }
  }

  LibraryState copyWith({
    List<Track>? tracks,
    Set<String>? favoriteIds,
    List<Playlist>? playlists,
    String? searchQuery,
    LibrarySortOrder? sortOrder,
    List<String>? excludedFolders,
  }) {
    return LibraryState(
      tracks: tracks ?? this.tracks,
      favoriteIds: favoriteIds ?? this.favoriteIds,
      playlists: playlists ?? this.playlists,
      searchQuery: searchQuery ?? this.searchQuery,
      sortOrder: sortOrder ?? this.sortOrder,
      excludedFolders: excludedFolders ?? this.excludedFolders,
    );
  }
}

class LibraryNotifier extends Notifier<LibraryState> {
  @override
  LibraryState build() => const LibraryState(
        tracks: DevFixtures.tracks,
        favoriteIds: {'trk_1', 'trk_2', 'trk_7'},
        playlists: DevFixtures.playlists,
      );

  void toggleFavorite(String trackId) {
    final next = Set<String>.from(state.favoriteIds);
    if (!next.add(trackId)) {
      next.remove(trackId);
    }
    state = state.copyWith(favoriteIds: next);
  }

  Future<void> scanDeviceLibrary() async {
    final bridge = LibraryBridge();
    final hasPerm = await bridge.hasAudioPermission();
    if (!hasPerm) {
      final granted = await bridge.requestAudioPermission();
      if (!granted) {
        ref
            .read(appSettingsProvider.notifier)
            .setPermissionState(MediaPermissionState.denied);
        return;
      }
    }
    ref
        .read(appSettingsProvider.notifier)
        .setPermissionState(MediaPermissionState.granted);
    ref
        .read(appSettingsProvider.notifier)
        .setLibraryLoadState(LibraryLoadState.loading);
    final scanned = await bridge.scanMediaStore();
    if (scanned.isNotEmpty) {
      state = state.copyWith(tracks: scanned);
    }
    ref
        .read(appSettingsProvider.notifier)
        .setLibraryLoadState(
          state.tracks.isEmpty
              ? LibraryLoadState.empty
              : LibraryLoadState.ready,
        );
  }

  void setSearchQuery(String query) =>
      state = state.copyWith(searchQuery: query);

  void setSortOrder(LibrarySortOrder order) =>
      state = state.copyWith(sortOrder: order);

  void toggleExcludedFolder(String folder) {
    final next = List<String>.from(state.excludedFolders);
    if (next.contains(folder)) {
      next.remove(folder);
    } else {
      next.add(folder);
    }
    state = state.copyWith(excludedFolders: next);
  }

  void createPlaylist(String name, String description) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final created = Playlist(
      id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
      name: trimmed,
      description: description.trim().isEmpty
          ? 'Custom local playlist'
          : description.trim(),
      trackIds: const [],
      artworkSeed: trimmed,
    );
    state = state.copyWith(playlists: [...state.playlists, created]);
  }

  void addTrackToPlaylist(String playlistId, String trackId) {
    final updated = state.playlists.map((pl) {
      if (pl.id != playlistId || pl.trackIds.contains(trackId)) return pl;
      return pl.copyWith(trackIds: [...pl.trackIds, trackId]);
    }).toList();
    state = state.copyWith(playlists: updated);
  }

  void removeTrackFromPlaylist(String playlistId, String trackId) {
    final updated = state.playlists.map((pl) {
      if (pl.id != playlistId) return pl;
      return pl.copyWith(
        trackIds: pl.trackIds.where((id) => id != trackId).toList(),
      );
    }).toList();
    state = state.copyWith(playlists: updated);
  }
}

final libraryProvider = NotifierProvider<LibraryNotifier, LibraryState>(
  LibraryNotifier.new,
);

@immutable
class PlayerState {
  const PlayerState({
    required this.queue,
    this.currentIndex = 0,
    this.isPlaying = false,
    this.position = const Duration(minutes: 1, seconds: 42),
    this.shuffle = false,
    this.repeatMode = PlaybackRepeatMode.off,
    this.sleepTimerMinutes,
  });

  final List<Track> queue;
  final int currentIndex;
  final bool isPlaying;
  final Duration position;
  final bool shuffle;
  final PlaybackRepeatMode repeatMode;
  final int? sleepTimerMinutes;

  Track? get currentTrack =>
      (currentIndex >= 0 && currentIndex < queue.length)
          ? queue[currentIndex]
          : null;

  double get progress {
    final track = currentTrack;
    if (track == null || track.duration.inMilliseconds == 0) return 0;
    return (position.inMilliseconds / track.duration.inMilliseconds)
        .clamp(0.0, 1.0);
  }

  PlayerState copyWith({
    List<Track>? queue,
    int? currentIndex,
    bool? isPlaying,
    Duration? position,
    bool? shuffle,
    PlaybackRepeatMode? repeatMode,
    int? sleepTimerMinutes,
    bool clearSleepTimer = false,
  }) {
    return PlayerState(
      queue: queue ?? this.queue,
      currentIndex: currentIndex ?? this.currentIndex,
      isPlaying: isPlaying ?? this.isPlaying,
      position: position ?? this.position,
      shuffle: shuffle ?? this.shuffle,
      repeatMode: repeatMode ?? this.repeatMode,
      sleepTimerMinutes:
          clearSleepTimer ? null : (sleepTimerMinutes ?? this.sleepTimerMinutes),
    );
  }
}

class PlayerNotifier extends Notifier<PlayerState> {
  Timer? _ticker;
  final PlaybackBridge _bridge = PlaybackBridge();

  @override
  PlayerState build() {
    ref.onDispose(() => _ticker?.cancel());
    return PlayerState(queue: DevFixtures.tracks);
  }

  void _syncTicker() {
    _ticker?.cancel();
    if (!state.isPlaying || state.currentTrack == null) return;
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      final track = state.currentTrack;
      if (track == null) return;
      final nextPos = state.position + const Duration(seconds: 1);
      if (nextPos >= track.duration) {
        skipNext();
      } else {
        state = state.copyWith(position: nextPos);
      }
    });
  }

  void playTrack(Track track, {List<Track>? newQueue}) {
    final q = newQueue ?? state.queue;
    var idx = q.indexWhere((t) => t.id == track.id);
    List<Track> targetQueue = q;
    if (idx == -1) {
      targetQueue = [track, ...q];
      idx = 0;
    }
    state = state.copyWith(
      queue: targetQueue,
      currentIndex: idx,
      isPlaying: true,
      position: Duration.zero,
    );
    _bridge.setQueue(targetQueue, idx);
    _syncTicker();
  }

  void togglePlayPause() {
    if (state.currentTrack == null) return;
    final nextPlaying = !state.isPlaying;
    state = state.copyWith(isPlaying: nextPlaying);
    if (nextPlaying) {
      _bridge.play();
    } else {
      _bridge.pause();
    }
    _syncTicker();
  }

  void seek(Duration position) {
    final track = state.currentTrack;
    if (track == null) return;
    final clamped = Duration(
      milliseconds: position.inMilliseconds.clamp(0, track.duration.inMilliseconds),
    );
    state = state.copyWith(position: clamped);
    _bridge.seek(clamped);
  }

  void skipNext() {
    if (state.queue.isEmpty) return;
    final nextIdx = (state.currentIndex + 1) % state.queue.length;
    state = state.copyWith(
      currentIndex: nextIdx,
      position: Duration.zero,
    );
  }

  void skipPrevious() {
    if (state.queue.isEmpty) return;
    if (state.position.inSeconds > 3) {
      seek(Duration.zero);
      return;
    }
    final prevIdx =
        (state.currentIndex - 1 + state.queue.length) % state.queue.length;
    state = state.copyWith(
      currentIndex: prevIdx,
      position: Duration.zero,
    );
  }

  void toggleShuffle() => state = state.copyWith(shuffle: !state.shuffle);

  void cycleRepeatMode() {
    final next = switch (state.repeatMode) {
      PlaybackRepeatMode.off => PlaybackRepeatMode.all,
      PlaybackRepeatMode.all => PlaybackRepeatMode.one,
      PlaybackRepeatMode.one => PlaybackRepeatMode.off,
    };
    state = state.copyWith(repeatMode: next);
  }

  void reorderQueue(int oldIndex, int newIndex) {
    final list = List<Track>.from(state.queue);
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);

    var currentIdx = state.currentIndex;
    if (currentIdx == oldIndex) {
      currentIdx = newIndex;
    } else if (oldIndex < currentIdx && newIndex >= currentIdx) {
      currentIdx -= 1;
    } else if (oldIndex > currentIdx && newIndex <= currentIdx) {
      currentIdx += 1;
    }
    state = state.copyWith(queue: list, currentIndex: currentIdx);
  }

  void removeFromQueue(int index) {
    if (index < 0 || index >= state.queue.length) return;
    final list = List<Track>.from(state.queue)..removeAt(index);
    var nextIdx = state.currentIndex;
    if (list.isEmpty) {
      state = state.copyWith(
        queue: const [],
        currentIndex: 0,
        isPlaying: false,
        position: Duration.zero,
      );
      _syncTicker();
      return;
    }
    if (index < nextIdx) {
      nextIdx -= 1;
    } else if (nextIdx >= list.length) {
      nextIdx = list.length - 1;
    }
    state = state.copyWith(queue: list, currentIndex: nextIdx);
  }

  void clearQueue() {
    _ticker?.cancel();
    state = state.copyWith(
      queue: const [],
      currentIndex: 0,
      isPlaying: false,
      position: Duration.zero,
    );
  }

  void setSleepTimer(int? minutes) {
    state = state.copyWith(
      sleepTimerMinutes: minutes,
      clearSleepTimer: minutes == null,
    );
  }
}

final playerProvider = NotifierProvider<PlayerNotifier, PlayerState>(
  PlayerNotifier.new,
);

@immutable
class AudioStudioState {
  const AudioStudioState({
    this.eqEnabled = true,
    this.activePresetId = 'bass',
    this.bandsDb = const [6, 5, 4, 2, 0, -1, 0, 1, 2, 2],
    this.presets = DevFixtures.eqPresets,
    this.bassBoostEnabled = true,
    this.bassBoostStrength = 0.6,
    this.virtualizerEnabled = false,
  });

  final bool eqEnabled;
  final String activePresetId;
  final List<double> bandsDb;
  final List<EqPreset> presets;
  final bool bassBoostEnabled;
  final double bassBoostStrength;
  final bool virtualizerEnabled;

  AudioStudioState copyWith({
    bool? eqEnabled,
    String? activePresetId,
    List<double>? bandsDb,
    List<EqPreset>? presets,
    bool? bassBoostEnabled,
    double? bassBoostStrength,
    bool? virtualizerEnabled,
  }) {
    return AudioStudioState(
      eqEnabled: eqEnabled ?? this.eqEnabled,
      activePresetId: activePresetId ?? this.activePresetId,
      bandsDb: bandsDb ?? this.bandsDb,
      presets: presets ?? this.presets,
      bassBoostEnabled: bassBoostEnabled ?? this.bassBoostEnabled,
      bassBoostStrength: bassBoostStrength ?? this.bassBoostStrength,
      virtualizerEnabled: virtualizerEnabled ?? this.virtualizerEnabled,
    );
  }
}

class AudioStudioNotifier extends Notifier<AudioStudioState> {
  final AudioEffectsBridge _bridge = AudioEffectsBridge();

  @override
  AudioStudioState build() => const AudioStudioState();

  void toggleEq(bool enabled) {
    state = state.copyWith(eqEnabled: enabled);
    _bridge.setEqEnabled(enabled);
  }

  void selectPreset(EqPreset preset) {
    state = state.copyWith(
      activePresetId: preset.id,
      bandsDb: List<double>.from(preset.bandsDb),
    );
    for (var i = 0; i < preset.bandsDb.length; i++) {
      _bridge.setBandGain(i, preset.bandsDb[i]);
    }
  }

  void setBandGain(int index, double db) {
    final next = List<double>.from(state.bandsDb);
    final clamped = db.clamp(-12.0, 12.0);
    next[index] = clamped;
    state = state.copyWith(activePresetId: 'custom', bandsDb: next);
    _bridge.setBandGain(index, clamped);
  }

  void toggleBassBoost(bool enabled) {
    state = state.copyWith(bassBoostEnabled: enabled);
    _bridge.setBassBoost(enabled, state.bassBoostStrength);
  }

  void setBassBoostStrength(double strength) {
    final clamped = strength.clamp(0.0, 1.0);
    state = state.copyWith(bassBoostStrength: clamped);
    _bridge.setBassBoost(state.bassBoostEnabled, clamped);
  }

  void toggleVirtualizer(bool enabled) {
    state = state.copyWith(virtualizerEnabled: enabled);
    _bridge.setVirtualizer(enabled);
  }

  void reset() {
    state = state.copyWith(
      activePresetId: 'flat',
      bandsDb: List<double>.filled(10, 0),
      bassBoostEnabled: false,
      bassBoostStrength: 0.0,
      virtualizerEnabled: false,
    );
  }

  void saveCustomPreset(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final created = EqPreset(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      name: trimmed,
      bandsDb: List<double>.from(state.bandsDb),
      isCustom: true,
    );
    state = state.copyWith(
      presets: [...state.presets, created],
      activePresetId: created.id,
    );
  }
}

final audioStudioProvider =
    NotifierProvider<AudioStudioNotifier, AudioStudioState>(
  AudioStudioNotifier.new,
);

final wapCentralClientProvider = Provider<WapCentralClient>((ref) {
  return WapCentralClient();
});
