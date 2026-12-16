import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/eq_defaults.dart';
import '../models/music_models.dart';
import '../models/player_style.dart';
import '../library/recording_filter.dart';
import '../persistence/prefs_store.dart';
import '../platform/android_bridges.dart';
import '../radio/radio_models.dart';
import '../services/billing_gateway.dart';
import '../services/wapcentral_client.dart';
import '../../design_system/tokens.dart';

/// On-device key/value store. Overridden in `main()` with the opened store.
final prefsStoreProvider = Provider<PrefsStore>((ref) => PrefsStore.memory());

/// Whether a native Android player is attached. Tests override with false.
final nativePlaybackAvailableProvider = Provider<bool>((ref) => true);

/// Native playback bridge. Tests inject a fake to drive player events.
final playbackBridgeProvider = Provider<PlaybackBridge>(
  (ref) => PlaybackBridge(),
);

// ---------------------------------------------------------------------------
// Settings
// ---------------------------------------------------------------------------

/// Names of the free trials a rewarded ad can unlock.
abstract final class RewardKeys {
  static String theme(HangoutPalette p) => 'theme:${p.name}';
  static String player(PlayerStyle s) => 'player:${s.name}';
  static const sleepExtras = 'sleepExtras';
  static const adFree = 'adFree';

  /// One rewarded ad: everything Premium for an hour (Home card).
  static const premiumPass = 'premiumPass';
}

@immutable
class AppSettingsState {
  const AppSettingsState({
    this.themeMode = ThemeMode.dark,
    this.palette = HangoutPalette.midnight,
    this.reducedMotion = false,
    this.onboardingComplete = false,
    this.permissionState = MediaPermissionState.notRequested,
    this.libraryLoadState = LibraryLoadState.idle,
    this.audioEffectsSupported = true,
    this.premiumState = PremiumPurchaseState.notPurchased,
    this.gaplessPlayback = true,
    this.pauseOnUnplug = true,
    this.usageAnalytics = true,
    this.hideRecordings = true,
    this.playerStyle = PlayerStyle.classic,
    this.trials = const {},
    this.exportCredits = 0,
  });

  final ThemeMode themeMode;
  final HangoutPalette palette;
  final bool reducedMotion;
  final bool onboardingComplete;
  final MediaPermissionState permissionState;
  final LibraryLoadState libraryLoadState;
  final bool audioEffectsSupported;
  final PremiumPurchaseState premiumState;
  final bool gaplessPlayback;
  final bool pauseOnUnplug;

  /// Anonymous usage statistics (Google Analytics for Firebase). Opt-out.
  final bool usageAnalytics;

  /// Hide voice notes, call/voice recordings and chat-app audio from the
  /// library (they stay on the phone). On by default.
  final bool hideRecordings;

  /// Chosen Now Playing look (Premium styles need Premium).
  final PlayerStyle playerStyle;

  /// Free trials earned by watching a rewarded ad: key → end time.
  /// Keys come from [RewardKeys].
  final Map<String, DateTime> trials;

  /// Lossless (WAV / 256 kbps) Studio exports earned with rewarded ads.
  final int exportCredits;

  bool get isPremium => premiumState == PremiumPurchaseState.purchased;

  bool hasTrial(String key, [DateTime? now]) {
    final end = trials[key];
    return end != null && end.isAfter(now ?? DateTime.now());
  }

  /// The 1-hour Premium pass earned with a rewarded ad is running.
  bool get premiumPassActive => hasTrial(RewardKeys.premiumPass);

  /// Every Premium perk is unlocked right now: bought Premium or the pass.
  /// [isPremium] stays "bought" only (billing, banners, promotions).
  bool get premiumAccess => isPremium || premiumPassActive;

  bool canUseTheme(HangoutPalette p) =>
      !p.premium || premiumAccess || hasTrial(RewardKeys.theme(p));

  bool canUsePlayer(PlayerStyle s) =>
      !s.premium || premiumAccess || hasTrial(RewardKeys.player(s));

  /// Custom length, "end of this song" and fade-out.
  bool get sleepExtras => premiumAccess || hasTrial(RewardKeys.sleepExtras);

  /// Lossless exports: Premium (or the pass), or a credit earned with an ad.
  bool get losslessExport => premiumAccess || exportCredits > 0;

  /// No third-party ads: a rewarded ad-free hour or the Premium pass.
  bool get adFreeNow => hasTrial(RewardKeys.adFree) || premiumPassActive;

