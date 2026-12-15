import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:hangout_music/core/location/location_context.dart';
import 'package:hangout_music/core/models/music_models.dart';
import 'package:hangout_music/core/persistence/prefs_store.dart';
import 'package:hangout_music/core/platform/android_bridges.dart';
import 'package:hangout_music/core/radio/radio_browser_client.dart';
import 'package:hangout_music/core/radio/radio_models.dart';
import 'package:hangout_music/core/radio/radio_repository.dart';
import 'package:hangout_music/core/state/hangout_providers.dart';
import 'package:hangout_music/core/state/radio_providers.dart';
import 'package:hangout_music/core/studio/studio_bridge.dart';
import 'package:hangout_music/core/studio/studio_providers.dart';
import 'package:hangout_music/core/services/wapcentral_client.dart';

/// Deterministic, syntactically valid Radio Browser UUID for test station [n].
String uuidFor(int n) =>
    '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

/// TEST FIXTURE station. Never used by production code.
RadioStation station(
  int n, {
  String? name,
  String countryCode = 'IN',
  String country = 'India',
  String state = '',
  List<String> languages = const ['hindi'],
  List<String> tags = const ['pop'],
  String codec = 'MP3',
  int bitrate = 128,
  int votes = 10,
  bool lastCheckOk = true,
  String url = 'https://stream.example.invalid/live',
}) => RadioStation(
  uuid: uuidFor(n),
  name: name ?? 'Test Station $n',
  streamUrl: url,
  countryCode: countryCode,
  country: country,
  state: state,
  languages: languages,
  tags: tags,
  codec: codec,
  bitrateKbps: bitrate,
  votes: votes,
  lastCheckOk: lastCheckOk,
);

/// Catalog source driven by a function so tests can model any provider state.
class FakeRadioSource implements RadioCatalogSource {
  FakeRadioSource(this.onSearch, {this.countryList = const []});

  FutureOr<List<RadioStation>> Function(RadioQuery q) onSearch;
  List<RadioCountry> countryList;
  final List<RadioQuery> queries = [];
  bool failCountries = false;

  @override
  Future<List<RadioStation>> search(RadioQuery query) async {
    queries.add(query);
    return onSearch(query);
  }

  @override
  Future<List<RadioCountry>> countries() async {
    if (failCountries) throw const RadioUnavailableException('offline');
    return countryList;
  }
}

/// Playback bridge that records commands and lets tests emit native events.
class FakePlaybackBridge extends PlaybackBridge {
  FakePlaybackBridge({this.accepts = true});

  final bool accepts;
  final controller = StreamController<NativePlaybackEvent>.broadcast();
  final List<String> calls = [];

  void emit(NativePlaybackEvent e) => controller.add(e);

  @override
  Stream<NativePlaybackEvent> get events => controller.stream;

  @override
  Future<bool> setQueue(List<Track> tracks, int startIndex) async {
    calls.add('setQueue:${tracks[startIndex].id}');
    return accepts;
  }

  @override
  Future<bool> playStream({
    required String id,
    required String url,
    required String title,
    required String subtitle,
    String? artworkUrl,
    bool isHls = false,
  }) async {
    calls.add('playStream:$id');
    return accepts;
  }

  @override
  Future<void> play() async => calls.add('play');
  @override
  Future<void> pause() async => calls.add('pause');
  @override
  Future<void> stop() async => calls.add('stop');
  @override
  Future<void> skipNext() async => calls.add('skipNext');
  @override
  Future<void> skipPrevious() async => calls.add('skipPrevious');
  @override
  Future<void> seek(Duration position) async =>
      calls.add('seek:${position.inSeconds}');
  @override
  Future<void> setShuffle(bool enabled) async => calls.add('shuffle:$enabled');
  @override
  Future<void> setVolume(double volume) async =>
      calls.add('volume:${volume.toStringAsFixed(2)}');
  @override
  Future<void> setRepeatMode(PlaybackRepeatMode mode) async =>
      calls.add('repeat:${mode.name}');
}

class FakeLocationBridge extends LocationBridge {
  FakeLocationBridge(this.result);
  DeviceLocationResult result;
  int calls = 0;

  @override
  Future<DeviceLocationResult> resolveApproximateArea() async {
    calls++;
    return result;
  }
}

/// Standard overrides: in-memory storage, no native player, fake catalog.
List<Override> testOverrides({
  PrefsStore? store,
  FakeRadioSource? source,
  PlaybackBridge? bridge,
  LocationBridge? locationBridge,
  DateTime? now,
  bool native = false,
  bool wireStationListener = true,
  List<Uri>? clickLog,
  WapCentralClient? wapClient,
}) {
  final fixed = now ?? DateTime(2026, 11, 30, 21, 30); // Monday evening
  return [
    prefsStoreProvider.overrideWithValue(store ?? PrefsStore.memory()),
    nativePlaybackAvailableProvider.overrideWithValue(native),
    studioBridgeProvider.overrideWithValue(FakeStudioBridge()),
    // No WAPCentral traffic in tests.
    wapCentralClientProvider.overrideWithValue(
      wapClient ??
          WapCentralClient(
            appKey: '',
            httpClient: MockClient((_) async => http.Response('{}', 503)),
          ),
    ),
    radioCatalogSourceProvider.overrideWithValue(
      source ?? FakeRadioSource((_) => const []),
    ),
    // Never touch the network or DNS in tests; record click-count calls.
    radioClientProvider.overrideWith(
      (ref) => RadioBrowserClient(
        resolver: () async => ['test.api.radio-browser.info'],
        httpClient: MockClient((req) async {
          clickLog?.add(req.url);
          return http.Response('{"ok":true}', 200);
        }),
      ),
    ),
    playbackBridgeProvider.overrideWithValue(
      bridge ?? FakePlaybackBridge(accepts: false),
    ),
    if (locationBridge != null)
      locationBridgeProvider.overrideWithValue(locationBridge),
    clockProvider.overrideWithValue(() => fixed),
    if (wireStationListener)
      stationListenerProvider.overrideWith(
        (ref) => ref.watch(stationListenerImplProvider),
      ),
  ];
}

/// A store with the onboarding already finished and a manual location.
PrefsStore onboardedStore({
  String countryCode = 'IN',
  String countryName = 'India',
  String region = '',
}) {
  final store = PrefsStore.memory();
  store.setJson('settings.v1', {
    'onboardingComplete': true,
    'themeMode': 'dark',
    'palette': 'midnight',
  });
  store.setJson('location.v1', {
    'source': 'manual',
    'countryCode': countryCode,
    'countryName': countryName,
    'region': region,
  });
  return store;
}

/// Audio Studio without the native engine: no exports, analysis fails cleanly.
class FakeStudioBridge extends StudioBridge {
  final List<StudioExport> exports = [];

  @override
  Future<List<StudioExport>> listExports() async => List.of(exports);

  @override
  Future<Waveform> analyze(
    String uri, {
    int buckets = 600,
    void Function(double)? onProgress,
  }) async => Waveform(
    duration: const Duration(minutes: 3),
    peaks: List.generate(buckets, (i) => (i % 17) / 17),
  );
}
