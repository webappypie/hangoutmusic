import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// WAPCentral identity for Hangout Music (see the WAPCentral integration guide).
///
/// The X-App-Key is supplied at build time
/// (`--dart-define-from-file=dart_defines/wapcentral.json`) and never logged.
/// Without it, every WAPCentral feature stays hidden and the app works
/// normally.
abstract final class WapCentralConfig {
  static const appId = 'app_1796034286191';
  static const origin = 'https://wapcentral.webappypie.com';
  static const platformBaseUrl = '$origin/api/platform/v1';
  static const appKey = String.fromEnvironment('WAP_APP_KEY');
  static const appVersion = '1.2.0';

  static bool get hasKey => appKey.isNotEmpty;

  /// WAPCentral signs promotion payloads RS256 with a Cloud KMS key whose
  /// private half never leaves KMS; Hangout only verifies with this public
  /// key (JWK n/e, by `keyId`). Unsigned or tampered payloads are ignored.
  static const promoVerificationKeys = <String, ({String n, String e})>{
    'promo-signing-v1': (
      n: 'va88no_7vAasyxGBgnjl5x2Xd_upZ0jpvWHwebfi2R9xy6loMOlUtODPocyIl4ufrMKKGgCnPUA7LmyKqL_NAnAN7TsqW2GcBdGChBmEpcrLFZ1P7_fDqWBetRL8kSiRRR7fQHhEU9ibw-jnvEUsofboS_x0-gpy0Zt1yJZQ5F8A-4gZMU03-cqMFE08d5Oyu1OVDHrq2FWaKLpOYcMmtorLujUFXQx6Ntox40H0M0AN3knquobYgTtuGbSrL9f9mPy3kCp-6swqWsVzapppF8gBz-zaXtB1wgmJChGy89NI1SMSZE8CbKhltgnJUg-DzwMc7_hgH9lshisi2x1OYw',
      e: 'AQAB',
    ),
  };
}

@immutable
class ServiceStatusData {
  const ServiceStatusData({
    required this.enabled,
    required this.title,
    required this.message,
    required this.buttonText,
    required this.destinationUrl,
  });

  final bool enabled;
  final String title;
  final String message;
  final String buttonText;
  final String destinationUrl;

  factory ServiceStatusData.failOpen() => const ServiceStatusData(
    enabled: true,
    title: '',
    message: '',
    buttonText: '',
    destinationUrl: '',
  );

  factory ServiceStatusData.fromJson(Map<String, dynamic> json) {
    String str(Object? v, String fallback) =>
        v is String && v.trim().isNotEmpty ? v : fallback;
    return ServiceStatusData(
      enabled: json['enabled'] is bool ? json['enabled'] as bool : true,
      title: str(json['title'], 'Service Notice'),
      message: str(
        json['message'],
        'We are currently performing scheduled maintenance.',
      ),
      buttonText: str(json['buttonText'], 'Learn More'),
      destinationUrl: str(json['destinationUrl'], 'https://webappypie.com'),
    );
  }
}

/// WAPCentral Platform client following the documented integration contract.
///
/// Every call fails soft: offline, timeouts, 4xx/5xx and malformed JSON all
/// return a neutral value. Local playback never waits on or depends on it.
class WapCentralClient {
  WapCentralClient({
    http.Client? httpClient,
    this.baseUrl = WapCentralConfig.platformBaseUrl,
    this.appId = WapCentralConfig.appId,
    this.appKey = WapCentralConfig.appKey,
    this.timeout = const Duration(seconds: 8),
  }) : _http = httpClient ?? http.Client();

  final http.Client _http;
  final String baseUrl;
  final String appId;
  final String appKey;
  final Duration timeout;

  bool get isConfigured => appKey.isNotEmpty;

  Map<String, String> get _headers => {
    'X-App-Id': appId,
    if (appKey.isNotEmpty) 'X-App-Key': appKey,
    'Accept': 'application/json',
  };

  Map<String, String> get _jsonHeaders => {
    ..._headers,
    'Content-Type': 'application/json',
  };

  Future<bool> checkHealth() async {
    try {
      final res = await _http
          .get(Uri.parse('$baseUrl/health'), headers: _headers)
          .timeout(timeout);
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<ServiceStatusData> checkServiceStatus() async {
    try {
      final res = await _http
          .get(
            Uri.parse('$baseUrl/apps/$appId/service-status'),
            headers: _headers,
          )
          .timeout(timeout);

      if (res.statusCode == 200) {
        final body = json.decode(res.body);
        if (body is Map<String, dynamic> &&
            body['success'] == true &&
            body['data'] is Map<String, dynamic>) {
          return ServiceStatusData.fromJson(
            body['data'] as Map<String, dynamic>,
          );
        }
      }
      return ServiceStatusData.failOpen();
    } catch (e) {
      // Never log X-App-Key or auth headers.
      debugPrint('WAPCentral service-status unavailable (fail-open)');
      return ServiceStatusData.failOpen();
    }
  }

  /// The app's notification feed for [deviceId] (`GET /notifications`,
  /// response `data.items`). Null when WAPCentral could not be reached, so
  /// callers can tell "offline" from "nothing new".
  Future<List<Map<String, dynamic>>?> fetchNotifications(
    String deviceId, {
    int limit = 50,
  }) async {
    if (!isConfigured) return null;
    try {
      final uri = Uri.parse('$baseUrl/notifications').replace(
        queryParameters: {'deviceId': deviceId, 'limit': '$limit'},
      );
      final res = await _http.get(uri, headers: _headers).timeout(timeout);
      if (res.statusCode != 200) return null;
      final body = json.decode(res.body);
      if (body is! Map || body['success'] != true) return null;
      final data = body['data'];
      final items = data is Map ? data['items'] : data;
      if (items is! List) return const [];
      return items
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
    } catch (_) {
      debugPrint('WAPCentral notification feed unavailable');
      return null;
    }
  }

  Future<bool> markNotificationRead(String id, String deviceId) =>
      _post('/notifications/${Uri.encodeComponent(id)}/read', {
        'deviceId': deviceId,
      });

  Future<bool> markAllNotificationsRead(String deviceId) =>
      _post('/notifications/read-all', {'deviceId': deviceId});

  /// Registers this install's FCM token so WAPCentral can push to it.
  Future<bool> registerDevice({
    required String deviceId,
    required String fcmToken,
    String? language,
    String? timezone,
  }) => _post('/notifications/devices/register', {
    'deviceId': deviceId,
    'fcmToken': fcmToken,
    'platform': 'android',
    'appVersion': WapCentralConfig.appVersion,
    'language': ?language,
    'timezone': ?timezone,
  });

  Future<bool> _post(String path, Map<String, Object?> body) async {
    if (!isConfigured) return false;
    try {
      final res = await _http
          .post(
            Uri.parse('$baseUrl$path'),
            headers: _jsonHeaders,
            body: json.encode(body),
          )
          .timeout(timeout);
      return res.statusCode == 200 || res.statusCode == 201;
    } catch (_) {
      return false;
    }
  }
}
