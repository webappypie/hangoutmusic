import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Small on-device key/value store. Everything stays on the device: no sync,
/// no backup service, no analytics. Failures degrade to in-memory behaviour.
class PrefsStore {
  PrefsStore._(this._prefs);

  final SharedPreferences? _prefs;
  final Map<String, Object?> _memory = {};

  static Future<PrefsStore> open() async {
    try {
      return PrefsStore._(await SharedPreferences.getInstance());
    } catch (_) {
      return PrefsStore._(null);
    }
  }

  /// In-memory store for tests and as a safe fallback.
  factory PrefsStore.memory() => PrefsStore._(null);

  String? getString(String key) =>
      _prefs?.getString(key) ?? _memory[key] as String?;

  Future<void> setString(String key, String value) async {
    _memory[key] = value;
    await _prefs?.setString(key, value);
  }

  Future<void> remove(String key) async {
    _memory.remove(key);
    await _prefs?.remove(key);
  }

  Object? getJson(String key) {
    final raw = getString(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> setJson(String key, Object? value) =>
      setString(key, jsonEncode(value));

  /// Keys with a prefix, used to bound cache size.
  Iterable<String> keysWithPrefix(String prefix) => {
    ...?_prefs?.getKeys().where((k) => k.startsWith(prefix)),
    ..._memory.keys.where((k) => k.startsWith(prefix)),
  };
}
