import 'package:flutter/foundation.dart';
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

/// Snapshot emitted by the native Media3 session (source of truth for playback).
@immutable
class NativePlaybackEvent {
  const NativePlaybackEvent({
    required this.isPlaying,
    required this.state,
    this.mediaId,
    this.currentIndex = 0,
    this.position = Duration.zero,
    this.duration,
    this.streamTitle,
    this.errorCode,
    this.errorMessage,
  });

  final bool isPlaying;

  /// idle | buffering | ready | ended
  final String state;
  final String? mediaId;
  final int currentIndex;
  final Duration position;
  final Duration? duration;

  /// Live stream "now playing" text (ICY / ID3 metadata), when the station sends it.
  final String? streamTitle;
  final String? errorCode;
  final String? errorMessage;

  bool get hasError => errorCode != null;

  static NativePlaybackEvent fromMap(Map<String, dynamic> m) {
    final durationMs = (m['durationMs'] as num?)?.toInt();
    String? text(Object? v) {
      final s = v?.toString().trim();
      return (s == null || s.isEmpty) ? null : s;
    }

    return NativePlaybackEvent(
      isPlaying: m['isPlaying'] == true,
      state: (m['playbackState'] as String?) ?? 'idle',
      mediaId: text(m['mediaId']),
      currentIndex: (m['currentIndex'] as num?)?.toInt() ?? 0,
      position: Duration(milliseconds: (m['positionMs'] as num?)?.toInt() ?? 0),
      duration: (durationMs != null && durationMs > 0)
          ? Duration(milliseconds: durationMs)
          : null,
      streamTitle: text(m['streamTitle']),
      errorCode: text(m['errorCode']),
      errorMessage: text(m['errorMessage']),
    );
  }
}

class PlaybackBridge {
  static const _channel = MethodChannel('com.webappypie.hangoutmusic/playback');
  static const _events = EventChannel(
    'com.webappypie.hangoutmusic/playback_events',
  );

  Stream<NativePlaybackEvent> get events {
    return _events.receiveBroadcastStream().map((event) {
      if (event is Map) {
        return NativePlaybackEvent.fromMap(Map<String, dynamic>.from(event));
      }
      return const NativePlaybackEvent(isPlaying: false, state: 'idle');
    });
  }

  /// Returns true when the native player accepted the queue; false when no
  /// native player exists (tests / desktop), so callers can fall back.
  Future<bool> setQueue(List<Track> tracks, int startIndex) async {
    try {
      final items = tracks
          .where((t) => t.contentUri != null)
          .map(
            (t) => {
              'id': t.id,
              'contentUri': t.contentUri,
              'title': t.title,
              'artist': t.artist,
              'album': t.album,
            },
          )
          .toList();
      if (items.isEmpty) return false;
      return await _channel.invokeMethod<bool>('setQueue', {
            'items': items,
            'startIndex': startIndex,
          }) ??
          false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Plays a live internet-radio stream through the same Media3 session, so it
  /// gets background playback, notification and lock-screen controls.
  Future<bool> playStream({
    required String id,
    required String url,
    required String title,
    required String subtitle,
    String? artworkUrl,
    bool isHls = false,
  }) async {
    try {
      return await _channel.invokeMethod<bool>('playStream', {
            'id': id,
            'url': url,
            'title': title,
            'subtitle': subtitle,
            'artworkUrl': artworkUrl,
            'isHls': isHls,
          }) ??
          false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> play() async => _safeInvoke('play');
  Future<void> pause() async => _safeInvoke('pause');
  Future<void> stop() async => _safeInvoke('stop');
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

  /// 0.0 to 1.0 on the player itself (not the phone's media volume).
  Future<void> setVolume(double volume) async {
    try {
      await _channel.invokeMethod<bool>('setVolume', {
        'volume': volume.clamp(0.0, 1.0),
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
  static const _channel = MethodChannel(
    'com.webappypie.hangoutmusic/audio_effects',
  );

  Future<Map<String, dynamic>> getCapabilities() async {
    try {
      final res = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'getCapabilities',
      );
      if (res == null) return const {};
      return Map<String, dynamic>.from(res);
    } on MissingPluginException {
      return const {'eqSupported': true, 'bassBoostSupported': true};
    }
  }

  Future<void> setEqEnabled(bool enabled) =>
      _safeInvoke('setEqEnabled', {'enabled': enabled});

  Future<void> setBandGain(int bandIndex, double db) =>
      _safeInvoke('setBandGain', {'bandIndex': bandIndex, 'db': db});

  Future<void> setBassBoost(bool enabled, double strength) =>
      _safeInvoke('setBassBoost', {'enabled': enabled, 'strength': strength});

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
