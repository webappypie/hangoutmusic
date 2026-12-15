import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/hangout_providers.dart';
import 'notification_center.dart';

/// FCM for WAPCentral notifications. Push is optional: if Firebase cannot
/// start (no Play services, offline, misconfigured) the Notification Center
/// still works from the feed. The Android 13+ notification permission is only
/// requested when the user turns alerts on in the Notification Center.
class PushService {
  PushService(this._ref);

  final Ref _ref;
  bool _started = false;
  bool _available = false;
  final _openRequests = StreamController<String>.broadcast();

  /// Notification ids the user tapped in the system tray.
  Stream<String> get openRequests => _openRequests.stream;
  bool get isAvailable => _available;

  Future<void> start() async {
    if (_started) return;
    _started = true;
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
      _available = true;
    } catch (e) {
      debugPrint('Push unavailable: Firebase did not start');
      return;
    }
    final messaging = FirebaseMessaging.instance;
    try {
      final token = await messaging.getToken();
      if (token != null) unawaited(_register(token));
      messaging.onTokenRefresh.listen((t) => unawaited(_register(t)));
    } catch (_) {
      debugPrint('Push token unavailable');
    }

    FirebaseMessaging.onMessage.listen((m) {
      _ref
          .read(notificationCenterProvider.notifier)
          .addFromPush(
            m.data,
            title: m.notification?.title,
            body: m.notification?.body,
          );
      unawaited(_ref.read(notificationCenterProvider.notifier).sync());
    });
    FirebaseMessaging.onMessageOpenedApp.listen(_opened);
    try {
      final initial = await messaging.getInitialMessage();
      if (initial != null) _opened(initial);
    } catch (_) {}
  }

  void _opened(RemoteMessage m) {
    final center = _ref.read(notificationCenterProvider.notifier);
    center.addFromPush(
      m.data,
      title: m.notification?.title,
      body: m.notification?.body,
    );
    final id = m.data['notificationId'] ?? m.data['id'];
    _openRequests.add(id == null ? '' : 'wap_$id');
    unawaited(center.sync());
  }

  Future<void> _register(String token) async {
    final store = _ref.read(prefsStoreProvider);
    await _ref
        .read(wapCentralClientProvider)
        .registerDevice(
          deviceId: wapDeviceId(store),
          fcmToken: token,
          language: PlatformDispatcher.instance.locale.toLanguageTag(),
          timezone: DateTime.now().timeZoneName,
        );
  }

  Future<bool> alertsEnabled() async {
    if (!_available) return false;
    try {
      final s = await FirebaseMessaging.instance.getNotificationSettings();
      return s.authorizationStatus == AuthorizationStatus.authorized;
    } catch (_) {
      return false;
    }
  }

  /// Shows the system permission prompt (Android 13+). Returns the result.
  Future<bool> enableAlerts() async {
    if (!_available) return false;
    try {
      final s = await FirebaseMessaging.instance.requestPermission();
      return s.authorizationStatus == AuthorizationStatus.authorized;
    } catch (_) {
      return false;
    }
  }
}

final pushServiceProvider = Provider<PushService>((ref) => PushService(ref));

/// Whether system alerts are on; refreshed when the Notification Center opens.
final pushAlertsEnabledProvider = FutureProvider.autoDispose<bool>(
  (ref) => ref.read(pushServiceProvider).alertsEnabled(),
);