  /// The style actually shown: falls back to Classic when neither Premium
  /// nor a trial covers it.
  PlayerStyle get effectivePlayerStyle =>
      canUsePlayer(playerStyle) ? playerStyle : PlayerStyle.classic;

  /// The palette actually drawn: a Premium theme falls back to Midnight when
  /// neither Premium (refund, other account) nor a trial covers it.
  HangoutPalette get effectivePalette =>
      canUseTheme(palette) ? palette : HangoutPalette.midnight;

  AppSettingsState copyWith({
    ThemeMode? themeMode,
    HangoutPalette? palette,
    bool? reducedMotion,
    bool? onboardingComplete,
    MediaPermissionState? permissionState,
    LibraryLoadState? libraryLoadState,
    bool? audioEffectsSupported,
    PremiumPurchaseState? premiumState,
    bool? gaplessPlayback,
    bool? pauseOnUnplug,
    bool? usageAnalytics,
    bool? hideRecordings,
    PlayerStyle? playerStyle,
    Map<String, DateTime>? trials,
    int? exportCredits,
  }) {
    return AppSettingsState(
      themeMode: themeMode ?? this.themeMode,
      palette: palette ?? this.palette,
      reducedMotion: reducedMotion ?? this.reducedMotion,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      permissionState: permissionState ?? this.permissionState,
      libraryLoadState: libraryLoadState ?? this.libraryLoadState,
      audioEffectsSupported:
          audioEffectsSupported ?? this.audioEffectsSupported,
      premiumState: premiumState ?? this.premiumState,
      gaplessPlayback: gaplessPlayback ?? this.gaplessPlayback,
      pauseOnUnplug: pauseOnUnplug ?? this.pauseOnUnplug,
      usageAnalytics: usageAnalytics ?? this.usageAnalytics,
      hideRecordings: hideRecordings ?? this.hideRecordings,
      playerStyle: playerStyle ?? this.playerStyle,
      trials: trials ?? this.trials,
      exportCredits: exportCredits ?? this.exportCredits,
    );
  }
}

/// Billing is not configured until a Play Console product exists. Overridable
/// in tests with a fake gateway.
final billingGatewayProvider = Provider<BillingGateway?>((ref) => null);

class AppSettingsNotifier extends Notifier<AppSettingsState> {
  static const _key = 'settings.v1';

  PrefsStore get _store => ref.read(prefsStoreProvider);

  @override
  AppSettingsState build() {
    ref.onDispose(() => _trialTimer?.cancel());
    final json = ref.read(prefsStoreProvider).getJson(_key);
    if (json is! Map) return const AppSettingsState();
    if (json['trials'] is Map && (json['trials'] as Map).isNotEmpty) {
      Future.microtask(_scheduleTrialRefresh);
    }
    return AppSettingsState(
      themeMode: ThemeMode.values.firstWhere(
        (m) => m.name == json['themeMode'],
        orElse: () => ThemeMode.dark,
      ),
      palette: HangoutPalette.values.firstWhere(
        (p) => p.name == json['palette'],
        orElse: () => HangoutPalette.midnight,
      ),
      reducedMotion: json['reducedMotion'] == true,
      onboardingComplete: json['onboardingComplete'] == true,
      gaplessPlayback: json['gaplessPlayback'] != false,
      pauseOnUnplug: json['pauseOnUnplug'] != false,
      usageAnalytics: json['usageAnalytics'] != false,
      hideRecordings: json['hideRecordings'] != false,
      playerStyle: PlayerStyle.values.firstWhere(
        (p) => p.name == json['playerStyle'],
        orElse: () => PlayerStyle.classic,
      ),
      trials: {
        if (json['trials'] is Map)
          for (final e in (json['trials'] as Map).entries)
            '${e.key}': ?DateTime.tryParse('${e.value}'),
      },
      exportCredits: json['exportCredits'] as int? ?? 0,
      // Cached Play entitlement; re-verified with Play by refreshEntitlement().
      premiumState: json['premium'] == true
          ? PremiumPurchaseState.purchased
          : PremiumPurchaseState.notPurchased,
    );
  }

  void _persist() => _store.setJson(_key, {
    'themeMode': state.themeMode.name,
    'palette': state.palette.name,
    'reducedMotion': state.reducedMotion,
    'onboardingComplete': state.onboardingComplete,
    'gaplessPlayback': state.gaplessPlayback,
    'pauseOnUnplug': state.pauseOnUnplug,
    'usageAnalytics': state.usageAnalytics,
    'hideRecordings': state.hideRecordings,
    'playerStyle': state.playerStyle.name,
    'trials': {
      for (final e in state.trials.entries)
        if (e.value.isAfter(DateTime.now())) e.key: e.value.toIso8601String(),
    },
    'exportCredits': state.exportCredits,
    'premium': state.isPremium,
  });

