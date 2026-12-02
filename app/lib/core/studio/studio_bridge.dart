import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// An audio file the user chose to edit (library track or picked file).
@immutable
class StudioSource {
  const StudioSource({
    required this.uri,
    required this.title,
    this.artist,
    this.duration,
  });

  final String uri;
  final String title;
  final String? artist;
  final Duration? duration;

  @override
  bool operator ==(Object other) => other is StudioSource && other.uri == uri;

  @override
  int get hashCode => uri.hashCode;
}

@immutable
class Waveform {
  const Waveform({required this.duration, required this.peaks});

  final Duration duration;

  /// 0..1 per bucket.
  final List<double> peaks;
}

@immutable
class StudioExport {
  const StudioExport({
    required this.path,
    required this.name,
    required this.format,
    required this.sizeBytes,
    required this.modified,
    this.duration,
  });

  final String path;
  final String name;
  final String format;
  final int sizeBytes;
  final DateTime modified;
  final Duration? duration;

  static StudioExport fromMap(Map<dynamic, dynamic> m) => StudioExport(
    path: m['path'] as String,
    name: m['name'] as String? ?? 'Untitled',
    format: m['format'] as String? ?? 'm4a',
    sizeBytes: (m['sizeBytes'] as num?)?.toInt() ?? 0,
    modified: DateTime.fromMillisecondsSinceEpoch(
      (m['modifiedMs'] as num?)?.toInt() ?? 0,
    ),
    duration: (m['durationMs'] as num?) == null
        ? null
        : Duration(milliseconds: (m['durationMs'] as num).toInt()),
  );
}

/// One stretch of a source on the output timeline.
@immutable
class StudioSegment {
  const StudioSegment({
    required this.uri,
    this.start = Duration.zero,
    this.end,
    this.gainDb = 0,
    this.fadeIn = Duration.zero,
    this.fadeOut = Duration.zero,
    this.offset = Duration.zero,
  });

  final String uri;
  final Duration start;

  /// Null = to the end.
  final Duration? end;
  final double gainDb;
  final Duration fadeIn;
  final Duration fadeOut;

  /// Overlays only: where it starts on the output timeline.
  final Duration offset;

  Map<String, Object?> toMap() => {
    'uri': uri,
    'startMs': start.inMilliseconds,
    'endMs': end?.inMilliseconds ?? -1,
    'gainDb': gainDb,
    'fadeInMs': fadeIn.inMilliseconds,
    'fadeOutMs': fadeOut.inMilliseconds,
    'offsetMs': offset.inMilliseconds,
  };
}

enum StudioFormat {
  m4a('M4A (AAC)'),
  wav('WAV (lossless)');

  const StudioFormat(this.label);
  final String label;
}

@immutable
class RenderRequest {
  const RenderRequest({
    required this.name,
    required this.segments,
    this.overlays = const [],
    this.crossfade = Duration.zero,
    this.masterGainDb = 0,
    this.normalize = false,
    this.fadeIn = Duration.zero,
    this.fadeOut = Duration.zero,
    this.format = StudioFormat.m4a,
    this.bitrateKbps = 192,
  });

  final String name;
  final List<StudioSegment> segments;
  final List<StudioSegment> overlays;
  final Duration crossfade;
  final double masterGainDb;
  final bool normalize;
  final Duration fadeIn;
  final Duration fadeOut;
  final StudioFormat format;
  final int bitrateKbps;

  RenderRequest copyWith({
    String? name,
    StudioFormat? format,
    int? bitrateKbps,
  }) => RenderRequest(
    name: name ?? this.name,
    segments: segments,
    overlays: overlays,
    crossfade: crossfade,
    masterGainDb: masterGainDb,
    normalize: normalize,
    fadeIn: fadeIn,
    fadeOut: fadeOut,
    format: format ?? this.format,
    bitrateKbps: bitrateKbps ?? this.bitrateKbps,
  );

  Map<String, Object?> toMap(String jobId) => {
    'jobId': jobId,
    'name': name,
    'segments': segments.map((s) => s.toMap()).toList(),
    'overlays': overlays.map((s) => s.toMap()).toList(),
    'crossfadeMs': crossfade.inMilliseconds,
    'masterGainDb': masterGainDb,
    'normalize': normalize,
    'fadeInMs': fadeIn.inMilliseconds,
    'fadeOutMs': fadeOut.inMilliseconds,
    'format': format.name,
    'bitrate': bitrateKbps * 1000,
  };
}

class StudioException implements Exception {
  const StudioException(this.message, {this.cancelled = false});
  final String message;
  final bool cancelled;
  @override
  String toString() => message;
}

/// Native Audio Studio engine (Kotlin, MediaCodec). All on-device.
class StudioBridge {
  StudioBridge() {
    _channel.setMethodCallHandler(_onNative);
  }

  static const _channel = MethodChannel('com.webappypie.hangoutmusic/studio');
  final _progress = StreamController<(String, double)>.broadcast();
  final previewStopped = ValueNotifier<int>(0);
  int _jobs = 0;

