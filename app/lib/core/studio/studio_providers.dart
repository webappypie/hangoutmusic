import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'studio_bridge.dart';

final studioBridgeProvider = Provider<StudioBridge>((ref) => StudioBridge());

/// Files made in Audio Studio (kept in Hangout's private storage until the
/// user saves or shares them).
class StudioExportsNotifier extends AsyncNotifier<List<StudioExport>> {
  @override
  Future<List<StudioExport>> build() =>
      ref.read(studioBridgeProvider).listExports();

  Future<void> refresh() async {
    state = AsyncData(await ref.read(studioBridgeProvider).listExports());
  }

  Future<void> delete(StudioExport e) async {
    await ref.read(studioBridgeProvider).delete(e);
    await refresh();
  }

  Future<void> rename(StudioExport e, String name) async {
    await ref.read(studioBridgeProvider).rename(e, name);
    await refresh();
  }
}

final studioExportsProvider =
    AsyncNotifierProvider<StudioExportsNotifier, List<StudioExport>>(
      StudioExportsNotifier.new,
    );

/// The source/export currently previewing (uri or path), for play buttons.
class StudioPreviewNotifier extends Notifier<String?> {
  @override
  String? build() {
    final bridge = ref.read(studioBridgeProvider);
    void stopped() => state = null;
    bridge.previewStopped.addListener(stopped);
    ref.onDispose(() => bridge.previewStopped.removeListener(stopped));
    return null;
  }

  Future<void> toggle(String uri, {Duration? start, Duration? end}) async {
    final bridge = ref.read(studioBridgeProvider);
    if (state == uri) {
      await bridge.previewStop();
      state = null;
      return;
    }
    // Uses the same key while it starts so the button flips at once.
    final ok = await bridge.previewPlay(uri, start: start, end: end);
    state = ok ? uri : null;
  }

  Future<void> stop() async {
    if (state == null) return;
    await ref.read(studioBridgeProvider).previewStop();
    state = null;
  }
}

final studioPreviewProvider = NotifierProvider<StudioPreviewNotifier, String?>(
  StudioPreviewNotifier.new,
);

String formatClock(Duration d, {bool tenths = false}) {
  final m = d.inMinutes;
  final s = d.inSeconds % 60;
  final base = '$m:${s.toString().padLeft(2, '0')}';
  if (!tenths) return base;
  return '$base.${(d.inMilliseconds % 1000) ~/ 100}';
}

String formatBytes(int b) {
  if (b < 1024 * 1024) return '${(b / 1024).toStringAsFixed(0)} KB';
  return '${(b / (1024 * 1024)).toStringAsFixed(1)} MB';
}
