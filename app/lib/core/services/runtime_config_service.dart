import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:wap_core_sdk/wap_core_sdk.dart';

import 'wapcentral_client.dart';

/// WAPCentral runtime configuration (integration kit, AGENT_BRIEF rules 1–7).
///
/// - Reads the bundled kit file `assets/wapcentral.json` (endpoints, signing
///   keys, offline snapshot). Its X-App-Key is stripped; the key comes from
///   `--dart-define` like every other WAPCentral call.
/// - Starts from the disk cache or the bundled snapshot with no network, then
///   refreshes in the background from the Cloudflare runtime endpoint
///   (ETag, 5 s timeout, ≥300 s between calls, backoff with jitter).
/// - Every bundle is RS256-verified by `wap_core_sdk` before use; a bad or
///   unsigned bundle is rejected and the last good one stays active.
/// - Kill switches win: [allows] turns a feature off on the next refresh.
///
/// Until the owner publishes a config in WAPCentral there is no snapshot, and
/// everything behaves as "no restriction" (fail soft, never block the UI).
class RuntimeConfigService {
  RuntimeConfigService({
    this.enabled = true,
    this.assetPath = 'assets/wapcentral.json',
  });

  final bool enabled;
  final String assetPath;

  /// The verified snapshot in effect, or null when none is published/cached.
  final ValueNotifier<WapRuntimeSnapshot?> snapshot = ValueNotifier(null);

  WapRuntimeConfigClient? _client;
  StreamSubscription<WapRuntimeSnapshot>? _updates;
  bool _started = false;

  Future<void> start() async {
    if (_started || !enabled || !WapCentralConfig.hasKey) return;
    _started = true;
    try {
      final raw = await rootBundle.loadString(assetPath);
      final kit = jsonDecode(raw) as Map<String, dynamic>;
      // Inject the build-time key; the asset never carries it.
      (kit['credentials'] as Map<String, dynamic>)['appKey'] =
          WapCentralConfig.appKey;
      final dir = await getApplicationSupportDirectory();
      final client = WapRuntimeConfigClient.fromKitJson(
        kit,
        store: WapFileConfigStore(p.join(dir.path, 'wapcentral_runtime.json')),
      );
      _client = client;
      snapshot.value = await client.load();
      _updates = client.updates.listen((s) => snapshot.value = s);
      unawaited(refresh());
    } catch (_) {
      debugPrint('WAPCentral runtime config unavailable (defaults kept)');
    }
  }

  /// Polite background refresh (the client enforces interval and backoff).
  Future<void> refresh() async {
    final client = _client;
    if (client == null) return;
    try {
      await client.refresh();
    } catch (_) {}
  }

  /// False when a WAPCentral kill switch disables [service] ('ads',
  /// 'promotion', 'notifications', …). With no snapshot: true.
  bool allows(String service) {
    final s = snapshot.value;
    if (s == null) return true;
    final k = s.killSwitches;
    if (k.global || k.app || k.services[service] == true) return false;
    try {
      final access = s.data['access'];
      if (access is Map) {
        if (access['status'] != null && access['status'] != 'active') {
          return false;
        }
        if (access['killSwitch'] == true) return false;
        // Only an explicit per-service "off" counts; module lists are not
        // used, so a naming difference can never switch a feature off.
        final services = access['services'];
        if (services is Map && services[service] == false) return false;
      }
    } catch (_) {}
    return true;
  }

  /// `bundle.serviceStatus` when it pauses the service, else null.
  ServiceStatusData? get pausedStatus {
    final s = snapshot.value;
    if (s == null) return null;
    try {
      final status = ServiceStatusData.fromJson(
        Map<String, dynamic>.from(s.serviceStatus),
      );
      return status.enabled ? null : status;
    } catch (_) {
      return null;
    }
  }

  Future<void> dispose() async {
    await _updates?.cancel();
    await _client?.close();
  }
}

final runtimeConfigServiceProvider = Provider<RuntimeConfigService>(
  (ref) => RuntimeConfigService(enabled: false),
);

/// Rebuilds dependants whenever a new verified snapshot arrives.
final runtimeSnapshotProvider = Provider<WapRuntimeSnapshot?>((ref) {
  final service = ref.watch(runtimeConfigServiceProvider);
  void listener() => ref.invalidateSelf();
  service.snapshot.addListener(listener);
  ref.onDispose(() => service.snapshot.removeListener(listener));
  return service.snapshot.value;
});

/// Whether WAPCentral currently allows [service] (kill switches).
final runtimeAllowsProvider = Provider.family<bool, String>((ref, service) {
  ref.watch(runtimeSnapshotProvider);
  return ref.read(runtimeConfigServiceProvider).allows(service);
});
