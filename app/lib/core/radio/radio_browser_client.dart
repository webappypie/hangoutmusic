import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:http/http.dart' as http;

import 'radio_models.dart';

/// Resolves the list of Radio Browser API host names.
typedef RadioServerResolver = Future<List<String>> Function();

/// Client for the Radio Browser API (https://docs.radio-browser.info/).
///
/// Follows the provider's documented rules:
/// * discover servers via DNS of `all.api.radio-browser.info` and reverse
///   lookups — no hard-coded server; `/json/servers` only as a fallback when
///   the device cannot resolve names;
/// * randomize the server order and retry the next server on failure;
/// * send a descriptive User-Agent;
/// * use `stationuuid` and `countrycode` (not deprecated fields);
/// * count a click via `/json/url/{uuid}` when the user starts a station.
class RadioBrowserClient {
  RadioBrowserClient({
    http.Client? httpClient,
    RadioServerResolver? resolver,
    Random? random,
    this.userAgent = defaultUserAgent,
    this.timeout = const Duration(seconds: 8),
  }) : _http = httpClient ?? http.Client(),
       _resolver = resolver ?? dnsResolver,
       _random = random ?? Random();

  static const defaultUserAgent =
      'Hangout/4.0.2 (Android; +https://webappypie.com/apps-products/hangoutmusic)';
  static const discoveryHost = 'all.api.radio-browser.info';
  static const _failureThreshold = 2;
  static const _circuitOpen = Duration(minutes: 2);
  static const _rediscoverAfter = Duration(hours: 1);

  final http.Client _http;
  final RadioServerResolver _resolver;
  final Random _random;
  final String userAgent;
  final Duration timeout;

  List<String> _servers = const [];
  DateTime? _discoveredAt;
  final Map<String, int> _failures = {};
  final Map<String, DateTime> _openUntil = {};
  Future<void>? _discovering;

  /// Visible for diagnostics and tests.
  List<String> get knownServers => List.unmodifiable(_servers);

  /// Official discovery: A/AAAA lookup, then reverse lookup for TLS host names.
  static Future<List<String>> dnsResolver() async {
    final hosts = <String>{};
    try {
      final addresses = await InternetAddress.lookup(discoveryHost)
          .timeout(const Duration(seconds: 5));
      for (final address in addresses) {
        try {
          final reversed = await address.reverse().timeout(
            const Duration(seconds: 4),
          );
          if (reversed.host.endsWith('.api.radio-browser.info')) {
            hosts.add(reversed.host);
          }
        } catch (_) {
          // Some networks block PTR lookups; handled by the fallback below.
        }
      }
    } catch (_) {
      // No DNS at all: the caller decides (offline).
    }
    return hosts.toList();
  }

  Future<void> _ensureServers() async {
    final fresh =
        _discoveredAt != null &&
        DateTime.now().difference(_discoveredAt!) < _rediscoverAfter;
    if (_servers.isNotEmpty && fresh) return;
    _discovering ??= _discover().whenComplete(() => _discovering = null);
    await _discovering;
  }

  Future<void> _discover() async {
    var hosts = await _resolver();
    if (hosts.isEmpty) {
      // Documented fallback for clients that cannot do reverse DNS.
      hosts = await _serversFromApi();
    }
    if (hosts.isNotEmpty) {
      _servers = hosts;
      _discoveredAt = DateTime.now();
    }
  }

  Future<List<String>> _serversFromApi() async {
    try {
      final res = await _http
          .get(Uri.https(discoveryHost, '/json/servers'), headers: _headers)
          .timeout(timeout);
      if (res.statusCode != 200) return const [];
      final body = jsonDecode(res.body);
      if (body is! List) return const [];
      return body
          .whereType<Map>()
          .map((m) => (m['name'] ?? '').toString())
          .where((n) => n.endsWith('.api.radio-browser.info'))
          .toSet()
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Map<String, String> get _headers => {
    'User-Agent': userAgent,
    'Accept': 'application/json',
  };

  List<String> _orderedServers() {
    final now = DateTime.now();
    final closed = _servers
        .where((s) => !(_openUntil[s]?.isAfter(now) ?? false))
        .toList();
    final pool = closed.isNotEmpty ? closed : List<String>.from(_servers);
    pool.shuffle(_random);
    return pool;
  }

  Future<Object?> _getJson(String path, [Map<String, String>? query]) async {
    await _ensureServers();
    if (_servers.isEmpty) {
      throw const RadioUnavailableException(
        'No Radio Browser server could be reached.',
      );
    }
    Object? lastError;
    for (final host in _orderedServers()) {
      try {
        final res = await _http
            .get(Uri.https(host, path, query), headers: _headers)
            .timeout(timeout);
        if (res.statusCode != 200) {
          throw HttpException('HTTP ${res.statusCode}');
        }
        _failures[host] = 0;
        _openUntil.remove(host);
        return jsonDecode(utf8.decode(res.bodyBytes));
      } catch (e) {
        lastError = e;
        final count = (_failures[host] ?? 0) + 1;
        _failures[host] = count;
        if (count >= _failureThreshold) {
          _openUntil[host] = DateTime.now().add(_circuitOpen);
        }
      }
    }
    throw RadioUnavailableException(
      'All Radio Browser servers failed: $lastError',
    );
  }

  Future<List<RadioStation>> search(RadioQuery query) async {
    final json = await _getJson(
      '/json/stations/search',
      query.toQueryParameters(),
    );
    return _parseStations(json);
  }

  Future<List<RadioStation>> byUuids(List<String> uuids) async {
    if (uuids.isEmpty) return const [];
    final json = await _getJson('/json/stations/byuuid', {
      'uuids': uuids.take(50).join(','),
    });
    return _parseStations(json);
  }

  Future<List<RadioCountry>> countries() async {
    final json = await _getJson('/json/countries', {
      'hidebroken': 'true',
      'order': 'stationcount',
      'reverse': 'true',
    });
    if (json is! List) return const [];
    return json
        .whereType<Map>()
        .map((m) => RadioCountry.fromJson(Map<String, dynamic>.from(m)))
        .whereType<RadioCountry>()
        .where((c) => c.stationCount > 0)
        .toList();
  }

  /// Registers a play with the directory, as the API documentation requests.
  /// Best-effort: a failure never blocks playback.
  Future<void> countClick(String stationUuid) async {
    try {
      await _getJson('/json/url/$stationUuid');
    } catch (_) {
      // Non-critical.
    }
  }

  static List<RadioStation> _parseStations(Object? json) {
    if (json is! List) return const [];
    final seen = <String>{};
    return json
        .whereType<Map>()
        .map((m) => RadioStation.fromRadioBrowser(Map<String, dynamic>.from(m)))
        .whereType<RadioStation>()
        .where((s) => s.isUsable && seen.add(s.uuid))
        .toList();
  }

  void close() => _http.close();
}
