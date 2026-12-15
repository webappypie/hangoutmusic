import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';

/// Google Analytics for Firebase, required by the WAPCentral kit so the app
/// shows up in WAPCentral → App Traffic (daily users, sessions).
///
/// Only the SDK's automatic events (first_open, session_start,
/// user_engagement, screen_view) are collected: no custom events, no song
/// names, file paths or anything the user typed. Settings → "Share anonymous
/// usage statistics" turns collection off.
abstract final class HangoutAnalytics {
  static bool _ready = false;

  /// Starts Firebase (shared with push). Never throws, never blocks for long.
  static Future<void> init({required bool enabled}) async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp().timeout(const Duration(seconds: 5));
      }
      _ready = true;
      await setEnabled(enabled);
    } catch (_) {
      debugPrint('Analytics unavailable: Firebase did not start');
    }
  }

  static Future<void> setEnabled(bool enabled) async {
    if (!_ready) return;
    try {
      await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(enabled);
    } catch (_) {}
  }

  /// Screen names for GA, from route paths (no ids or query strings).
  static List<NavigatorObserver> observers() => _ready
      ? [
          FirebaseAnalyticsObserver(
            analytics: FirebaseAnalytics.instance,
            nameExtractor: (settings) {
              final name = settings.name;
              if (name == null || name.isEmpty) return null;
              return Uri.tryParse(name)?.pathSegments.firstOrNull ?? name;
            },
          ),
        ]
      : const [];
}
