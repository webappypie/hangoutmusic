import 'package:flutter/foundation.dart';

/// An internet-radio station from the Radio Browser community directory.
///
/// Stations are community data: Hangout is a directory and player for the
/// station's own stream. It never records, re-hosts or modifies the audio.
@immutable
class RadioStation {
  const RadioStation({
    required this.uuid,
    required this.name,
    required this.streamUrl,
    this.homepage = '',
    this.faviconUrl = '',
    this.tags = const [],
    this.countryCode = '',
    this.country = '',
    this.state = '',
    this.languages = const [],
    this.codec = '',
    this.bitrateKbps = 0,
    this.isHls = false,
    this.lastCheckOk = true,
    this.sslError = false,
    this.votes = 0,
    this.clickCount = 0,
    this.clickTrend = 0,
  });

  final String uuid;
  final String name;
  final String streamUrl;
  final String homepage;
  final String faviconUrl;
  final List<String> tags;
  final String countryCode;
  final String country;
  final String state;
  final List<String> languages;
  final String codec;
  final int bitrateKbps;
  final bool isHls;
  final bool lastCheckOk;
  final bool sslError;
  final int votes;
  final int clickCount;
  final int clickTrend;

  static final _uuidPattern = RegExp(r'^[0-9a-fA-F-]{36}$');
  static final _httpPattern = RegExp(r'^https?://', caseSensitive: false);

  /// Codecs Media3 ExoPlayer plays on every supported Android version.
  static const playableCodecs = {'MP3', 'AAC', 'AAC+', 'OGG', 'OPUS', 'FLAC'};

  bool get isPlayableCodec =>
      isHls || codec.isEmpty || playableCodecs.contains(codec.toUpperCase());

  /// A station we are willing to show: valid identity, http(s) stream,
  /// last provider health check passed, and a codec we can decode.
  bool get isUsable =>
      _uuidPattern.hasMatch(uuid) &&
      _httpPattern.hasMatch(streamUrl) &&
      lastCheckOk &&
      isPlayableCodec;

  bool get isSecureStream => streamUrl.toLowerCase().startsWith('https://');

  /// Approximate mobile data per hour at the advertised bitrate.
  /// 128 kbps ≈ 57.6 MB/h. Unknown bitrate returns null rather than a guess.
  double? get megabytesPerHour =>
      bitrateKbps > 0 ? bitrateKbps * 3600 / 8 / 1000 : null;

  String get primaryLanguage => languages.isEmpty ? '' : languages.first;

  /// Short descriptor such as "Jazz · Hindi · AAC 64k".
  String get descriptor {
    final parts = <String>[
      if (tags.isNotEmpty) _titleCase(tags.first),
      if (languages.isNotEmpty) _titleCase(languages.first),
      if (codec.isNotEmpty) bitrateKbps > 0 ? '$codec ${bitrateKbps}k' : codec,
    ];
    return parts.join(' · ');
  }

  /// Where the station says it is. Never claims more precision than the data has.
  String get placeLabel {
    if (state.isNotEmpty && country.isNotEmpty) return '$state, $country';
    if (country.isNotEmpty) return country;
    return countryCode;
  }

  static String _titleCase(String s) => s.isEmpty
      ? s
      : s
            .split(' ')
            .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
            .join(' ');

  static List<String> _splitList(Object? value) => (value?.toString() ?? '')
      .split(',')
      .map((s) => s.trim().toLowerCase())
      .where((s) => s.isNotEmpty)
      .take(8)
      .toList(growable: false);

  static int _int(Object? v) =>
      v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? 0;

  /// Parses a raw Radio Browser `/json/stations/*` object.
  /// Returns null for entries that fail basic validation.
  static RadioStation? fromRadioBrowser(Map<String, dynamic> raw) {
    final uuid = (raw['stationuuid'] ?? '').toString();
    final resolved = (raw['url_resolved'] ?? '').toString();
    final url = resolved.isNotEmpty ? resolved : (raw['url'] ?? '').toString();
    if (!_uuidPattern.hasMatch(uuid) || !_httpPattern.hasMatch(url)) {
      return null;
    }
    final favicon = (raw['favicon'] ?? '').toString();
    final homepage = (raw['homepage'] ?? '').toString();
    final name = (raw['name'] ?? '').toString().trim();
    return RadioStation(
      uuid: uuid.toLowerCase(),
      name: name.isEmpty ? 'Unnamed station' : name,
      streamUrl: url,
      homepage: _httpPattern.hasMatch(homepage) ? homepage : '',
      // Only https artwork: avoids mixed-content and cleartext image fetches.
      faviconUrl: favicon.toLowerCase().startsWith('https://') ? favicon : '',
      tags: _splitList(raw['tags']),
      countryCode: (raw['countrycode'] ?? '').toString().toUpperCase(),
      country: (raw['country'] ?? '').toString(),
      state: (raw['state'] ?? '').toString().trim(),
      languages: _splitList(raw['language']),
      codec: (raw['codec'] ?? '').toString().toUpperCase(),
      bitrateKbps: _int(raw['bitrate']),
      isHls: _int(raw['hls']) == 1,
      lastCheckOk: _int(raw['lastcheckok']) == 1,
      sslError: _int(raw['ssl_error']) == 1,
      votes: _int(raw['votes']),
      clickCount: _int(raw['clickcount']),
      clickTrend: _int(raw['clicktrend']),
    );
  }

