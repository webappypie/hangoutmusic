import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hangout_music/core/context/listening_modes.dart';
import 'package:hangout_music/core/location/location_context.dart';
import 'package:hangout_music/core/persistence/prefs_store.dart';
import 'package:hangout_music/core/radio/radio_browser_client.dart';
import 'package:hangout_music/core/radio/radio_models.dart';
import 'package:hangout_music/core/radio/radio_repository.dart';
import 'package:hangout_music/core/radio/station_ranking.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/harness.dart';

Map<String, dynamic> rawStation(
  int n, {
  Map<String, dynamic> extra = const {},
}) => {
  'stationuuid': uuidFor(n),
  'name': 'Raw $n',
  'url': 'http://example.invalid/$n.pls',
  'url_resolved': 'http://example.invalid/$n',
  'favicon': 'https://example.invalid/$n.png',
  'tags': 'Pop, Hits',
  'countrycode': 'in',
  'country': 'India',
  'state': 'Maharashtra',
  'language': 'hindi,marathi',
  'codec': 'mp3',
  'bitrate': 128,
  'hls': 0,
  'lastcheckok': 1,
  'ssl_error': 0,
  'votes': 50,
  ...extra,
};

void main() {
  group('RadioStation parsing', () {
    test('parses Radio Browser fields and prefers url_resolved', () {
      final s = RadioStation.fromRadioBrowser(rawStation(1))!;
      expect(s.uuid, uuidFor(1));
      expect(s.streamUrl, 'http://example.invalid/1');
      expect(s.countryCode, 'IN');
      expect(s.tags, ['pop', 'hits']);
      expect(s.languages, ['hindi', 'marathi']);
      expect(s.codec, 'MP3');
      expect(s.isUsable, isTrue);
      expect(s.isSecureStream, isFalse);
      expect(s.megabytesPerHour, closeTo(57.6, 0.01));
      expect(s.placeLabel, 'Maharashtra, India');
    });

    test('rejects invalid uuids and non-http streams', () {
      expect(
        RadioStation.fromRadioBrowser(
          rawStation(1, extra: {'stationuuid': 'abc'}),
        ),
        isNull,
      );
      expect(
        RadioStation.fromRadioBrowser(
          rawStation(1, extra: {'url_resolved': 'rtsp://x', 'url': 'rtsp://x'}),
        ),
        isNull,
      );
    });

    test('drops non-https artwork to avoid cleartext image loads', () {
      final s = RadioStation.fromRadioBrowser(
        rawStation(1, extra: {'favicon': 'http://insecure.invalid/a.png'}),
      )!;
      expect(s.faviconUrl, isEmpty);
    });

    test('marks broken or undecodable stations unusable', () {
      expect(
        RadioStation.fromRadioBrowser(rawStation(1, extra: {'lastcheckok': 0}))!
            .isUsable,
        isFalse,
      );
      expect(
        RadioStation.fromRadioBrowser(rawStation(1, extra: {'codec': 'WMA'}))!
            .isUsable,
        isFalse,
      );
      expect(
        RadioStation.fromRadioBrowser(
          rawStation(1, extra: {'codec': 'WMA', 'hls': 1}),
        )!.isUsable,
        isTrue,
      );
    });

    test('round-trips through JSON and the WAPCentral shape', () {
      final s = RadioStation.fromRadioBrowser(rawStation(7))!;
      expect(RadioStation.fromRadioBrowser(s.toJson())!.streamUrl, s.streamUrl);
      final w = RadioStation.fromWapCentral({
        'stationUuid': uuidFor(9),
        'streamUrl': 'https://x.invalid/s',
        'name': 'W',
        'tags': ['jazz'],
        'languages': ['english'],
        'countryCode': 'GB',
        'lastCheckOk': true,
        'isHls': true,
      })!;
      expect(w.isHls, isTrue);
      expect(w.tags, ['jazz']);
    });

    test('query cache key is canonical and always hides broken stations', () {
      const a = RadioQuery(countryCode: 'in', tag: 'Jazz', limit: 500);
      final p = a.toQueryParameters();
      expect(p['hidebroken'], 'true');
      expect(p['countrycode'], 'IN');
      expect(p['tag'], 'jazz');
      expect(p['limit'], '100');
      expect(
        const RadioQuery(tag: 'jazz', countryCode: 'IN').cacheKey,
        const RadioQuery(countryCode: 'IN', tag: 'jazz').cacheKey,
      );
    });
  });

  group('RadioBrowserClient discovery and failover', () {
    test('uses discovered servers and fails over to the next one', () async {
      final hits = <String>[];
      final client = RadioBrowserClient(
        random: Random(1),
        resolver: () async => [
          'a.api.radio-browser.info',
          'b.api.radio-browser.info',
        ],
        httpClient: MockClient((req) async {
          hits.add(req.url.host);
          expect(req.headers['User-Agent'], startsWith('Hangout/'));
          if (req.url.host.startsWith('a.')) return http.Response('down', 503);
          return http.Response(jsonEncode([rawStation(1), rawStation(2)]), 200);
        }),
      );
      final stations = await client.search(const RadioQuery(countryCode: 'IN'));
      expect(stations, hasLength(2));
      expect(hits.last, 'b.api.radio-browser.info');
      expect(client.knownServers, hasLength(2));
    });

    test('falls back to /json/servers only when DNS yields nothing', () async {
      final paths = <String>[];
      final client = RadioBrowserClient(
        resolver: () async => const [],
        httpClient: MockClient((req) async {
          paths.add('${req.url.host}${req.url.path}');
          if (req.url.path == '/json/servers') {
            return http.Response(
              jsonEncode([
                {'name': 'de1.api.radio-browser.info'},
                {'name': 'evil.example.com'},
              ]),
              200,
            );
          }
          return http.Response(jsonEncode([rawStation(3)]), 200);
        }),
      );
      final stations = await client.search(const RadioQuery());
      expect(stations.single.uuid, uuidFor(3));
      expect(paths.first, 'all.api.radio-browser.info/json/servers');
      expect(client.knownServers, ['de1.api.radio-browser.info']);
    });

    test('throws RadioUnavailableException when every server fails', () async {
      final client = RadioBrowserClient(
        resolver: () async => ['a.api.radio-browser.info'],
        httpClient: MockClient((_) async => throw Exception('offline')),
      );
      expect(
        () => client.search(const RadioQuery()),
        throwsA(isA<RadioUnavailableException>()),
      );
    });

    test('deduplicates and filters unusable stations from responses', () async {
      final client = RadioBrowserClient(
        resolver: () async => ['a.api.radio-browser.info'],
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode([
              rawStation(1),
              rawStation(1),
              rawStation(2, extra: {'lastcheckok': 0}),
            ]),
            200,
          ),
        ),
      );
      final stations = await client.search(const RadioQuery());
      expect(stations.map((s) => s.uuid), [uuidFor(1)]);
    });

    test('click counting never throws', () async {
      final client = RadioBrowserClient(
        resolver: () async => ['a.api.radio-browser.info'],
        httpClient: MockClient((_) async => throw Exception('offline')),
      );
      await client.countClick(uuidFor(1));
    });
  });

  group('RadioRepository caching', () {
    late DateTime now;
    late FakeRadioSource source;
    late RadioRepository repo;

    setUp(() {
      now = DateTime(2026, 11, 30, 12);
      source = FakeRadioSource((_) => [station(1), station(2)]);
      repo = RadioRepository(
        source: source,
        store: PrefsStore.memory(),
        client: RadioBrowserClient(
          resolver: () async => const [],
          httpClient: MockClient((_) async => http.Response('[]', 200)),
        ),
        clock: () => now,
        maxCachedQueries: 2,
      );
    });

    test('serves fresh cache without a network call', () async {
      final first = await repo.search(const RadioQuery(countryCode: 'IN'));
      expect(first.freshness, RadioDataFreshness.live);
      final second = await repo.search(const RadioQuery(countryCode: 'IN'));
      expect(second.freshness, RadioDataFreshness.cached);
      expect(second.data, hasLength(2));
      expect(source.queries, hasLength(1));
    });

    test('returns stale data flagged offline when refresh fails', () async {
      await repo.search(const RadioQuery(countryCode: 'IN'));
      now = now.add(const Duration(hours: 7));
      source.onSearch = (_) => throw const RadioUnavailableException('offline');
      final r = await repo.search(const RadioQuery(countryCode: 'IN'));
      expect(r.freshness, RadioDataFreshness.staleOffline);
      expect(r.data, hasLength(2));
    });

    test('propagates errors when nothing is cached', () async {
      source.onSearch = (_) => throw const RadioUnavailableException('offline');
      expect(
        () => repo.search(const RadioQuery(countryCode: 'FR')),
        throwsA(isA<RadioUnavailableException>()),
      );
    });

    test('evicts the oldest cached query beyond the bound', () async {
      await repo.search(const RadioQuery(countryCode: 'IN'));
      now = now.add(const Duration(minutes: 1));
      await repo.search(const RadioQuery(countryCode: 'FR'));
      now = now.add(const Duration(minutes: 1));
      await repo.search(const RadioQuery(countryCode: 'DE'));
      expect(repo.store.keysWithPrefix('radio.cache.search.'), hasLength(2));
      source.onSearch = (_) => throw const RadioUnavailableException('offline');
      expect(
        () => repo.search(const RadioQuery(countryCode: 'IN')),
        throwsA(isA<RadioUnavailableException>()),
      );
    });
  });

  group('Transparent ranking', () {
    test(
      'region and language matches outrank raw popularity, with reasons',
      () {
        final ranked = rankStations(
          [
            station(1, name: 'Popular National', votes: 100000),
            station(
              2,
              name: 'Local',
              state: 'Maharashtra',
              languages: ['marathi'],
              votes: 5,
            ),
          ],
          const RankingSignals(
            region: 'Maharashtra',
            preferredLanguages: ['marathi'],
          ),
        );
        expect(ranked.first.station.name, 'Local');
        expect(
          ranked.first.reasons,
          containsAll(['Broadcasts from Maharashtra', 'In Marathi']),
        );
      },
    );

    test('hidden stations are removed; recently failed ones are demoted', () {
      final ranked = rankStations([
        station(1, votes: 1000),
        station(2, votes: 1000),
        station(3, votes: 1),
      ], RankingSignals(hiddenUuids: {uuidFor(1)}, failedUuids: {uuidFor(2)}));
      expect(ranked.map((r) => r.station.uuid), [uuidFor(3), uuidFor(2)]);
    });

    test('data saver prefers low-bitrate streams', () {
      final ranked = rankStations([
        station(1, name: 'HQ', bitrate: 320),
        station(2, name: 'Lite', bitrate: 48),
      ], const RankingSignals(dataSaver: true));
      expect(ranked.first.station.name, 'Lite');
    });

    test('collapses duplicate listings of the same station', () {
      final ranked = rankStations([
        station(1, name: 'SomaFM Groove Salad (128k MP3)', votes: 900),
        station(2, name: 'SomaFM Groove Salad', votes: 10),
        station(3, name: 'Groove FM 104'),
      ], const RankingSignals());
      expect(ranked.map((r) => r.station.uuid), [uuidFor(1), uuidFor(3)]);
      expect(
        normalizeStationName('Radio  Mirchi [HQ] 98.3'),
        'radio mirchi 98 3',
      );
    });
  });

  group('Location context', () {
    test('derives country from phone locale without permission', () {
      expect(LocationContext.fromPhoneRegion('en_IN').countryCode, 'IN');
      expect(LocationContext.fromPhoneRegion('pt-BR').countryCode, 'BR');
      expect(LocationContext.fromPhoneRegion('en_US.UTF-8').countryCode, 'US');
      expect(LocationContext.fromPhoneRegion('en').hasCountry, isFalse);
      expect(
        LocationContext.fromPhoneRegion('en_IN').source,
        LocationSource.phoneRegion,
      );
    });

    test('serialises without coordinates and rejects invalid codes', () {
      const ctx = LocationContext(
        source: LocationSource.device,
        countryCode: 'IN',
        region: 'Kerala',
        locality: 'Kochi',
      );
      final json = ctx.toJson();
      expect(json.keys, isNot(contains('latitude')));
      expect(json.keys, isNot(contains('longitude')));
      expect(LocationContext.fromJson(json).region, 'Kerala');
      expect(
        LocationContext.fromJson({'source': 'manual', 'countryCode': 'XYZ'})
            .source,
        LocationSource.none,
      );
      expect(ctx.shortLabel, 'Kerala, IN');
    });
  });

  group('Listening modes', () {
    test('suggests by local time and explains why', () {
      final morning = suggestModeFor(DateTime(2026, 11, 30, 7, 40)); // Monday
      expect(morning.mode, ListeningMode.morning);
      expect(morning.reason, "Suggested because it's 7:40 am");
      expect(
        suggestModeFor(DateTime(2026, 11, 30, 11)).mode,
        ListeningMode.focus,
      );
      expect(
        suggestModeFor(DateTime(2026, 12, 5, 11)).mode,
        ListeningMode.relax,
      ); // Saturday
      expect(
        suggestModeFor(DateTime(2026, 11, 30, 21, 30)).mode,
        ListeningMode.nightDrive,
      );
      expect(
        suggestModeFor(DateTime(2026, 11, 30, 1)).mode,
        ListeningMode.sleep,
      );
      expect(greetingFor(DateTime(2026, 11, 30, 18)), 'Good evening');
    });

    test('every mode is usable: tags or local radio', () {
      for (final m in ListeningMode.values) {
        expect(
          m.radioTags.isNotEmpty || m.prefersLocalRadio,
          isTrue,
          reason: m.name,
        );
      }
      expect(ListeningMode.sleep.suggestedSleepMinutes, 30);
    });
  });
}
