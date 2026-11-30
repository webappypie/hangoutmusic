import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/music_models.dart';
import '../../core/state/hangout_providers.dart';
import '../../design_system/components/hangout_widgets.dart';
import '../../design_system/tokens.dart';

class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(HangoutSpacing.xl),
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
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'HANGOUT',
                        style: textTheme.titleMedium?.copyWith(
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Your Music. Your World.',
                        style: textTheme.bodyMedium?.copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
              const Spacer(),
              Text(
                'Private, offline-first music built for your collection.',
                style: textTheme.headlineMedium?.copyWith(fontSize: 28),
              ),
              const SizedBox(height: HangoutSpacing.md),
              _FeatureRow(
                icon: Icons.offline_bolt_rounded,
                title: '100% Offline Playback',
                subtitle: 'No login required. Your audio files never leave your device.',
              ),
              const SizedBox(height: HangoutSpacing.md),
              _FeatureRow(
                icon: Icons.equalizer_rounded,
                title: 'Real Audio Studio',
                subtitle: '10-band equalizer and hardware-backed sound controls.',
              ),
              const SizedBox(height: HangoutSpacing.md),
              _FeatureRow(
                icon: Icons.folder_open_rounded,
                title: 'Audio Access Rationale',
                subtitle:
                    'Hangout only reads audio files on your device so you can browse and play your music.',
              ),
              const Spacer(),
              HangoutPrimaryButton(
                label: 'Allow Audio Access & Continue',
                icon: Icons.music_note_rounded,
                onPressed: () {
                  ref
                      .read(appSettingsProvider.notifier)
                      .completeOnboarding(MediaPermissionState.granted);
                  context.go('/home');
                },
              ),
              const SizedBox(height: HangoutSpacing.xs),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: TextButton(
                  onPressed: () {
                    ref
                        .read(appSettingsProvider.notifier)
                        .completeOnboarding(MediaPermissionState.denied);
                    context.go('/home');
                  },
                  child: const Text('Not Now (Explore Without Local Files)'),
                ),
              ),
            ],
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