  void _update(AppSettingsState next) {
    state = next;
    _persist();
  }

  void setThemeMode(ThemeMode mode) => _update(state.copyWith(themeMode: mode));

  /// False (and nothing changes) for a Premium theme without Premium.
  bool setPalette(HangoutPalette palette) {
    if (!state.canUseTheme(palette)) return false;
    _update(state.copyWith(palette: palette));
    return true;
  }

  void setReducedMotion(bool value) =>
      _update(state.copyWith(reducedMotion: value));
  void completeOnboarding(MediaPermissionState permission) => _update(
    state.copyWith(onboardingComplete: true, permissionState: permission),
  );
  void setPermissionState(MediaPermissionState permission) =>
      state = state.copyWith(permissionState: permission);
  void setLibraryLoadState(LibraryLoadState loadState) =>
      state = state.copyWith(libraryLoadState: loadState);
  void setAudioEffectsSupported(bool supported) =>
      state = state.copyWith(audioEffectsSupported: supported);
  void setGaplessPlayback(bool value) =>
      _update(state.copyWith(gaplessPlayback: value));
  void setPauseOnUnplug(bool value) =>
      _update(state.copyWith(pauseOnUnplug: value));
  void setUsageAnalytics(bool value) =>
      _update(state.copyWith(usageAnalytics: value));

  /// False (and nothing changes) for a Premium style without Premium.
  bool setPlayerStyle(PlayerStyle style) {
    if (!state.canUsePlayer(style)) return false;
    _update(state.copyWith(playerStyle: style));
    return true;
  }

  // -- Rewarded-ad trials ----------------------------------------------------

  Timer? _trialTimer;

  /// Unlocks [key] until [length] from now (extends a running trial).
  void grantTrial(String key, Duration length) {
    final now = DateTime.now();
    final current = state.trials[key];
    final from = current != null && current.isAfter(now) ? current : now;
    _update(state.copyWith(trials: {...state.trials, key: from.add(length)}));
    _scheduleTrialRefresh();
  }

  void grantExportCredit() =>
      _update(state.copyWith(exportCredits: state.exportCredits + 1));

  /// Uses one earned lossless export (no-op for Premium).
  void consumeExportCredit() {
    if (state.premiumAccess || state.exportCredits == 0) return;
    _update(state.copyWith(exportCredits: state.exportCredits - 1));
  }

  /// Re-emits the state when the next trial ends, so locked looks and ads
  /// come back on time without a restart.
  void _scheduleTrialRefresh() {
    _trialTimer?.cancel();
    final now = DateTime.now();
    final next = state.trials.values.where((t) => t.isAfter(now)).toList()
      ..sort();
    if (next.isEmpty) return;
    _trialTimer = Timer(next.first.difference(now), () {
      state = state.copyWith(
        trials: {
          for (final e in state.trials.entries)
            if (e.value.isAfter(DateTime.now())) e.key: e.value,
        },
      );
      _scheduleTrialRefresh();
    });
  }

  void setHideRecordings(bool value) =>
      _update(state.copyWith(hideRecordings: value));

  /// Purchases go through Google Play Billing only. Without a gateway (tests,
  /// non-Play builds) the honest answer is "unavailable": Premium is never
  /// granted without a purchase Play reports as owned.
  Future<void> purchasePremium() async {
    final gateway = ref.read(billingGatewayProvider);
    if (gateway == null) {
      state = state.copyWith(premiumState: PremiumPurchaseState.unavailable);
      return;
    }
    state = state.copyWith(premiumState: PremiumPurchaseState.pending);
    _applyPremium(await gateway.purchaseLifetime());
  }

  Future<void> restorePremium() async {
    final gateway = ref.read(billingGatewayProvider);
    if (gateway == null) {
      state = state.copyWith(premiumState: PremiumPurchaseState.unavailable);
      return;
    }
    state = state.copyWith(premiumState: PremiumPurchaseState.pending);
    final result = await gateway.restorePurchases();
    _applyPremium(
      result == PremiumPurchaseState.unavailable
          ? PremiumPurchaseState.unavailable
          : result,
    );
  }

