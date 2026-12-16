import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/ads/ad_pacing.dart';
import '../core/ads/ads_service.dart';
import '../core/notifications/notification_center.dart';
import '../core/notifications/notification_links.dart';
import '../core/notifications/push_service.dart';
import '../core/promotions/promotion_service.dart';
import '../core/services/analytics_service.dart';
import '../core/services/runtime_config_service.dart';
import '../core/services/wapcentral_client.dart';
import '../core/state/hangout_providers.dart';
import '../design_system/theme.dart';
import 'animated_splash.dart';
import 'router.dart';

class HangoutApp extends ConsumerStatefulWidget {
  const HangoutApp({
    super.key,
    this.appServices = false,
    this.showSplash = false,
  });

  /// Starts network services (WAPCentral, FCM, Play Billing). Off in tests.
  final bool appServices;

  /// Plays the animated brand splash on cold start. Off in tests.
  final bool showSplash;

  @override
  ConsumerState<HangoutApp> createState() => _HangoutAppState();
}

class _HangoutAppState extends ConsumerState<HangoutApp> {
  AppLifecycleListener? _lifecycle;
  StreamSubscription<String>? _pushOpens;
  ServiceStatusData _service = ServiceStatusData.failOpen();
  late bool _splash = widget.showSplash;

  @override
  void initState() {
    super.initState();
    // Load the user's library if access was granted before; never prompts here.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.read(nativePlaybackAvailableProvider)) {
        ref.read(libraryProvider.notifier).refreshIfPermitted();
      }
      if (widget.appServices) _startServices();
    });
  }

  /// Everything here is fire-and-forget: none of it blocks the first frame,
  /// playback or the library, and every failure degrades to "hidden".
  void _startServices() {
    final runtime = ref.read(runtimeConfigServiceProvider);
    _runtime = runtime;
    runtime.snapshot.addListener(_onRuntimeConfig);
    unawaited(runtime.start());
    unawaited(_checkService());
    unawaited(ref.read(appSettingsProvider.notifier).refreshEntitlement());
    unawaited(ref.read(promotionServiceProvider).start());
    // Anchors the install day and this session's start for ad pacing
    // (no full-screen ads on day one or in the first minutes of a session).
    ref.read(adPacingProvider);
    unawaited(ref.read(adsServiceProvider).start());
    unawaited(ref.read(notificationCenterProvider.notifier).sync());
    final push = ref.read(pushServiceProvider);
    _pushOpens = push.openRequests.listen((id) {
      final router = ref.read(routerProvider);
      router.push(
        id.isEmpty
            ? '/notifications'
            : '/notifications/${Uri.encodeComponent(id)}',
      );
    });
    unawaited(push.start());
    _lifecycle = AppLifecycleListener(
      onResume: () {
        unawaited(ref.read(runtimeConfigServiceProvider).refresh());
        unawaited(_checkService());
        unawaited(ref.read(promotionServiceProvider).refresh());
        unawaited(ref.read(adsServiceProvider).refresh());
        unawaited(ref.read(notificationCenterProvider.notifier).sync());
      },
    );
  }

  ServiceStatusData _platformStatus = ServiceStatusData.failOpen();
  RuntimeConfigService? _runtime;

  /// WAPCentral remote service control: the platform endpoint, plus the
  /// signed runtime bundle's `serviceStatus` once one is published. Either
  /// can pause the app; both fail open on any error.
  Future<void> _checkService() async {
    _platformStatus = await ref
        .read(wapCentralClientProvider)
        .checkServiceStatus();
    _applyServiceStatus();
  }

  void _onRuntimeConfig() => _applyServiceStatus();

  void _applyServiceStatus() {
    final status = _runtime?.pausedStatus ?? _platformStatus;
    if (mounted && status.enabled != _service.enabled) {
      setState(() => _service = status);
    }
  }

  @override
  void dispose() {
    _runtime?.snapshot.removeListener(_onRuntimeConfig);
    _lifecycle?.dispose();
    _pushOpens?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      appSettingsProvider.select((s) => s.usageAnalytics),
      (_, on) => HangoutAnalytics.setEnabled(on),
    );
    final settings = ref.watch(appSettingsProvider);
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'Hangout',
      debugShowCheckedModeBanner: false,
      theme: HangoutTheme.light(settings.effectivePalette),
      darkTheme: HangoutTheme.dark(settings.effectivePalette),
      themeMode: settings.themeMode,
      routerConfig: router,
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            disableAnimations: mq.disableAnimations || settings.reducedMotion,
          ),
          child: Stack(
            children: [
              child ?? const SizedBox.shrink(),
              if (!_service.enabled) _ServicePaused(status: _service),
              if (_splash)
                AnimatedSplash(onDone: () => setState(() => _splash = false)),
            ],
          ),
        );
      },
    );
  }
}

/// Shown only when WAPCentral explicitly disables the service; lifts
/// automatically on the next foreground check once it is re-enabled.
class _ServicePaused extends StatelessWidget {
  const _ServicePaused({required this.status});
  final ServiceStatusData status;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Material(
        color: Colors.black54,
        child: Center(
          child: AlertDialog(
            title: Text(status.title),
            content: Text(status.message),
            actions: [
              FilledButton(
                onPressed: () => openLink(context, status.destinationUrl),
                child: Text(status.buttonText),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
