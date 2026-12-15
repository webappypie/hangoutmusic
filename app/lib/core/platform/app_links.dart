import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _appChannel = MethodChannel('com.webappypie.hangoutmusic/app');

/// Public WebAppyPie pages linked from Settings.
abstract final class HangoutLinks {
  static const help =
      'https://webappypie.com/support?platform=android&type=mobile-app&application=hangoutmusic';
  static const moreApps = 'https://webappypie.com/apps-products';
  static const privacyPolicy =
      'https://webappypie.com/apps-products/hangoutmusic/privacy-policy';
  static const termsOfUse =
      'https://webappypie.com/apps-products/hangoutmusic/terms-conditions';
  static const playStoreWeb =
      'https://play.google.com/store/apps/details?id=com.webappypie.hangoutmusic';
}

/// Opens the Hangout Play Store listing: the Play Store app when present,
/// otherwise the Play web page. Returns false when nothing could open it.
Future<bool> openStoreListing() async {
  try {
    return await _appChannel.invokeMethod<bool>('openStoreListing') ?? false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}

/// The installed build's version, read from the package (not hard-coded).
final appVersionProvider = FutureProvider<String?>((ref) async {
  try {
    final info = await _appChannel.invokeMapMethod<String, Object?>(
      'appVersion',
    );
    final name = info?['versionName'] as String?;
    final code = info?['versionCode'];
    if (name == null || name.isEmpty) return null;
    return code == null ? name : '$name ($code)';
  } on PlatformException {
    return null;
  } on MissingPluginException {
    return null;
  }
});
