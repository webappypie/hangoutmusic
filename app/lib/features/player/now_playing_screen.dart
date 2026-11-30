import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/music_models.dart';
import '../../core/state/hangout_providers.dart';
import '../../design_system/components/hangout_artwork.dart';
import '../../design_system/components/hangout_widgets.dart';
import '../../design_system/tokens.dart';
import 'radio_now_playing.dart';

class NowPlayingScreen extends ConsumerWidget {
  const NowPlayingScreen({super.key});

  String _formatDuration(Duration d) {
    final m = d.inMinutes;
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final player = ref.watch(playerProvider);
    final library = ref.watch(libraryProvider);
    final track = player.currentTrack;

    if (player.station != null) {
      return RadioNowPlaying(
        onSleepTimer: () => _showSleepTimerSheet(context, ref),
      );
    }

    if (track == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Now Playing')),
        body: HangoutStateView(
          kind: HangoutViewStateKind.empty,
          title: 'Nothing playing right now',
          message:
              'Pick a song from your library or playlists to start listening.',
          actionLabel: 'Browse Library',
          onAction: () => context.go('/library'),
        ),
      );
    }

    final isFav = library.favoriteIds.contains(track.id);
    final remaining = track.duration - player.position;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: HangoutSpacing.lg,
            vertical: HangoutSpacing.sm,
          ),
          child: Column(
            children: [
              // Top bar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    tooltip: 'Close player',
                    icon: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 30,
                    ),
                  ),
                  Column(
                    children: [
                      Text(
                        'Now Playing',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        track.album,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: () => _showSleepTimerSheet(context, ref),
                    tooltip: 'Sleep timer',
                    icon: Icon(
                      player.sleepTimerMinutes != null
                          ? Icons.bedtime_rounded
                          : Icons.bedtime_outlined,
                      color: player.sleepTimerMinutes != null
                          ? c.accentSecondary
                          : c.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: HangoutSpacing.sm),

              // Hero Artwork (responsive to both width and available height)
              Expanded(
                child: Center(
                  child: LayoutBuilder(
                    builder: (_, constraints) {
                      final side = constraints.biggest.shortestSide;
                      final artSize = (side * 0.9).clamp(140.0, 340.0);
                      return Hero(
                        tag: 'now_playing_art',
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              HangoutRadii.lg,
                            ),
                            border: Border.all(color: c.borderSubtle, width: 1),
                            boxShadow: [
                              BoxShadow(
                                color: c.accentPrimary.withValues(alpha: 0.22),
                                blurRadius: 32,
                                offset: const Offset(0, 14),
                              ),
                            ],
                          ),
                          child: HangoutArtwork(
                            seed: track.artworkSeed,
                            size: artSize,
                            radius: HangoutRadii.lg,
                            hasEmbeddedArt: track.hasEmbeddedArt,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: HangoutSpacing.sm),

              // Title, Artist, Favorite
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          track.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(color: c.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => ref
                        .read(libraryProvider.notifier)
                        .toggleFavorite(track.id),
                    tooltip: isFav ? 'Remove favorite' : 'Add favorite',
                    icon: Icon(
                      isFav
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: isFav ? c.accentPrimary : c.textSecondary,
                      size: 28,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: HangoutSpacing.sm),

              // Seek Bar
              Semantics(
                label: 'Playback progress',
                child: Slider(
                  value: player.progress,
                  onChanged: (v) {
                    final ms = (track.duration.inMilliseconds * v).round();
                    ref
                        .read(playerProvider.notifier)
                        .seek(Duration(milliseconds: ms));
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _formatDuration(player.position),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 12,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (player.sleepTimerMinutes != null)
                      Text(
                        'Sleep: ${player.sleepTimerMinutes}m',
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: c.accentSecondary),
                      ),
                    Text(
                      '-${_formatDuration(remaining.isNegative ? Duration.zero : remaining)}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 12,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: HangoutSpacing.md),

              // Transport Controls
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: () =>
                        ref.read(playerProvider.notifier).toggleShuffle(),
                    tooltip: 'Shuffle',
                    icon: Icon(
                      Icons.shuffle_rounded,
                      color: player.shuffle ? c.accentPrimary : c.textSecondary,
                    ),
                  ),
                  IconButton(
                    onPressed: () =>
                        ref.read(playerProvider.notifier).skipPrevious(),
                    tooltip: 'Previous track',
                    icon: const Icon(Icons.skip_previous_rounded, size: 36),
                  ),
                  Semantics(
                    button: true,
                    label: player.isPlaying ? 'Pause' : 'Play',
                    child: InkWell(
                      onTap: () =>
                          ref.read(playerProvider.notifier).togglePlayPause(),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: c.accentPrimary,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          player.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: c.onAccent,
                          size: 38,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () =>
                        ref.read(playerProvider.notifier).skipNext(),
                    tooltip: 'Next track',
                    icon: const Icon(Icons.skip_next_rounded, size: 36),
                  ),
                  IconButton(
                    onPressed: () =>
                        ref.read(playerProvider.notifier).cycleRepeatMode(),
                    tooltip: 'Repeat mode',
                    icon: Icon(
                      player.repeatMode == PlaybackRepeatMode.one
                          ? Icons.repeat_one_rounded
                          : Icons.repeat_rounded,
                      color: player.repeatMode != PlaybackRepeatMode.off
                          ? c.accentPrimary
                          : c.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: HangoutSpacing.lg),

              // Bottom Utility Pills: Lyrics, Audio Studio, Queue
              Row(
                children: [
                  Expanded(
                    child: _UtilityPill(
                      icon: Icons.lyrics_outlined,
                      label: 'Lyrics',
                      onTap: () => context.push('/lyrics'),
                    ),
                  ),
                  const SizedBox(width: HangoutSpacing.xs),
                  Expanded(
                    child: _UtilityPill(
                      icon: Icons.equalizer_rounded,
                      label: 'Studio',
                      onTap: () => context.push('/audio-studio'),
                    ),
                  ),
                  const SizedBox(width: HangoutSpacing.xs),
                  Expanded(
                    child: _UtilityPill(
                      icon: Icons.queue_music_rounded,
                      label: 'Queue',
                      onTap: () => context.push('/queue'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: HangoutSpacing.xs),
            ],
          ),
        ),
      ),
    );
  }

  void _showSleepTimerSheet(BuildContext context, WidgetRef ref) {
    final options = [null, 15, 30, 45, 60];
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(HangoutSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Sleep Timer', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: HangoutSpacing.xs),
              for (final mins in options)
                ListTile(
                  leading: Icon(
                    mins == null
                        ? Icons.timer_off_outlined
                        : Icons.bedtime_outlined,
                  ),
                  title: Text(mins == null ? 'Off' : '$mins minutes'),
                  onTap: () {
                    ref.read(playerProvider.notifier).setSleepTimer(mins);
                    Navigator.pop(ctx);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UtilityPill extends StatelessWidget {
  const _UtilityPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.bgElevated,
      borderRadius: BorderRadius.circular(HangoutRadii.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(HangoutRadii.pill),
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(HangoutRadii.pill),
            border: Border.all(color: c.borderSubtle),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: c.textSecondary),
              const SizedBox(width: 6),
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: c.textPrimary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
