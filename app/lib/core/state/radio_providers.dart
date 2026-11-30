import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../context/listening_modes.dart';
import '../location/location_context.dart';
import '../radio/radio_browser_client.dart';
import '../radio/radio_models.dart';
import '../radio/radio_repository.dart';
import '../radio/station_ranking.dart';
import 'hangout_providers.dart';

// ---------------------------------------------------------------------------
// Infrastructure
// ---------------------------------------------------------------------------

final radioClientProvider = Provider<RadioBrowserClient>((ref) {
  final client = RadioBrowserClient();
  ref.onDispose(client.close);
  return client;
});

final radioCatalogSourceProvider = Provider<RadioCatalogSource>(
  (ref) => DirectRadioBrowserSource(ref.watch(radioClientProvider)),
);

final radioRepositoryProvider = Provider<RadioRepository>((ref) {
  return RadioRepository(
    source: ref.watch(radioCatalogSourceProvider),
    store: ref.watch(prefsStoreProvider),
    client: ref.watch(radioClientProvider),
  );
});

final locationBridgeProvider = Provider<LocationBridge>(
  (ref) => LocationBridge(),
);

/// Injectable clock so time-based suggestions are testable.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

// ---------------------------------------------------------------------------
// Location
// ---------------------------------------------------------------------------

class LocationNotifier extends Notifier<LocationContext> {
  static const _key = 'location.v1';

  @override
  LocationContext build() {
    final saved = LocationContext.fromJson(
      ref.read(prefsStoreProvider).getJson(_key),
    );
    if (saved.hasCountry) return saved;
    // First run: phone region gives a country without any permission.
    try {
      return LocationContext.fromPhoneRegion();
    } catch (_) {
      return const LocationContext.none();
    }
  }

  void _set(LocationContext next) {
    state = next;
    ref.read(prefsStoreProvider).setJson(_key, next.toJson());
  }

  void setManual({
    required String countryCode,
    required String countryName,
    String region = '',
  }) {
    _set(
      LocationContext(
        source: LocationSource.manual,
        countryCode: countryCode.toUpperCase(),
        countryName: countryName,
        region: region,
        updatedAt: DateTime.now(),
      ),
    );
  }

  /// One-shot approximate lookup, only after an explicit user action.
  Future<DeviceLocationResult> useDeviceArea() async {
    final result = await ref
        .read(locationBridgeProvider)
        .resolveApproximateArea();
    if (result is DeviceLocationFound) _set(result.context);
    return result;
  }

  /// Forget everything and fall back to the phone's region setting.
  void reset() {
    ref.read(prefsStoreProvider).remove(_key);
    state = LocationContext.fromPhoneRegion();
  }

  void fillCountryName(String name) {
    if (state.countryName.isEmpty && name.isNotEmpty) {
      _set(state.copyWith(countryName: name));
    }
  }
}

final locationProvider = NotifierProvider<LocationNotifier, LocationContext>(
  LocationNotifier.new,
);

// ---------------------------------------------------------------------------
// User radio state (on-device only)
// ---------------------------------------------------------------------------

@immutable
class RadioUserState {
  const RadioUserState({
    this.favorites = const [],
    this.recents = const [],
    this.hidden = const {},
    this.failedAt = const {},
    this.preferredLanguages = const [],
    this.dataSaver = false,
    this.dataNoticeSeen = false,
  });

  final List<RadioStation> favorites;
  final List<RadioStation> recents;
  final Set<String> hidden;
  final Map<String, DateTime> failedAt;
  final List<String> preferredLanguages;
  final bool dataSaver;
  final bool dataNoticeSeen;

  bool isFavorite(String uuid) => favorites.any((s) => s.uuid == uuid);

  /// Failures expire after a day so a flaky station gets another chance.
  Set<String> get recentlyFailed {
    final cutoff = DateTime.now().subtract(const Duration(hours: 24));
    return failedAt.entries
        .where((e) => e.value.isAfter(cutoff))
        .map((e) => e.key)
        .toSet();
  }

  RadioUserState copyWith({
    List<RadioStation>? favorites,
    List<RadioStation>? recents,
    Set<String>? hidden,
    Map<String, DateTime>? failedAt,
    List<String>? preferredLanguages,
    bool? dataSaver,
    bool? dataNoticeSeen,
  }) => RadioUserState(
    favorites: favorites ?? this.favorites,
    recents: recents ?? this.recents,
    hidden: hidden ?? this.hidden,
    failedAt: failedAt ?? this.failedAt,
    preferredLanguages: preferredLanguages ?? this.preferredLanguages,
    dataSaver: dataSaver ?? this.dataSaver,
    dataNoticeSeen: dataNoticeSeen ?? this.dataNoticeSeen,
  );
}

class RadioUserNotifier extends Notifier<RadioUserState> {
  static const _key = 'radio.user.v1';
  static const maxRecents = 20;