  Future<dynamic> _onNative(MethodCall call) async {
    switch (call.method) {
      case 'progress':
        final m = call.arguments as Map;
        _progress.add((m['jobId'] as String, (m['value'] as num).toDouble()));
      case 'previewStopped':
        previewStopped.value++;
    }
  }

  Never _fail(PlatformException e) => throw StudioException(
    e.message ?? 'Something went wrong',
    cancelled: e.code == 'CANCELLED',
  );

  Future<Waveform> analyze(
    String uri, {
    int buckets = 600,
    void Function(double)? onProgress,
  }) async {
    final sub = _progress.stream
        .where((e) => e.$1 == 'analyze')
        .listen((e) => onProgress?.call(e.$2));
    try {
      final m = await _channel.invokeMapMethod<String, dynamic>('analyze', {
        'uri': uri,
        'buckets': buckets,
      });
      return Waveform(
        duration: Duration(milliseconds: (m!['durationMs'] as num).toInt()),
        peaks: (m['peaks'] as List).map((e) => (e as num).toDouble()).toList(),
      );
    } on PlatformException catch (e) {
      _fail(e);
    } on MissingPluginException {
      throw const StudioException('Audio Studio needs an Android device');
    } finally {
      await sub.cancel();
    }
  }

  /// Renders and returns the new export. [onProgress] receives 0..1.
  Future<StudioExport> render(
    RenderRequest request, {
    void Function(double)? onProgress,
  }) async {
    final jobId = 'job_${++_jobs}_${DateTime.now().millisecondsSinceEpoch}';
    final sub = _progress.stream
        .where((e) => e.$1 == jobId)
        .listen((e) => onProgress?.call(e.$2));
    try {
      final m = await _channel.invokeMapMethod<String, dynamic>(
        'render',
        request.toMap(jobId),
      );
      return StudioExport.fromMap(m!);
    } on PlatformException catch (e) {
      _fail(e);
    } on MissingPluginException {
      throw const StudioException('Audio Studio needs an Android device');
    } finally {
      await sub.cancel();
    }
  }

  Future<void> cancel() async {
    try {
      await _channel.invokeMethod('cancel');
    } catch (_) {}
  }

  Future<List<StudioExport>> listExports() async {
    try {
      final list = await _channel.invokeListMethod<dynamic>('listExports');
      return (list ?? const [])
          .whereType<Map>()
          .map(StudioExport.fromMap)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<bool> delete(StudioExport e) async {
    try {
      return await _channel.invokeMethod<bool>('deleteExport', {
            'path': e.path,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<StudioExport?> rename(StudioExport e, String name) async {
    try {
      final m = await _channel.invokeMapMethod<String, dynamic>(
        'renameExport',
        {'path': e.path, 'name': name},
      );
      return m == null ? null : StudioExport.fromMap(m);
    } catch (_) {
      return null;
    }
  }

  /// Returns where it was saved (e.g. "Music/Hangout Studio").
  Future<String> saveToMusic(StudioExport e) async {
    try {
      return await _channel.invokeMethod<String>('saveToMusic', {
            'path': e.path,
          }) ??
          'Music';
    } on PlatformException catch (err) {
      _fail(err);
    }
  }

  /// System "Save as" picker. False if the user backed out.
  Future<bool> saveAs(StudioExport e) async {
    try {
      return await _channel.invokeMethod<bool>('saveAs', {'path': e.path}) ??
          false;
    } on PlatformException catch (err) {
      _fail(err);
    }
  }

  Future<void> share(StudioExport e) async {
    try {
      await _channel.invokeMethod('share', {'path': e.path});
    } on PlatformException catch (err) {
      _fail(err);
    }
  }

  /// System file picker for audio; null if cancelled.
  Future<StudioSource?> pickAudio() async {
    try {
      final m = await _channel.invokeMapMethod<String, dynamic>('pickAudio');
      if (m == null) return null;
      final ms = (m['durationMs'] as num?)?.toInt();
      return StudioSource(
        uri: m['uri'] as String,
        title: m['title'] as String? ?? 'Audio file',
        artist: m['artist'] as String?,
        duration: ms == null ? null : Duration(milliseconds: ms),
      );
    } on PlatformException catch (err) {
      _fail(err);
    } on MissingPluginException {
      return null;
    }
  }

  Future<bool> previewPlay(String uri, {Duration? start, Duration? end}) async {
    try {
      return await _channel.invokeMethod<bool>('previewPlay', {
            'uri': uri,
            'startMs': start?.inMilliseconds ?? 0,
            'endMs': end?.inMilliseconds ?? -1,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<void> previewStop() async {
    try {
      await _channel.invokeMethod('previewStop');
    } catch (_) {}
  }

  Future<Duration?> previewPosition() async {
    try {
      final m = await _channel.invokeMapMethod<String, dynamic>(
        'previewPosition',
      );
      final ms = (m?['positionMs'] as num?)?.toInt();
      return m?['playing'] == true && ms != null
          ? Duration(milliseconds: ms)
          : null;
    } catch (_) {
      return null;
    }
  }
}