  /// Startup check: Play is the source of truth. If Play can't be reached the
  /// cached entitlement stays as it was (offline users keep Premium).
  Future<void> refreshEntitlement() async {
    final gateway = ref.read(billingGatewayProvider);
    if (gateway == null) return;
    gateway.updates.listen(_applyPremium);
    final result = await gateway.queryEntitlement();
    if (result == PremiumPurchaseState.unavailable) return;
    if (result == PremiumPurchaseState.pending && state.isPremium) return;
    _applyPremium(result);
  }

  void _applyPremium(PremiumPurchaseState s) =>
      _update(state.copyWith(premiumState: s));
}

/// Localized Lifetime price from Google Play, when the product is available.
final premiumPriceProvider = FutureProvider<String?>((ref) async {
  final gateway = ref.watch(billingGatewayProvider);
  return gateway?.lifetimePrice();
});

final appSettingsProvider =
    NotifierProvider<AppSettingsNotifier, AppSettingsState>(
      AppSettingsNotifier.new,
    );

// ---------------------------------------------------------------------------
// Library
// ---------------------------------------------------------------------------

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

  /// Local tracks whose genre/title matches any keyword (for listening modes).
  List<Track> matching(List<String> keywords) {
    if (keywords.isEmpty) return const [];
    final keys = keywords.map((k) => k.toLowerCase()).toList();
    return tracks.where((t) {
      final hay = '${t.genre} ${t.album} ${t.title}'.toLowerCase();
      return keys.any(hay.contains);
    }).toList();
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
  static const _key = 'library.user.v1';

  /// Every scanned track; [LibraryState.tracks] is this minus hidden
  /// recordings, so turning the setting off needs no rescan.
  List<Track> _all = const [];

  List<Track> _visible(List<Track> all) =>
      ref.read(appSettingsProvider).hideRecordings
      ? all.where((t) => !isPersonalRecording(t)).toList()
      : all;

  @override
  LibraryState build() {
    ref.listen(
      appSettingsProvider.select((s) => s.hideRecordings),
      (_, _) => state = state.copyWith(tracks: _visible(_all)),
    );
    final json = ref.read(prefsStoreProvider).getJson(_key);
    if (json is! Map) {
      return const LibraryState(tracks: [], favoriteIds: {}, playlists: []);
    }
    final playlists = (json['playlists'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (m) => Playlist(
            id: '${m['id']}',
            name: '${m['name']}',
            description: '${m['description'] ?? ''}',
            trackIds: (m['trackIds'] as List? ?? const [])
                .map((e) => '$e')
                .toList(),
            artworkSeed: '${m['name']}',
          ),
        )
        .toList();
    return LibraryState(
      tracks: const [],
      favoriteIds: (json['favorites'] as List? ?? const [])
          .map((e) => '$e')
          .toSet(),
      playlists: playlists,
      excludedFolders: (json['excluded'] as List? ?? const [])
          .map((e) => '$e')
          .toList(),
    );
  }

  void _persist() => ref.read(prefsStoreProvider).setJson(_key, {
    'favorites': state.favoriteIds.toList(),
    'excluded': state.excludedFolders,
    'playlists': state.playlists
        .map(
          (p) => {
            'id': p.id,
            'name': p.name,
            'description': p.description,
            'trackIds': p.trackIds,
          },
        )
        .toList(),
  });

  /// Replaces tracks (used by the MediaStore scan and by tests).
  void setTracks(List<Track> tracks) {
    _all = tracks;
    state = state.copyWith(tracks: _visible(tracks));
  }

  void toggleFavorite(String trackId) {
    final next = Set<String>.from(state.favoriteIds);
    if (!next.add(trackId)) {
      next.remove(trackId);
    }
    state = state.copyWith(favoriteIds: next);
    _persist();
  }

  /// Scans only when audio permission is already granted (no prompt).
  Future<void> refreshIfPermitted() async {
    final bridge = LibraryBridge();
    if (await bridge.hasAudioPermission()) {
      await scanDeviceLibrary();
    } else {
      ref
          .read(appSettingsProvider.notifier)
          .setPermissionState(MediaPermissionState.notRequested);
    }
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
    final settings = ref.read(appSettingsProvider.notifier);
    settings.setPermissionState(MediaPermissionState.granted);
    settings.setLibraryLoadState(LibraryLoadState.loading);
    try {
      final scanned = await bridge.scanMediaStore();
      setTracks(scanned);
      settings.setLibraryLoadState(
        state.tracks.isEmpty ? LibraryLoadState.empty : LibraryLoadState.ready,
      );
    } catch (_) {
      settings.setLibraryLoadState(LibraryLoadState.error);
    }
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
    _persist();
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
    _persist();
  }

  void addTrackToPlaylist(String playlistId, String trackId) {
    final updated = state.playlists.map((pl) {
      if (pl.id != playlistId || pl.trackIds.contains(trackId)) return pl;
      return pl.copyWith(trackIds: [...pl.trackIds, trackId]);
    }).toList();
    state = state.copyWith(playlists: updated);
    _persist();
  }

  void removeTrackFromPlaylist(String playlistId, String trackId) {
    final updated = state.playlists.map((pl) {
      if (pl.id != playlistId) return pl;
      return pl.copyWith(
        trackIds: pl.trackIds.where((id) => id != trackId).toList(),
      );
    }).toList();
    state = state.copyWith(playlists: updated);
    _persist();
  }
}

final libraryProvider = NotifierProvider<LibraryNotifier, LibraryState>(
  LibraryNotifier.new,
);

// ---------------------------------------------------------------------------
// Player (local tracks + live radio through one Media3 session)
// ---------------------------------------------------------------------------

enum PlaybackStatus { idle, buffering, playing, paused, reconnecting, error }

@immutable
class PlayerState {
  const PlayerState({
    required this.queue,
    this.currentIndex = 0,
    this.isPlaying = false,
    this.position = Duration.zero,
    this.shuffle = false,
    this.repeatMode = PlaybackRepeatMode.off,
    this.sleepTimerMinutes,
    this.sleepTimerEndsAt,
    this.sleepAfterTrack = false,
    this.sleepFadeOut = false,
    this.station,
    this.status = PlaybackStatus.idle,
    this.liveTitle,
    this.errorMessage,
  });

  final List<Track> queue;
  final int currentIndex;
  final bool isPlaying;
  final Duration position;
  final bool shuffle;
  final PlaybackRepeatMode repeatMode;
  final int? sleepTimerMinutes;
  final DateTime? sleepTimerEndsAt;

  /// Premium: stop when the current song ends.
  final bool sleepAfterTrack;

  /// Premium: lower the volume over the last 30 s before the timer stops.
  final bool sleepFadeOut;

  bool get hasSleepTimer => sleepTimerEndsAt != null || sleepAfterTrack;

  /// Set while a live station is the active source.
  final RadioStation? station;
  final PlaybackStatus status;

  /// "Now playing" text broadcast by the station, if any.
  final String? liveTitle;
  final String? errorMessage;

  bool get isRadio => station != null;
  bool get hasMedia => station != null || currentTrack != null;

  Track? get currentTrack => station != null
      ? null
      : (currentIndex >= 0 && currentIndex < queue.length)
      ? queue[currentIndex]
      : null;

  double get progress {
    final track = currentTrack;
    if (track == null || track.duration.inMilliseconds == 0) return 0;
    return (position.inMilliseconds / track.duration.inMilliseconds).clamp(
      0.0,
      1.0,
    );
  }

  PlayerState copyWith({
    List<Track>? queue,
    int? currentIndex,
    bool? isPlaying,
    Duration? position,
    bool? shuffle,
    PlaybackRepeatMode? repeatMode,
    int? sleepTimerMinutes,
    DateTime? sleepTimerEndsAt,
    bool? sleepAfterTrack,
    bool? sleepFadeOut,
    bool clearSleepTimer = false,
    RadioStation? station,
    bool clearStation = false,
    PlaybackStatus? status,
    String? liveTitle,
    bool clearLiveTitle = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return PlayerState(
      queue: queue ?? this.queue,
      currentIndex: currentIndex ?? this.currentIndex,
      isPlaying: isPlaying ?? this.isPlaying,
      position: position ?? this.position,
      shuffle: shuffle ?? this.shuffle,
      repeatMode: repeatMode ?? this.repeatMode,
      sleepTimerMinutes: clearSleepTimer
          ? null
          : (sleepTimerMinutes ?? this.sleepTimerMinutes),
      sleepTimerEndsAt: clearSleepTimer
          ? null
          : (sleepTimerEndsAt ?? this.sleepTimerEndsAt),
      sleepAfterTrack: clearSleepTimer
          ? false
          : (sleepAfterTrack ?? this.sleepAfterTrack),
      sleepFadeOut: clearSleepTimer
          ? false
          : (sleepFadeOut ?? this.sleepFadeOut),
      station: clearStation ? null : (station ?? this.station),
      status: status ?? this.status,
      liveTitle: clearLiveTitle ? null : (liveTitle ?? this.liveTitle),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Called when a station starts or fails, so radio state (recents, failures,
/// click counting) can react without a circular dependency.
typedef StationListener = void Function(RadioStation station, bool failed);

final stationListenerProvider = Provider<StationListener?>((ref) => null);

class PlayerNotifier extends Notifier<PlayerState> {
  Timer? _ticker;
  Timer? _sleepTimer;
  Timer? _retryTimer;
  StreamSubscription<NativePlaybackEvent>? _events;
  late final PlaybackBridge _bridge = ref.read(playbackBridgeProvider);
  bool _nativeActive = false;
  int _retries = 0;

  /// Backoff between reconnect attempts for a dropped live stream.
  static const retryDelays = [
    Duration(seconds: 2),
    Duration(seconds: 5),
    Duration(seconds: 10),
  ];

  @override
  PlayerState build() {
    ref.onDispose(() {
      _ticker?.cancel();
      _sleepTimer?.cancel();
      _fadeTimer?.cancel();
      _retryTimer?.cancel();
      _events?.cancel();
    });
    if (ref.read(nativePlaybackAvailableProvider)) {
      try {
        _events = _bridge.events.listen(_onNativeEvent, onError: (_) {});
      } catch (_) {
        // No native player (tests / desktop).
      }
    }
    return const PlayerState(queue: []);
  }

  // -- Native events ---------------------------------------------------------

  void _onNativeEvent(NativePlaybackEvent e) {
    final station = state.station;
    if (station != null) {
      if (e.mediaId != null && e.mediaId != 'radio:${station.uuid}') return;
      if (e.hasError) {
        _handleStreamError(station, e.errorMessage ?? 'Stream error');
        return;
      }
      final status = e.state == 'buffering'
          ? (state.status == PlaybackStatus.reconnecting
                ? PlaybackStatus.reconnecting
                : PlaybackStatus.buffering)
          : e.isPlaying
          ? PlaybackStatus.playing
          : (e.state == 'idle' &&
                !e.isPlaying &&
                state.status == PlaybackStatus.error)
          ? PlaybackStatus.error
          : PlaybackStatus.paused;
      if (e.isPlaying && _retries > 0) _retries = 0;
      if (e.isPlaying) {
        ref.read(stationListenerProvider)?.call(station, false);
      }
      state = state.copyWith(
        isPlaying: e.isPlaying,
        status: status,
        liveTitle: e.streamTitle,
        clearLiveTitle: e.streamTitle == null,
        clearError: e.isPlaying,
      );
      return;
    }

    if (e.hasError) {
      state = state.copyWith(
        isPlaying: false,
        status: PlaybackStatus.error,
        errorMessage: 'This file could not be played.',
      );
      return;
    }
    var idx = state.currentIndex;
    if (e.mediaId != null) {
      final found = state.queue.indexWhere((t) => t.id == e.mediaId);
      if (found >= 0) idx = found;
    }
    if (state.sleepAfterTrack && idx != state.currentIndex && e.isPlaying) {
      // The song the user chose to end on has finished: stop here.
      _bridge.pause();
      state = state.copyWith(
        currentIndex: idx,
        isPlaying: false,
        status: PlaybackStatus.paused,
        clearSleepTimer: true,
      );
      return;
    }
    state = state.copyWith(
      currentIndex: idx,
      isPlaying: e.isPlaying,
      position: e.position,
      status: e.isPlaying
          ? PlaybackStatus.playing
          : (e.state == 'buffering'
                ? PlaybackStatus.buffering
                : PlaybackStatus.paused),
    );
  }

  void _handleStreamError(RadioStation station, String message) {
    if (_retries < retryDelays.length) {
      final delay = retryDelays[_retries++];
      state = state.copyWith(
        isPlaying: false,
        status: PlaybackStatus.reconnecting,
        errorMessage: 'Connection dropped. Reconnecting…',
      );
      _retryTimer?.cancel();
      _retryTimer = Timer(delay, () {
        if (state.station?.uuid == station.uuid) _startStream(station);
      });
      return;
    }
    _retries = 0;
    state = state.copyWith(
      isPlaying: false,
      status: PlaybackStatus.error,
      errorMessage: 'This station isn\'t responding right now.',
    );
    ref.read(stationListenerProvider)?.call(station, true);
  }

  // -- Local fallback ticker (only when no native player exists) -------------

  void _syncTicker() {
    _ticker?.cancel();
    if (_nativeActive || !state.isPlaying || state.currentTrack == null) return;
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

  // -- Commands ---------------------------------------------------------------

  Future<void> playTrack(Track track, {List<Track>? newQueue}) async {
    _retryTimer?.cancel();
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
      clearStation: true,
      clearLiveTitle: true,
      clearError: true,
      status: PlaybackStatus.buffering,
    );
    _nativeActive = await _bridge.setQueue(targetQueue, idx);
    if (!_nativeActive) {
      state = state.copyWith(status: PlaybackStatus.playing);
    }
    _syncTicker();
  }

  Future<void> playStation(RadioStation station) async {
    _ticker?.cancel();
    _retryTimer?.cancel();
    _retries = 0;
    state = state.copyWith(
      station: station,
      isPlaying: false,
      position: Duration.zero,
      status: PlaybackStatus.buffering,
      clearLiveTitle: true,
      clearError: true,
    );
    await _startStream(station);
  }

  Future<void> _startStream(RadioStation station) async {
    final subtitle = station.descriptor.isNotEmpty
        ? station.descriptor
        : station.placeLabel;
    _nativeActive = await _bridge.playStream(
      id: 'radio:${station.uuid}',
      url: station.streamUrl,
      title: station.name,
      subtitle: subtitle,
      artworkUrl: station.faviconUrl.isEmpty ? null : station.faviconUrl,
      isHls: station.isHls,
    );
    if (!_nativeActive && state.station?.uuid == station.uuid) {
      // No native player (tests/desktop): reflect the intent honestly.
      state = state.copyWith(isPlaying: true, status: PlaybackStatus.playing);
      ref.read(stationListenerProvider)?.call(station, false);
    }
  }

  void retryStation() {
    final s = state.station;
    if (s != null) playStation(s);
  }

  void togglePlayPause() {
    if (!state.hasMedia) return;
    final nextPlaying = !state.isPlaying;
    if (state.isRadio && state.status == PlaybackStatus.error) {
      retryStation();
      return;
    }
    state = state.copyWith(
      isPlaying: nextPlaying,
      status: nextPlaying ? PlaybackStatus.playing : PlaybackStatus.paused,
    );
    if (nextPlaying) {
      if (state.isRadio) {
        // Live streams resume at the live edge rather than a stale buffer.
        _startStream(state.station!);
      } else {
        _bridge.play();
      }
    } else {
      _bridge.pause();
    }
    _syncTicker();
  }

  void stopRadio() {
    _retryTimer?.cancel();
    _bridge.stop();
    state = state.copyWith(
      clearStation: true,
      isPlaying: false,
      status: PlaybackStatus.idle,
      clearLiveTitle: true,
      clearError: true,
    );
  }

  void seek(Duration position) {
    final track = state.currentTrack;
    if (track == null) return;
    final clamped = Duration(
      milliseconds: position.inMilliseconds.clamp(
        0,
        track.duration.inMilliseconds,
      ),
    );
    state = state.copyWith(position: clamped);
    _bridge.seek(clamped);
  }

  void skipNext() {
    if (state.isRadio || state.queue.isEmpty) return;
    if (_nativeActive) {
      _bridge.skipNext();
      return;
    }
    final nextIdx = (state.currentIndex + 1) % state.queue.length;
    state = state.copyWith(currentIndex: nextIdx, position: Duration.zero);
  }

  void skipPrevious() {
    if (state.isRadio || state.queue.isEmpty) return;
    if (state.position.inSeconds > 3) {
      seek(Duration.zero);
      return;
    }
    if (_nativeActive) {
      _bridge.skipPrevious();
      return;
    }
    final prevIdx =
        (state.currentIndex - 1 + state.queue.length) % state.queue.length;
    state = state.copyWith(currentIndex: prevIdx, position: Duration.zero);
  }

  void toggleShuffle() {
    state = state.copyWith(shuffle: !state.shuffle);
    _bridge.setShuffle(state.shuffle);
  }

  void cycleRepeatMode() {
    final next = switch (state.repeatMode) {
      PlaybackRepeatMode.off => PlaybackRepeatMode.all,
      PlaybackRepeatMode.all => PlaybackRepeatMode.one,
      PlaybackRepeatMode.one => PlaybackRepeatMode.off,
    };
    state = state.copyWith(repeatMode: next);
    _bridge.setRepeatMode(next);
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

  Timer? _fadeTimer;
  static const sleepFadeLength = Duration(seconds: 30);

  /// A real timer: pauses playback when it fires. With [fadeOut] (Premium)
  /// the volume eases down over the last 30 seconds first.
  void setSleepTimer(int? minutes, {bool fadeOut = false}) {
    _cancelSleep();
    if (minutes == null) {
      state = state.copyWith(clearSleepTimer: true);
      return;
    }
    final total = Duration(minutes: minutes);
    state = state
        .copyWith(clearSleepTimer: true)
        .copyWith(
          sleepTimerMinutes: minutes,
          sleepTimerEndsAt: DateTime.now().add(total),
          sleepFadeOut: fadeOut,
        );
    if (fadeOut && total > sleepFadeLength) {
      _sleepTimer = Timer(total - sleepFadeLength, _startFade);
    } else {
      _sleepTimer = Timer(total, _sleepNow);
    }
  }

  /// Premium: stop when the song playing now ends.
  void setSleepAfterCurrentTrack() {
    _cancelSleep();
    state = state
        .copyWith(clearSleepTimer: true)
        .copyWith(sleepAfterTrack: true);
  }

  void _startFade() {
    const steps = 30;
    var step = 0;
    _fadeTimer = Timer.periodic(
      Duration(milliseconds: sleepFadeLength.inMilliseconds ~/ steps),
      (t) {
        step++;
        _bridge.setVolume(1 - step / steps);
        if (step >= steps) {
          t.cancel();
          _sleepNow();
        }
      },
    );
  }

  void _sleepNow() {
    if (state.isPlaying) togglePlayPause();
    _fadeTimer?.cancel();
    // Restore full volume for the next time the user presses play.
    Future<void>.delayed(const Duration(milliseconds: 400), () {
      _bridge.setVolume(1);
    });
    state = state.copyWith(clearSleepTimer: true);
  }

  void _cancelSleep() {
    _sleepTimer?.cancel();
    if (_fadeTimer?.isActive ?? false) {
      _fadeTimer?.cancel();
      _bridge.setVolume(1);
    }
  }
}

final playerProvider = NotifierProvider<PlayerNotifier, PlayerState>(
  PlayerNotifier.new,
);

// ---------------------------------------------------------------------------
// Audio Studio
// ---------------------------------------------------------------------------

@immutable
class AudioStudioState {
  const AudioStudioState({
    this.eqEnabled = false,
    this.activePresetId = 'flat',
    this.bandsDb = const [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
    this.presets = EqDefaults.presets,
    this.bassBoostEnabled = false,
    this.bassBoostStrength = 0.4,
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

  static const _presetsKey = 'eq.presets.v1';

  @override
  AudioStudioState build() {
    final saved = ref.read(prefsStoreProvider).getJson(_presetsKey);
    final custom = saved is List
        ? saved
              .whereType<Map>()
              .map(
                (m) => EqPreset(
                  id: '${m['id']}',
                  name: '${m['name']}',
                  bandsDb: (m['bands'] as List? ?? const [])
                      .map((e) => (e as num).toDouble())
                      .toList(),
                  isCustom: true,
                ),
              )
              .where((p) => p.bandsDb.length == 10)
              .toList()
        : const <EqPreset>[];
    return AudioStudioState(presets: [...EqDefaults.presets, ...custom]);
  }

  void _persistPresets() => ref.read(prefsStoreProvider).setJson(_presetsKey, [
    for (final p in state.presets.where((p) => p.isCustom))
      {'id': p.id, 'name': p.name, 'bands': p.bandsDb},
  ]);

  void deleteCustomPreset(String id) {
    state = state.copyWith(
      presets: state.presets.where((p) => p.id != id || !p.isCustom).toList(),
      activePresetId: state.activePresetId == id ? 'custom' : null,
    );
    _persistPresets();
  }

  void toggleEq(bool enabled) {
    state = state.copyWith(eqEnabled: enabled);
    _bridge.setEqEnabled(enabled);
    if (enabled) _pushBands();
  }

  void _pushBands() {
    for (var i = 0; i < state.bandsDb.length; i++) {
      _bridge.setBandGain(i, state.bandsDb[i]);
    }
  }

  void selectPreset(EqPreset preset) {
    state = state.copyWith(
      activePresetId: preset.id,
      bandsDb: List<double>.from(preset.bandsDb),
    );
    _pushBands();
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
    _pushBands();
    _bridge.setBassBoost(false, 0);
    _bridge.setVirtualizer(false);
  }

  /// Premium: save the current curve as a named preset (kept on the phone).
  void saveCustomPreset(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    if (!ref.read(appSettingsProvider).premiumAccess) return;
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
    _persistPresets();
  }
}

final audioStudioProvider =
    NotifierProvider<AudioStudioNotifier, AudioStudioState>(
      AudioStudioNotifier.new,
    );

final wapCentralClientProvider = Provider<WapCentralClient>((ref) {
  return WapCentralClient();
});