  @override
  RadioUserState build() {
    final json = ref.read(prefsStoreProvider).getJson(_key);
    if (json is! Map) return const RadioUserState();
    List<RadioStation> stations(Object? raw) => (raw as List? ?? const [])
        .whereType<Map>()
        .map((m) => RadioStation.fromRadioBrowser(Map<String, dynamic>.from(m)))
        .whereType<RadioStation>()
        .toList();
    final failed = <String, DateTime>{};
    final rawFailed = json['failedAt'];
    if (rawFailed is Map) {
      rawFailed.forEach((k, v) {
        final t = DateTime.tryParse('$v');
        if (t != null) failed['$k'] = t;
      });
    }
    return RadioUserState(
      favorites: stations(json['favorites']),
      recents: stations(json['recents']),
      hidden: (json['hidden'] as List? ?? const []).map((e) => '$e').toSet(),
      failedAt: failed,
      preferredLanguages: (json['languages'] as List? ?? const [])
          .map((e) => '$e')
          .toList(),
      dataSaver: json['dataSaver'] == true,
      dataNoticeSeen: json['dataNoticeSeen'] == true,
    );
  }

  void _commit(RadioUserState next) {
    state = next;
    ref.read(prefsStoreProvider).setJson(_key, {
      'favorites': next.favorites.map((s) => s.toJson()).toList(),
      'recents': next.recents.map((s) => s.toJson()).toList(),
      'hidden': next.hidden.toList(),
      'failedAt': next.failedAt.map((k, v) => MapEntry(k, v.toIso8601String())),
      'languages': next.preferredLanguages,
      'dataSaver': next.dataSaver,
      'dataNoticeSeen': next.dataNoticeSeen,
    });
  }

  void toggleFavorite(RadioStation station) {
    final exists = state.isFavorite(station.uuid);
    _commit(
      state.copyWith(
        favorites: exists
            ? state.favorites.where((s) => s.uuid != station.uuid).toList()
            : [station, ...state.favorites],
      ),
    );
  }

  void recordPlayed(RadioStation station) {
    final next = [
      station,
      ...state.recents.where((s) => s.uuid != station.uuid),
    ].take(maxRecents).toList();
    final failed = Map<String, DateTime>.from(state.failedAt)
      ..remove(station.uuid);
    _commit(state.copyWith(recents: next, failedAt: failed));
  }

  void recordFailed(RadioStation station) {
    _commit(
      state.copyWith(
        failedAt: {...state.failedAt, station.uuid: DateTime.now()},
      ),
    );
  }

  void hide(RadioStation station) {
    _commit(
      state.copyWith(
        hidden: {...state.hidden, station.uuid},
        favorites: state.favorites
            .where((s) => s.uuid != station.uuid)
            .toList(),
      ),
    );
  }

  void unhideAll() => _commit(state.copyWith(hidden: const {}));

  void clearRecents() => _commit(state.copyWith(recents: const []));

  void setDataSaver(bool value) => _commit(state.copyWith(dataSaver: value));

  void acknowledgeDataNotice() => _commit(state.copyWith(dataNoticeSeen: true));

  void toggleLanguage(String language) {
    final l = language.toLowerCase();
    final next = List<String>.from(state.preferredLanguages);
    next.contains(l) ? next.remove(l) : next.add(l);
    _commit(state.copyWith(preferredLanguages: next));
  }
}

final radioUserProvider = NotifierProvider<RadioUserNotifier, RadioUserState>(
  RadioUserNotifier.new,
);

/// Wires player outcomes into radio state: recents, failures and the
/// provider's click counter. Registered once by the app shell.
final stationListenerImplProvider = Provider<StationListener>((ref) {
  String? lastCounted;
  return (station, failed) {
    final user = ref.read(radioUserProvider.notifier);
    if (failed) {
      user.recordFailed(station);
      return;
    }
    if (lastCounted == station.uuid) return;
    lastCounted = station.uuid;
    user.recordPlayed(station);
    ref.read(radioRepositoryProvider).registerPlay(station);
  };
});

// ---------------------------------------------------------------------------
// Catalog views
// ---------------------------------------------------------------------------

enum LocalScope { region, country, none }

@immutable
class LocalStations {
  const LocalStations({
    required this.scope,
    required this.title,
    required this.stations,
    required this.freshness,
    this.regionHadTooFew = false,
  });

  final LocalScope scope;

  /// Honest heading: "On air in Maharashtra" only when stations really list
  /// that state; otherwise "On air in India".
  final String title;
  final List<RankedStation> stations;
  final RadioDataFreshness freshness;
  final bool regionHadTooFew;

