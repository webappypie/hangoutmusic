import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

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
    return ServiceStatusData(
      enabled: json['enabled'] as bool? ?? true,
      title: json['title'] as String? ?? 'Service Notice',
      message: json['message'] as String? ??
          'We are currently performing scheduled maintenance.',
      buttonText: json['buttonText'] as String? ?? 'Learn More',
      destinationUrl:
          json['destinationUrl'] as String? ?? 'https://webappypie.com',
    );
  }
}

/// WAPCentral Platform client following the documented integration contract.
/// Fail-open on offline/network errors so local playback is never blocked.
class WapCentralClient {
  WapCentralClient({
    http.Client? httpClient,
    this.baseUrl = 'https://wapcentral.webappypie.com/api/platform/v1',
    this.appId = 'app_1796034286191',
    this.appKey = const String.fromEnvironment('WAP_APP_KEY'),
  }) : _http = httpClient ?? http.Client();

  final http.Client _http;
  final String baseUrl;
  final String appId;
  final String appKey;

  Map<String, String> get _headers => {
        'X-App-Id': appId,
        if (appKey.isNotEmpty) 'X-App-Key': appKey,
        'Accept': 'application/json',
      };

  Future<bool> checkHealth() async {
    try {
      final res = await _http
          .get(Uri.parse('$baseUrl/health'), headers: _headers)
          .timeout(const Duration(seconds: 5));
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
          .timeout(const Duration(seconds: 5));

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
      debugPrint('WAPCentral service-status check failed (fail-open): $e');
      return ServiceStatusData.failOpen();
    }
  }
}

/// Abstract gateway for WAPCentral Ads config (pending wap_ads_sdk / schema).
abstract class AdsConfigGateway {
  Future<bool> areAdsEnabled();
}

class SafeDisabledAdsGateway implements AdsConfigGateway {
  @override
  Future<bool> areAdsEnabled() async => false;
}
