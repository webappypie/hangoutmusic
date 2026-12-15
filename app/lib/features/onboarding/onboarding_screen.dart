import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/music_models.dart';
import '../../core/state/hangout_providers.dart';
import '../../design_system/components/hangout_widgets.dart';
import '../../design_system/tokens.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  bool _busy = false;

  Future<void> _allowMusic() async {
    setState(() => _busy = true);
    // Triggers the real Android READ_MEDIA_AUDIO / READ_EXTERNAL_STORAGE prompt.
    await ref.read(libraryProvider.notifier).scanDeviceLibrary();
    if (!mounted) return;
    final permission = ref.read(appSettingsProvider).permissionState;
    ref.read(appSettingsProvider.notifier).completeOnboarding(permission);
    context.go('/home');
  }

  void _radioOnly() {
    ref
        .read(appSettingsProvider.notifier)
        .completeOnboarding(MediaPermissionState.notRequested);
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.all(HangoutSpacing.xl),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - HangoutSpacing.xl * 2,
              ),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: c.accentPrimary,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.graphic_eq_rounded,
                            color: c.onAccent,
                          ),
                        ),
                        const SizedBox(width: HangoutSpacing.sm),
                        Text(
                          'HANGOUT',
                          style: textTheme.titleMedium?.copyWith(
                            letterSpacing: 1.4,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    const SizedBox(height: HangoutSpacing.xl),
                    Text(
                      'Music that moves with you.',
                      style: textTheme.headlineMedium?.copyWith(fontSize: 30),
                    ),
                    const SizedBox(height: HangoutSpacing.xs),
                    Text(
                      'Live radio from wherever you are, your own songs offline, and listening modes for every part of the day.',
                      style: textTheme.bodyLarge?.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                    const SizedBox(height: HangoutSpacing.xl),
                    const _FeatureRow(
                      icon: Icons.cell_tower_rounded,
                      title: 'Radio from your area',
                      subtitle: 'Thousands of internet stations. Choose a country, or share your approximate area once — never tracked.',
                    ),
                    const SizedBox(height: HangoutSpacing.md),
                    const _FeatureRow(
                      icon: Icons.library_music_rounded,
                      title: 'Your music, offline',
                      subtitle: 'Songs saved on this phone play without an account. Files never leave your device.',
                    ),
                    const SizedBox(height: HangoutSpacing.md),
                    const _FeatureRow(
                      icon: Icons.wb_twilight_rounded,
                      title: 'Modes, not guesses',
                      subtitle: 'Focus, Night Drive, Sleep and more. Suggestions use only the time of day, and you\'re always in control.',
                    ),
                    const Spacer(),
                    const SizedBox(height: HangoutSpacing.xl),
                    HangoutPrimaryButton(
                      label: 'Allow music access',
                      icon: Icons.music_note_rounded,
                      isLoading: _busy,
                      onPressed: _busy ? null : _allowMusic,
                    ),
                    const SizedBox(height: HangoutSpacing.xs),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: TextButton(
                        onPressed: _busy ? null : _radioOnly,
                        child: const Text('Start with radio only'),
                      ),
                    ),
                    Text(
                      'Music access lets Hangout read audio files on this phone. You can change this any time in Android settings.',
                      style: textTheme.bodySmall?.copyWith(color: c.textMuted),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: c.accentSoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: c.accentSecondary, size: 22),
        ),
        const SizedBox(width: HangoutSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 2),
              Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}
