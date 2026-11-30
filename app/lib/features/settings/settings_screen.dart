import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/music_models.dart';
import '../../core/state/hangout_providers.dart';
import '../../design_system/tokens.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final settings = ref.watch(appSettingsProvider);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(HangoutSpacing.md),
          children: [
            Text(
              'Settings',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: HangoutSpacing.md),

            // Local Profile Card
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: c.accentSoft,
                  child: Icon(Icons.person_outline_rounded, color: c.accentSecondary),
                ),
                title: const Text('Local Profile'),
                subtitle: const Text('On-device only • No cloud sync'),
              ),
            ),
            const SizedBox(height: HangoutSpacing.md),

            // Hangout Premium Card
            InkWell(
              onTap: () => context.push('/premium'),
              borderRadius: BorderRadius.circular(HangoutRadii.lg),
              child: Container(
                padding: const EdgeInsets.all(HangoutSpacing.lg),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(HangoutRadii.lg),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      c.accentPrimary.withValues(alpha: 0.9),
                      const Color(0xFF2E1A5E),
                    ],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.workspace_premium_rounded, color: Colors.white),
                        const SizedBox(width: 8),
                        Text(
                          settings.isPremium
                              ? 'Hangout Premium Active'
                              : 'Hangout Premium',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      settings.isPremium
                          ? 'Lifetime unlock active on this account.'
                          : 'One-time lifetime unlock • Ad-free & advanced customization',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.88),
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: HangoutSpacing.lg),

            // Playback & Audio
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.equalizer_rounded),
                    title: const Text('Audio Studio'),
                    subtitle: const Text('10-band equalizer, presets & effects'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/audio-studio'),
                  ),
                  const Divider(),
                  SwitchListTile(
                    secondary: const Icon(Icons.graphic_eq_rounded),
                    title: const Text('Gapless Playback'),
                    value: settings.gaplessPlayback,
                    onChanged: (v) => ref
                        .read(appSettingsProvider.notifier)
                        .setGaplessPlayback(v),
                  ),
                  const Divider(),
                  SwitchListTile(
                    secondary: const Icon(Icons.headset_off_rounded),
                    title: const Text('Pause on Headset Unplug'),
                    value: settings.pauseOnUnplug,
                    onChanged: (v) => ref
                        .read(appSettingsProvider.notifier)
                        .setPauseOnUnplug(v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: HangoutSpacing.md),

            // Appearance
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.palette_outlined),
                    title: const Text('Theme'),
                    subtitle: Text(settings.themeMode.name.toUpperCase()),
                    trailing: SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                        ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                      ],
                      selected: {
                        settings.themeMode == ThemeMode.light
                            ? ThemeMode.light
                            : ThemeMode.dark,
                      },
                      onSelectionChanged: (sel) => ref
                          .read(appSettingsProvider.notifier)
                          .setThemeMode(sel.first),
                    ),
                  ),
                  const Divider(),
                  SwitchListTile(
                    secondary: const Icon(Icons.motion_photos_off_outlined),
                    title: const Text('Reduced Motion'),
                    value: settings.reducedMotion,
                    onChanged: (v) => ref
                        .read(appSettingsProvider.notifier)
                        .setReducedMotion(v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: HangoutSpacing.md),

            // Privacy & State Diagnostics (for QA & user control)
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: const Text('Privacy & Permissions'),
                    subtitle: Text(
                      'Audio access: ${settings.permissionState.name} • Local-first',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/onboarding'),
                  ),
                  const Divider(),
                  SwitchListTile(
                    secondary: const Icon(Icons.cloud_off_outlined),
                    title: const Text('Simulate Discover Offline'),
                    value: settings.discoverOffline,
                    onChanged: (v) => ref
                        .read(appSettingsProvider.notifier)
                        .setDiscoverOffline(v),
                  ),
                  const Divider(),
                  SwitchListTile(
                    secondary: const Icon(Icons.speaker_group_outlined),
                    title: const Text('Audio Effects Supported'),
                    value: settings.audioEffectsSupported,
                    onChanged: (v) => ref
                        .read(appSettingsProvider.notifier)
                        .setAudioEffectsSupported(v),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.bug_report_outlined),
                    title: const Text('Library State Preview'),
                    subtitle: Text('Current: ${settings.libraryLoadState.name}'),
                    trailing: DropdownButton<LibraryLoadState>(
                      value: settings.libraryLoadState,
                      underline: const SizedBox.shrink(),
                      onChanged: (v) {
                        if (v != null) {
                          ref
                              .read(appSettingsProvider.notifier)
                              .setLibraryLoadState(v);
                        }
                      },
                      items: LibraryLoadState.values
                          .map((e) => DropdownMenuItem(
                                value: e,
                                child: Text(e.name),
                              ))
                          .toList(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: HangoutSpacing.md),

            Card(
              child: const ListTile(
                leading: Icon(Icons.info_outline_rounded),
                title: Text('About Hangout'),
                subtitle: Text('Version 1.0.0 • Phase 1 Shell'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
