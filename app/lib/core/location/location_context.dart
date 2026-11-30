import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Where the app's idea of "your area" came from. Always shown to the user.
enum LocationSource {
  /// User picked a country / region.
  manual('Chosen by you'),

  /// One-time approximate device location, resolved on-device to a region.
  device('Approximate, from this phone'),

  /// Country from the phone's language/region settings. No permission used.
  phoneRegion('From phone region settings'),

  /// Nothing known yet.
  none('Not set');

  const LocationSource(this.label);
  final String label;
}

/// Coarse listening context. Holds no coordinates: the native layer resolves an
/// approximate fix to country/region on-device and discards the coordinates.
@immutable
class LocationContext {
  const LocationContext({
    required this.source,
    this.countryCode = '',
    this.countryName = '',
    this.region = '',
    this.locality = '',
    this.updatedAt,
  });

  const LocationContext.none() : this(source: LocationSource.none);

  final LocationSource source;
  final String countryCode;
  final String countryName;

  /// State / province, used for regional radio when stations carry it.
  final String region;

  /// City. Display only: Radio Browser has no reliable city field, so the app
  /// never claims city-level "stations near you".
  final String locality;
  final DateTime? updatedAt;

  bool get hasCountry => countryCode.length == 2;
  bool get hasRegion => region.isNotEmpty;

  /// Chip label, e.g. "Maharashtra, IN" or "India".
  String get shortLabel {
    if (!hasCountry) return 'Set your area';
    final country = countryName.isNotEmpty ? countryName : countryCode;
    if (hasRegion) return '$region, $countryCode';
    return country;
  }

  LocationContext copyWith({
    LocationSource? source,
    String? countryCode,
    String? countryName,
    String? region,
    String? locality,
    DateTime? updatedAt,
  }) => LocationContext(
    source: source ?? this.source,
    countryCode: countryCode ?? this.countryCode,
    countryName: countryName ?? this.countryName,
    region: region ?? this.region,
    locality: locality ?? this.locality,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, dynamic> toJson() => {
    'source': source.name,
    'countryCode': countryCode,
    'countryName': countryName,
    'region': region,
    'locality': locality,
    'updatedAt': updatedAt?.toIso8601String(),
  };

  static LocationContext fromJson(Object? json) {
    if (json is! Map) return const LocationContext.none();
    final source = LocationSource.values.firstWhere(
      (s) => s.name == json['source'],
      orElse: () => LocationSource.none,
    );
    final code = '${json['countryCode'] ?? ''}'.toUpperCase();
    return LocationContext(
      source: RegExp(r'^[A-Z]{2}$').hasMatch(code)
          ? source
          : LocationSource.none,
      countryCode: code,
      countryName: '${json['countryName'] ?? ''}',
      region: '${json['region'] ?? ''}',
      locality: '${json['locality'] ?? ''}',
      updatedAt: DateTime.tryParse('${json['updatedAt'] ?? ''}'),
    );
  }

  /// Country from the phone's locale (e.g. `en_IN` → `IN`). No permission.
  static LocationContext fromPhoneRegion([String? localeName]) {
    final name = localeName ?? Platform.localeName;
    final match = RegExp(r'[_-]([A-Za-z]{2})(?:[._@]|$)').firstMatch(name);
    final code = match?.group(1)?.toUpperCase() ?? '';
    if (code.isEmpty) return const LocationContext.none();
    return LocationContext(
      source: LocationSource.phoneRegion,
      countryCode: code,
      updatedAt: DateTime.now(),
    );
  }
}

/// Result of asking the device for an approximate area.
sealed class DeviceLocationResult {
  const DeviceLocationResult();
}

class DeviceLocationFound extends DeviceLocationResult {
  const DeviceLocationFound(this.context);
  final LocationContext context;
}

class DeviceLocationDenied extends DeviceLocationResult {
  const DeviceLocationDenied({required this.permanently});
  final bool permanently;
}

class DeviceLocationUnavailable extends DeviceLocationResult {
  const DeviceLocationUnavailable(this.reason);
  final String reason;
}

/// Bridge to the native coarse-location resolver.
class LocationBridge {
  static const _channel = MethodChannel('com.webappypie.hangoutmusic/location');

  /// Requests ACCESS_COARSE_LOCATION (only when the user taps "Use my area"),
  /// takes a single approximate fix, geocodes it on-device and returns only
  /// country / region / locality. Coordinates never reach Dart.
  Future<DeviceLocationResult> resolveApproximateArea() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'resolveArea',
      );
      if (res == null) {
        return const DeviceLocationUnavailable('No response');
      }
      switch (res['status']) {
        case 'ok':
          final code = '${res['countryCode'] ?? ''}'.toUpperCase();
          if (code.length != 2) {
            return const DeviceLocationUnavailable(
              'Area could not be resolved',
            );
          }
          return DeviceLocationFound(
            LocationContext(
              source: LocationSource.device,
              countryCode: code,
              countryName: '${res['countryName'] ?? ''}',
              region: '${res['adminArea'] ?? ''}',
              locality: '${res['locality'] ?? ''}',
              updatedAt: DateTime.now(),
            ),
          );
        case 'denied':
          return DeviceLocationDenied(permanently: res['permanent'] == true);
        default:
          return DeviceLocationUnavailable('${res['reason'] ?? 'Unavailable'}');
      }
    } on MissingPluginException {
      return const DeviceLocationUnavailable('Not supported on this platform');
    } on PlatformException catch (e) {
      return DeviceLocationUnavailable(e.message ?? 'Location error');
    }
  }

  Future<void> openAppSettings() async {
    try {
      await _channel.invokeMethod<void>('openAppSettings');
    } on MissingPluginException {
      // ignore
    }
  }
}