  /// Parses the normalized WAPCentral `/radio/stations/search` shape.
  static RadioStation? fromWapCentral(Map<String, dynamic> raw) {
    return fromRadioBrowser({
      'stationuuid': raw['stationUuid'],
      'url_resolved': raw['streamUrl'],
      'name': raw['name'],
      'homepage': raw['homepage'],
      'favicon': raw['faviconUrl'],
      'tags': (raw['tags'] as List?)?.join(','),
      'countrycode': raw['countryCode'],
      'country': raw['country'],
      'state': raw['state'],
      'language': (raw['languages'] as List?)?.join(','),
      'codec': raw['codec'],
      'bitrate': raw['bitrateKbps'],
      'hls': raw['isHls'] == true ? 1 : 0,
      'lastcheckok': raw['lastCheckOk'] == true ? 1 : 0,
      'ssl_error': raw['sslError'] == true ? 1 : 0,
      'votes': raw['votes'],
      'clickcount': raw['clickCount'],
      'clicktrend': raw['clickTrend'],
    });
  }

  Map<String, dynamic> toJson() => {
    'stationuuid': uuid,
    'name': name,
    'url_resolved': streamUrl,
    'homepage': homepage,
    'favicon': faviconUrl,
    'tags': tags.join(','),
    'countrycode': countryCode,
    'country': country,
    'state': state,
    'language': languages.join(','),
    'codec': codec,
    'bitrate': bitrateKbps,
    'hls': isHls ? 1 : 0,
    'lastcheckok': lastCheckOk ? 1 : 0,
    'ssl_error': sslError ? 1 : 0,
    'votes': votes,
    'clickcount': clickCount,
    'clicktrend': clickTrend,
  };

  @override
  bool operator ==(Object other) => other is RadioStation && other.uuid == uuid;

  @override
  int get hashCode => uuid.hashCode;
}

@immutable
class RadioCountry {
  const RadioCountry({
    required this.code,
    required this.name,
    required this.stationCount,
  });

  final String code;
  final String name;
  final int stationCount;

  Map<String, dynamic> toJson() => {
    'iso_3166_1': code,
    'name': name,
    'stationcount': stationCount,
  };

  static RadioCountry? fromJson(Map<String, dynamic> raw) {
    final code = (raw['iso_3166_1'] ?? raw['code'] ?? '')
        .toString()
        .toUpperCase();
    if (!RegExp(r'^[A-Z]{2}$').hasMatch(code)) return null;
    final count = raw['stationcount'] ?? raw['stationCount'];
    return RadioCountry(
      code: code,
      name: (raw['name'] ?? code).toString(),
      stationCount: count is num ? count.toInt() : int.tryParse('$count') ?? 0,
    );
  }
}

/// A Radio Browser search. Every query hides stations the provider marked broken.
@immutable
class RadioQuery {
  const RadioQuery({
    this.name,
    this.countryCode,
    this.state,
    this.language,
    this.tag,
    this.order = RadioOrder.votes,
    this.limit = 30,
    this.offset = 0,
  });

  final String? name;
  final String? countryCode;
  final String? state;
  final String? language;
  final String? tag;
  final RadioOrder order;
  final int limit;
  final int offset;

  RadioQuery copyWith({
    String? name,
    String? countryCode,
    String? state,
    String? language,
    String? tag,
    RadioOrder? order,
    int? limit,
    int? offset,
  }) => RadioQuery(
    name: name ?? this.name,
    countryCode: countryCode ?? this.countryCode,
    state: state ?? this.state,
    language: language ?? this.language,
    tag: tag ?? this.tag,
    order: order ?? this.order,
    limit: limit ?? this.limit,
    offset: offset ?? this.offset,
  );

  Map<String, String> toQueryParameters() {
    final p = <String, String>{
      if (name != null && name!.trim().isNotEmpty) 'name': name!.trim(),
      if (countryCode != null && countryCode!.isNotEmpty)
        'countrycode': countryCode!.toUpperCase(),
      if (state != null && state!.isNotEmpty) 'state': state!,
      if (language != null && language!.isNotEmpty)
        'language': language!.toLowerCase(),
      if (tag != null && tag!.isNotEmpty) 'tag': tag!.toLowerCase(),
      'order': order.apiName,
      'reverse': order == RadioOrder.name ? 'false' : 'true',
      'hidebroken': 'true',
      'limit': '${limit.clamp(1, 100)}',
      'offset': '${offset.clamp(0, 5000)}',
    };
    final sorted = p.keys.toList()..sort();
    return {for (final k in sorted) k: p[k]!};
  }

  /// Canonical cache key; identical searches share one cache entry.
  String get cacheKey => Uri(queryParameters: toQueryParameters()).query;
}

enum RadioOrder {
  votes('votes'),
  clickCount('clickcount'),
  clickTrend('clicktrend'),
  name('name'),
  bitrate('bitrate');

  const RadioOrder(this.apiName);
  final String apiName;
}

/// Outcome of a catalog fetch, so the UI can be honest about freshness.
enum RadioDataFreshness { live, cached, staleOffline }

@immutable
class RadioResult<T> {
  const RadioResult(this.data, this.freshness, {this.fetchedAt});

  final T data;
  final RadioDataFreshness freshness;
  final DateTime? fetchedAt;
}

class RadioUnavailableException implements Exception {
  const RadioUnavailableException(this.message);
  final String message;

  @override
  String toString() => 'RadioUnavailableException: $message';
}