  /// Languages present in these stations, most common first (regional discovery).
  List<String> get languages {
    final counts = <String, int>{};
    for (final r in stations) {
      for (final l in r.station.languages) {
        counts[l] = (counts[l] ?? 0) + 1;
      }
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.map((e) => e.key).take(8).toList();
  }
}

RankingSignals _signals(Ref ref, {List<String> modeTags = const []}) {
  final user = ref.watch(radioUserProvider);
  final loc = ref.watch(locationProvider);
  return RankingSignals(
    region: loc.region,
    preferredLanguages: user.preferredLanguages,
    favoriteUuids: user.favorites.map((s) => s.uuid).toSet(),
    hiddenUuids: user.hidden,
    failedUuids: user.recentlyFailed,
    dataSaver: user.dataSaver,
    modeTags: modeTags,
  );
}

const _minRegionalStations = 4;

final localStationsProvider = FutureProvider<LocalStations>((ref) async {
  final loc = ref.watch(locationProvider);
  final repo = ref.watch(radioRepositoryProvider);
  final signals = _signals(ref);
  if (!loc.hasCountry) {
    return const LocalStations(
      scope: LocalScope.none,
      title: 'Radio near you',
      stations: [],
      freshness: RadioDataFreshness.live,
    );
  }
  final countryLabel = loc.countryName.isNotEmpty
      ? loc.countryName
      : loc.countryCode;

  if (loc.hasRegion) {
    final regional = await repo.search(
      RadioQuery(countryCode: loc.countryCode, state: loc.region, limit: 40),
    );
    // Radio Browser's `state` filter is a substring match; keep exact matches.
    final exact = regional.data
        .where((s) => s.state.toLowerCase() == loc.region.toLowerCase())
        .toList();
    if (exact.length >= _minRegionalStations) {
      return LocalStations(
        scope: LocalScope.region,
        title: 'On air in ${loc.region}',
        stations: rankStations(exact, signals),
        freshness: regional.freshness,
      );
    }
  }
  final national = await repo.search(
    RadioQuery(countryCode: loc.countryCode, limit: 40),
  );
  if (national.data.isNotEmpty) {
    ref
        .read(locationProvider.notifier)
        .fillCountryName(national.data.first.country);
  }
  return LocalStations(
    scope: LocalScope.country,
    title: 'On air in $countryLabel',
    stations: rankStations(national.data, signals),
    freshness: national.freshness,
    regionHadTooFew: loc.hasRegion,
  );
});

@immutable
class ModeStations {
  const ModeStations(this.mode, this.stations, this.scopeLabel, this.freshness);
  final ListeningMode mode;
  final List<RankedStation> stations;
  final String scopeLabel;
  final RadioDataFreshness freshness;
}

/// Stations for a listening mode: the mode's tag within the user's country
/// first, then worldwide if the country has too few.
final modeStationsProvider = FutureProvider.family<ModeStations, ListeningMode>((
  ref,
  mode,
) async {
  if (mode == ListeningMode.localRadio) {
    final local = await ref.watch(localStationsProvider.future);
    return ModeStations(mode, local.stations, local.title, local.freshness);
  }
  final loc = ref.watch(locationProvider);
  final repo = ref.watch(radioRepositoryProvider);
  final signals = _signals(ref, modeTags: mode.radioTags);
  final tag = mode.primaryTag;
  if (loc.hasCountry && (mode.prefersLocalRadio || tag != null)) {
    final r = await repo.search(
      RadioQuery(
        countryCode: loc.countryCode,
        tag: mode.prefersLocalRadio ? null : tag,
        limit: 30,
      ),
    );
    if (r.data.length >= 6) {
      return ModeStations(
        mode,
        rankStations(r.data, signals),
        'In ${loc.countryName.isNotEmpty ? loc.countryName : loc.countryCode}',
        r.freshness,
      );
    }
  }
  final global = await repo.search(RadioQuery(tag: tag, limit: 30));
  final why = loc.hasCountry
      ? 'Worldwide · few ${mode.label} stations in ${loc.countryName.isNotEmpty ? loc.countryName : loc.countryCode}'
      : 'Worldwide';
  return ModeStations(
    mode,
    rankStations(global.data, signals),
    why,
    global.freshness,
  );
});

final globalTopProvider = FutureProvider<List<RankedStation>>((ref) async {
  final repo = ref.watch(radioRepositoryProvider);
  final r = await repo.search(const RadioQuery(limit: 24));
  return rankStations(r.data, _signals(ref));
});

final countriesProvider = FutureProvider<List<RadioCountry>>((ref) async {
  final r = await ref.watch(radioRepositoryProvider).countries();
  final list = r.data.where((c) => c.name.trim().isNotEmpty).toList()
    ..sort((a, b) => a.name.compareTo(b.name));
  return list;
});

/// Free-text / filtered search on the Radio screen.
final radioSearchProvider =
    FutureProvider.family<RadioResult<List<RankedStation>>, RadioQuery>((
      ref,
      query,
    ) async {
      final r = await ref.watch(radioRepositoryProvider).search(query);
      return RadioResult(
        rankStations(r.data, _signals(ref)),
        r.freshness,
        fetchedAt: r.fetchedAt,
      );
    });

/// The user's chosen mode (null = follow the time-of-day suggestion).
class SelectedModeNotifier extends Notifier<ListeningMode?> {
  @override
  ListeningMode? build() => null;
  void select(ListeningMode? mode) => state = mode;
}

final selectedModeProvider =
    NotifierProvider<SelectedModeNotifier, ListeningMode?>(
      SelectedModeNotifier.new,
    );
