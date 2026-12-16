import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/data/eq_defaults.dart';
import '../../core/models/music_models.dart';
import '../../core/state/hangout_providers.dart';
import '../../design_system/components/hangout_artwork.dart';
import '../../design_system/components/hangout_widgets.dart';
import '../../design_system/tokens.dart';

class AudioStudioScreen extends ConsumerStatefulWidget {
  const AudioStudioScreen({super.key});

  @override
  ConsumerState<AudioStudioScreen> createState() => _AudioStudioScreenState();
}

class _AudioStudioScreenState extends ConsumerState<AudioStudioScreen> {
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final studio = ref.watch(audioStudioProvider);
    final player = ref.watch(playerProvider);
    final settings = ref.watch(appSettingsProvider);
    final track = player.currentTrack;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Audio Studio'),
            Text(
              'Applies to Hangout playback session',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(fontSize: 12),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(HangoutSpacing.md),
        children: [
          if (!settings.audioEffectsSupported) ...[
            Container(
              padding: const EdgeInsets.all(HangoutSpacing.md),
              margin: const EdgeInsets.only(bottom: HangoutSpacing.md),
              decoration: BoxDecoration(
                color: c.warning.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(HangoutRadii.md),
                border: Border.all(color: c.warning.withValues(alpha: 0.45)),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline_rounded, color: c.warning),
                  const SizedBox(width: HangoutSpacing.sm),
                  Expanded(
                    child: Text(
                      'Hardware audio effects are unavailable on the current output route or device.',
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: c.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Active Track Preview
          if (track != null)
            Card(
              child: ListTile(
                leading: HangoutArtwork(seed: track.artworkSeed, size: 46),
                title: Text(track.title),
                subtitle: Text(track.artist),
                trailing: IconButton(
                  onPressed: () =>
                      ref.read(playerProvider.notifier).togglePlayPause(),
                  icon: Icon(
                    player.isPlaying
                        ? Icons.pause_circle_filled_rounded
                        : Icons.play_circle_filled_rounded,
                    color: c.accentPrimary,
                    size: 34,
                  ),
                ),
              ),
            ),
          const SizedBox(height: HangoutSpacing.md),

          // Segment Switcher: Equalizer / Effects
          Row(
            children: [
              Expanded(
                child: HangoutPillChip(
                  label: 'Equalizer',
                  selected: _selectedTab == 0,
                  onTap: () => setState(() => _selectedTab = 0),
                ),
              ),
              const SizedBox(width: HangoutSpacing.xs),
              Expanded(
                child: HangoutPillChip(
                  label: 'Effects',
                  selected: _selectedTab == 1,
                  onTap: () => setState(() => _selectedTab = 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: HangoutSpacing.md),

          if (_selectedTab == 0) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(HangoutSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '10-Band Equalizer',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Switch(
                          value:
                              studio.eqEnabled &&
                              settings.audioEffectsSupported,
                          onChanged: settings.audioEffectsSupported
                              ? (v) => ref
                                    .read(audioStudioProvider.notifier)
                                    .toggleEq(v)
                              : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: HangoutSpacing.sm),

                    // 10 Vertical Sliders
                    SizedBox(
                      height: 190,
                      child: Row(
                        children: List.generate(10, (i) {
                          final gain = studio.bandsDb[i];
                          return Expanded(
                            child: Column(
                              children: [
                                Text(
                                  gain >= 0
                                      ? '+${gain.round()}'
                                      : '${gain.round()}',
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        fontSize: 10.5,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                ),
                                Expanded(
                                  child: RotatedBox(
                                    quarterTurns: 3,
                                    child: Slider(
                                      min: -12,
                                      max: 12,
                                      value: gain,
                                      onChanged:
                                          (studio.eqEnabled &&
                                              settings.audioEffectsSupported)
                                          ? (v) => ref
                                                .read(
                                                  audioStudioProvider.notifier,
                                                )
                                                .setBandGain(i, v)
                                          : null,
                                    ),
                                  ),
                                ),
                                Text(
                                  EqDefaults.bandLabels[i],
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(fontSize: 10.5),
                                ),
                              ],
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: HangoutSpacing.md),

            const HangoutSectionHeader(title: 'Presets'),
            const SizedBox(height: HangoutSpacing.xs),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final preset in studio.presets)
                  GestureDetector(
                    onLongPress: preset.isCustom
                        ? () => _confirmDelete(context, ref, preset)
                        : null,
                    child: HangoutPillChip(
                      label: preset.name,
                      selected: studio.activePresetId == preset.id,
                      onTap: () => ref
                          .read(audioStudioProvider.notifier)
                          .selectPreset(preset),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: HangoutSpacing.md),

            // Spectrum curve preview driven by EQ state
            Container(
              height: 68,
              padding: const EdgeInsets.symmetric(
                horizontal: HangoutSpacing.md,
                vertical: HangoutSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: c.bgElevated,
                borderRadius: BorderRadius.circular(HangoutRadii.md),
                border: Border.all(color: c.borderSubtle),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(20, (i) {
                  final bandValue = studio.bandsDb[i ~/ 2];
                  final normalized = ((bandValue + 12) / 24).clamp(0.15, 1.0);
                  return Container(
                    width: 6,
                    height: 44 * normalized,
                    decoration: BoxDecoration(
                      color: studio.eqEnabled
                          ? c.accentPrimary
                          : c.textMuted.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: HangoutSpacing.md),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        ref.read(audioStudioProvider.notifier).reset(),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(HangoutRadii.pill),
                      ),
                    ),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Reset'),
                  ),
                ),
                const SizedBox(width: HangoutSpacing.sm),
                Expanded(
                  child: HangoutPrimaryButton(
                    key: const Key('eq_save_preset'),
                    label: 'Save Preset',
                    icon:
                        ref.watch(
                          appSettingsProvider.select((s) => s.premiumAccess),
                        )
                        ? Icons.check_rounded
                        : Icons.lock_rounded,
                    onPressed: () => ref.read(appSettingsProvider).premiumAccess
                        ? _showSavePresetDialog(context, ref)
                        : context.push('/premium'),
                  ),
                ),
              ],
            ),
          ] else ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(HangoutSpacing.md),
                child: Column(
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Bass Boost'),
                      subtitle: const Text(
                        'Low-frequency enhancement when supported by output hardware',
                      ),
                      value:
                          studio.bassBoostEnabled &&
                          settings.audioEffectsSupported,
                      onChanged: settings.audioEffectsSupported
                          ? (v) => ref
                                .read(audioStudioProvider.notifier)
                                .toggleBassBoost(v)
                          : null,
                    ),
                    if (studio.bassBoostEnabled &&
                        settings.audioEffectsSupported)
                      Slider(
                        value: studio.bassBoostStrength,
                        onChanged: (v) => ref
                            .read(audioStudioProvider.notifier)
                            .setBassBoostStrength(v),
                      ),
                    const Divider(),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Spatial Virtualizer'),
                      subtitle: const Text(
                        'Subtle stereo widening for headphones',
                      ),
                      value:
                          studio.virtualizerEnabled &&
                          settings.audioEffectsSupported,
                      onChanged: settings.audioEffectsSupported
                          ? (v) => ref
                                .read(audioStudioProvider.notifier)
                                .toggleVirtualizer(v)
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref, EqPreset preset) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete "${preset.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              ref
                  .read(audioStudioProvider.notifier)
                  .deleteCustomPreset(preset.id);
              Navigator.pop(ctx);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showSavePresetDialog(BuildContext context, WidgetRef ref) {
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Save EQ Preset'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Preset name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              ref
                  .read(audioStudioProvider.notifier)
                  .saveCustomPreset(ctrl.text);
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
