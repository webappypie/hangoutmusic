import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/state/hangout_providers.dart';
import '../design_system/theme.dart';
import 'router.dart';

class HangoutApp extends ConsumerStatefulWidget {
  const HangoutApp({super.key});

  @override
  ConsumerState<HangoutApp> createState() => _HangoutAppState();
}

class _HangoutAppState extends ConsumerState<HangoutApp> {
  @override
  void initState() {
    super.initState();
    // Load the user's library if access was granted before; never prompts here.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.read(nativePlaybackAvailableProvider)) {
        ref.read(libraryProvider.notifier).refreshIfPermitted();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'Hangout',
      debugShowCheckedModeBanner: false,
      theme: HangoutTheme.light(settings.palette),
      darkTheme: HangoutTheme.dark(settings.palette),
      themeMode: settings.themeMode,
      routerConfig: router,
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            disableAnimations: mq.disableAnimations || settings.reducedMotion,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
