import 'dart:async';

import '../persistence/prefs_store.dart';
import 'radio_browser_client.dart';
import 'radio_models.dart';

/// Source of station data. The default is the Radio Browser API directly;
/// [WapCentralRadioSource] can be enabled when the WAPCentral `radio` service
/// is authorized for this app.
abstract interface class RadioCatalogSource {
  Future<List<RadioStation>> search(RadioQuery query);
  Future<List<RadioCountry>> countries();
}

class DirectRadioBrowserSource implements RadioCatalogSource {
  DirectRadioBrowserSource(this.client);
  final RadioBrowserClient client;

  @override
  Future<List<RadioStation>> search(RadioQuery query) => client.search(query);

  @override
  Future<List<RadioCountry>> countries() => client.countries();
}

/// Station catalog with an on-device cache so the app stays useful offline.
///
/// * Fresh cache (< [ttl]) is served without a network call.
/// * Expired cache is refreshed; if the refresh fails, the stale copy is
///   returned and flagged [RadioDataFreshness.staleOffline] so the UI can say so.
/// * Radio Browser data carries no restriction on caching; the cache is bounded.
class RadioRepository {
  RadioRepository({
    required this.source,
    required this.store,
    required this.client,
    this.ttl = const Duration(hours: 6),
    this.countriesTtl = const Duration(days: 3),
    this.maxCachedQueries = 40,
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now;

  final RadioCatalogSource source;
  final PrefsStore store;
  final RadioBrowserClient client;
  final Duration ttl;
  final Duration countriesTtl;
  final int maxCachedQueries;
  final DateTime Function() _now;

  static const _searchPrefix = 'radio.cache.search.';
  static const _countriesKey = 'radio.cache.countries';

  Future<RadioResult<List<RadioStation>>> search(
    RadioQuery query, {
    bool forceRefresh = false,
  }) async {
    final key = '$_searchPrefix${query.cacheKey}';
    final cached = _readCache(key);
    if (!forceRefresh && cached != null && !_expired(cached.$2, ttl)) {
      return RadioResult(
        _decodeStations(cached.$1),
        RadioDataFreshness.cached,
        fetchedAt: cached.$2,
      );
    }
    try {
      final stations = await source.search(query);
      await _writeCache(key, stations.map((s) => s.toJson()).toList());
      return RadioResult(stations, RadioDataFreshness.live, fetchedAt: _now());
    } catch (e) {
      if (cached != null) {
        return RadioResult(
          _decodeStations(cached.$1),
          RadioDataFreshness.staleOffline,
          fetchedAt: cached.$2,
        );
      }
      rethrow;
    }
  }

  Future<RadioResult<List<RadioCountry>>> countries() async {
    final cached = _readCache(_countriesKey);
    if (cached != null && !_expired(cached.$2, countriesTtl)) {
      return RadioResult(
        _decodeCountries(cached.$1),
        RadioDataFreshness.cached,
        fetchedAt: cached.$2,
      );
    }
    try {
      final list = await source.countries();
      await store.setJson(_countriesKey, {
        'at': _now().toIso8601String(),
        'data': list.map((c) => c.toJson()).toList(),
      });
      return RadioResult(list, RadioDataFreshness.live, fetchedAt: _now());
    } catch (e) {
      if (cached != null) {
        return RadioResult(
          _decodeCountries(cached.$1),
          RadioDataFreshness.staleOffline,
          fetchedAt: cached.$2,
        );
      }
      rethrow;
    }
  }

  /// Best-effort click registration on the provider; never throws.
  Future<void> registerPlay(RadioStation station) =>
      client.countClick(station.uuid);

  bool _expired(DateTime at, Duration maxAge) => _now().difference(at) > maxAge;

  (List<dynamic>, DateTime)? _readCache(String key) {
    final json = store.getJson(key);
    if (json is! Map) return null;
    final at = DateTime.tryParse('${json['at']}');
    final data = json['data'];
    if (at == null || data is! List) return null;
    return (data, at);
  }

  Future<void> _writeCache(String key, List<Object?> data) async {
    final keys = store.keysWithPrefix(_searchPrefix).toList();
    if (keys.length >= maxCachedQueries && !keys.contains(key)) {
      // Evict the oldest entry.
      keys.sort((a, b) {
        final ta = _readCache(a)?.$2 ?? DateTime(1970);
        final tb = _readCache(b)?.$2 ?? DateTime(1970);
        return ta.compareTo(tb);
      });
      await store.remove(keys.first);
    }
    await store.setJson(key, {'at': _now().toIso8601String(), 'data': data});
  }

  static List<RadioStation> _decodeStations(List<dynamic> raw) => raw
      .whereType<Map>()
      .map((m) => RadioStation.fromRadioBrowser(Map<String, dynamic>.from(m)))
      .whereType<RadioStation>()
      .toList();

  static List<RadioCountry> _decodeCountries(List<dynamic> raw) => raw
      .whereType<Map>()
      .map((m) => RadioCountry.fromJson(Map<String, dynamic>.from(m)))
      .whereType<RadioCountry>()
      .toList();
}
