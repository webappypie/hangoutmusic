import 'package:flutter/services.dart';
import '../models/music_models.dart';

class LibraryBridge {
  static const _channel = MethodChannel('com.webappypie.hangoutmusic/library');

  Future<bool> hasAudioPermission() async {
    try {
      return await _channel.invokeMethod<bool>('hasAudioPermission') ?? false;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> requestAudioPermission() async {
    try {
      return await _channel.invokeMethod<bool>('requestAudioPermission') ??
          false;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return false;
    }
  }

  Future<List<Track>> scanMediaStore() async {
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>('scanMediaStore');
      if (raw == null) return const [];
      return raw.whereType<Map<dynamic, dynamic>>().map((item) {
        final durationMs = (item['durationMs'] as num?)?.toInt() ?? 0;
        final title = (item['title'] as String?) ?? 'Unknown Track';
        final artist = (item['artist'] as String?) ?? 'Unknown Artist';
        return Track(
          id: (item['id'] as String?) ?? title,
          contentUri: item['contentUri'] as String?,
          title: title,
          artist: artist,
          album: (item['album'] as String?) ?? 'Unknown Album',
          folder: (item['folder'] as String?) ?? '/Music',
          genre: (item['genre'] as String?) ?? 'Audio',
          duration: Duration(milliseconds: durationMs),
          artworkSeed: '${title}_$artist',
        );
      }).toList();
    } on MissingPluginException {
      return const [];
    }
  }
}

class PlaybackBridge {
  static const _channel = MethodChannel('com.webappypie.hangoutmusic/playback');
  static const _events =
      EventChannel('com.webappypie.hangoutmusic/playback_events');

  Stream<Map<String, dynamic>> get events {
    return _events.receiveBroadcastStream().map((event) {
      if (event is Map) {
        return Map<String, dynamic>.from(event);
      }
      return const <String, dynamic>{};
    });
  }

  Future<void> setQueue(List<Track> tracks, int startIndex) async {
    try {
      final items = tracks
          .where((t) => t.contentUri != null)
          .map((t) => {
                'id': t.id,
                'contentUri': t.contentUri,
                'title': t.title,
                'artist': t.artist,
                'album': t.album,
              })
          .toList();
      if (items.isEmpty) return;
      await _channel.invokeMethod<bool>('setQueue', {
        'items': items,
        'startIndex': startIndex,
      });
    } on MissingPluginException {
      // Fallback to in-app Phase 1 ticker in tests/desktop.
    }
  }

  Future<void> play() async => _safeInvoke('play');
  Future<void> pause() async => _safeInvoke('pause');
  Future<void> skipNext() async => _safeInvoke('skipNext');
  Future<void> skipPrevious() async => _safeInvoke('skipPrevious');

  Future<void> seek(Duration position) async {
    try {
      await _channel.invokeMethod<bool>('seek', {
        'positionMs': position.inMilliseconds,
      });
    } on MissingPluginException {
      // No-op in non-Android test environments.
    }
  }

  Future<void> setShuffle(bool enabled) async {
    try {
      await _channel.invokeMethod<bool>('setShuffle', {'enabled': enabled});
    } on MissingPluginException {
      // No-op in non-Android test environments.
    }
  }

  Future<void> setRepeatMode(PlaybackRepeatMode mode) async {
    try {
      await _channel.invokeMethod<bool>('setRepeatMode', {'mode': mode.name});
    } on MissingPluginException {
      // No-op in non-Android test environments.
    }
  }

  Future<void> _safeInvoke(String method) async {
    try {
      await _channel.invokeMethod<bool>(method);
    } on MissingPluginException {
      // No-op in non-Android test environments.
    }
  }
}

class AudioEffectsBridge {
  static const _channel =
      MethodChannel('com.webappypie.hangoutmusic/audio_effects');

  Future<Map<String, dynamic>> getCapabilities() async {
    try {
      final res = await _channel
          .invokeMethod<Map<dynamic, dynamic>>('getCapabilities');
      if (res == null) return const {};
      return Map<String, dynamic>.from(res);
    } on MissingPluginException {
      return const {'eqSupported': true, 'bassBoostSupported': true};
    }
  }

  Future<void> setEqEnabled(bool enabled) =>
      _safeInvoke('setEqEnabled', {'enabled': enabled});

  Future<void> setBandGain(int bandIndex, double db) => _safeInvoke(
        'setBandGain',
        {'bandIndex': bandIndex, 'db': db},
      );

  Future<void> setBassBoost(bool enabled, double strength) => _safeInvoke(
        'setBassBoost',
        {'enabled': enabled, 'strength': strength},
      );

  Future<void> setVirtualizer(bool enabled) =>
      _safeInvoke('setVirtualizer', {'enabled': enabled});

  Future<void> _safeInvoke(String method, Map<String, dynamic> args) async {
    try {
      await _channel.invokeMethod<bool>(method, args);
    } on MissingPluginException {
      // No-op in non-Android test environments.
    }
  }
}
