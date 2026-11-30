import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/music_models.dart';
import '../../core/state/hangout_providers.dart';
import '../../design_system/components/hangout_artwork.dart';
import '../../design_system/components/hangout_widgets.dart';
import '../../design_system/tokens.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final settings = ref.watch(appSettingsProvider);
    final library = ref.watch(libraryProvider);
    final player = ref.watch(playerProvider);
    final currentTrack = player.currentTrack;

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                HangoutSpacing.md,
                HangoutSpacing.sm,
                HangoutSpacing.md,
                HangoutSpacing.md,
              ),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Branded Top Bar
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: c.accentPrimary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.graphic_eq_rounded,
                          color: c.onAccent,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: HangoutSpacing.xs),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'HANGOUT',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.1,
                                  ),
                            ),
                            Text(
                              'Your Music. Your World.',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => context.push('/audio-studio'),
                        tooltip: 'Audio Studio',
                        icon: const Icon(Icons.equalizer_rounded),
                      ),
                      IconButton(
                        onPressed: () => context.push('/onboarding'),
                        tooltip: 'Permissions & Setup',
                        icon: const Icon(Icons.shield_outlined),
                      ),
                    ],
                  ),
                  const SizedBox(height: HangoutSpacing.md),

                  // Greeting
                  Text(
                    'Good evening',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Ready for your personal music space?',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: HangoutSpacing.md),

                  // Search Pill
                  InkWell(
                    onTap: () => context.go('/library'),
                    borderRadius: BorderRadius.circular(HangoutRadii.pill),
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(
                        horizontal: HangoutSpacing.md,
                      ),
                      decoration: BoxDecoration(
                        color: c.bgElevated,
                        borderRadius: BorderRadius.circular(HangoutRadii.pill),
                        border: Border.all(color: c.borderSubtle),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.search_rounded, color: c.textMuted, size: 20),
                          const SizedBox(width: HangoutSpacing.xs),
                          Expanded(
                            child: Text(
                              'Search songs, albums, artists...',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: c.textMuted),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: HangoutSpacing.lg),

                  if (settings.permissionState ==
                      MediaPermissionState.denied) ...[
                    HangoutStateView(
                      kind: HangoutViewStateKind.permissionDenied,
                      title: 'Audio access is turned off',
                      message:
                          'Grant audio permission to index your local tracks, or explore Discover for independent music.',
                      actionLabel: 'Grant Audio Access',
                      onAction: () => ref
                          .read(appSettingsProvider.notifier)
                          .setPermissionState(MediaPermissionState.granted),
                      secondaryLabel: 'Open Discover',
                      onSecondaryAction: () => context.go('/discover'),
                    ),
                  ] else ...[
                    // Daily Mix Hero Card
                    _HeroMixCard(
                      onPlay: () {
                        if (library.tracks.isNotEmpty) {
                          ref
                              .read(playerProvider.notifier)
                              .playTrack(library.tracks.first);
                        }
                      },
                    ),
                    const SizedBox(height: HangoutSpacing.lg),

                    // Continue Listening
                    if (currentTrack != null) ...[
                      HangoutSectionHeader(
                        title: 'Continue Listening',
                        actionLabel: 'Now Playing',
                        onAction: () => context.push('/now-playing'),
                      ),
                      const SizedBox(height: HangoutSpacing.xs),
                      Card(
                        child: InkWell(
                          onTap: () => context.push('/now-playing'),
                          borderRadius: BorderRadius.circular(HangoutRadii.md),
                          child: Padding(
                            padding: const EdgeInsets.all(HangoutSpacing.sm),
                            child: Row(
                              children: [
                                HangoutArtwork(
                                  seed: currentTrack.artworkSeed,
                                  size: 58,
                                ),
                                const SizedBox(width: HangoutSpacing.sm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        currentTrack.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                      Text(
                                        currentTrack.artist,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium,
                                      ),
                                      const SizedBox(height: 8),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(4),
                                        child: LinearProgressIndicator(
                                          value: player.progress,
                                          minHeight: 4,
                                          backgroundColor: c.bgSurfaceHighlight,
                                          valueColor: AlwaysStoppedAnimation(
                                            c.accentPrimary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: HangoutSpacing.xs),
                                IconButton.filled(
                                  onPressed: () => ref
                                      .read(playerProvider.notifier)
                                      .togglePlayPause(),
                                  style: IconButton.styleFrom(
                                    backgroundColor: c.accentPrimary,
                                    foregroundColor: c.onAccent,
                                  ),
                                  icon: Icon(
                                    player.isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: HangoutSpacing.lg),
                    ],

                    // Mood Mixes
                    const HangoutSectionHeader(title: 'Quick Moods'),
                    const SizedBox(height: HangoutSpacing.xs),
                    SizedBox(
                      height: 92,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _MoodTile(
                            label: 'Chill',
                            icon: Icons.nights_stay_rounded,
                            onTap: () => ref
                                .read(playerProvider.notifier)
                                .playTrack(library.tracks[1]),
                          ),
                          _MoodTile(
                            label: 'Focus',
                            icon: Icons.headphones_rounded,
                            onTap: () => ref
                                .read(playerProvider.notifier)
                                .playTrack(library.tracks[2]),
                          ),
                          _MoodTile(
                            label: 'Drive',
                            icon: Icons.directions_car_rounded,
                            onTap: () => ref
                                .read(playerProvider.notifier)
                                .playTrack(library.tracks[0]),
                          ),
                          _MoodTile(
                            label: 'Ambient',
                            icon: Icons.spa_rounded,
                            onTap: () => ref
                                .read(playerProvider.notifier)
                                .playTrack(library.tracks[4]),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: HangoutSpacing.lg),

                    // Recently Added
                    HangoutSectionHeader(
                      title: 'Recently Added',
                      actionLabel: 'See All',
                      onAction: () => context.go('/library'),
                    ),
                    const SizedBox(height: HangoutSpacing.xs),
                    for (final track in library.tracks.take(4))
                      HangoutTrackTile(
                        title: track.title,
                        subtitle: track.artist,
                        durationText: track.durationFormatted,
                        artworkSeed: track.artworkSeed,
                        isPlaying: currentTrack?.id == track.id,
                        isFavorite: library.favoriteIds.contains(track.id),
                        onFavoriteToggle: () => ref
                            .read(libraryProvider.notifier)
                            .toggleFavorite(track.id),
                        onTap: () => ref
                            .read(playerProvider.notifier)
                            .playTrack(track, newQueue: library.tracks),
                      ),
                  ],
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroMixCard extends StatelessWidget {
  const _HeroMixCard({required this.onPlay});

  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(HangoutSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(HangoutRadii.lg),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            c.accentPrimary.withValues(alpha: 0.92),
            const Color(0xFF311B6B),
          ],
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(HangoutRadii.pill),
                  ),
                  child: const Text(
                    'LOCAL MIX',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.9,
                    ),
                  ),
                ),
                const SizedBox(height: HangoutSpacing.sm),
                const Text(
                  'Daily Mix',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'A fresh offline rotation from your personal collection.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.86),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: HangoutSpacing.md),
          Semantics(
            button: true,
            label: 'Play Daily Mix',
            child: InkWell(
              onTap: onPlay,
              borderRadius: BorderRadius.circular(999),
              child: Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.play_arrow_rounded,
                  color: c.accentPrimary,
                  size: 30,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoodTile extends StatelessWidget {
  const _MoodTile({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(right: HangoutSpacing.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(HangoutRadii.md),
        child: Container(
          width: 96,
          padding: const EdgeInsets.all(HangoutSpacing.sm),
          decoration: BoxDecoration(
            color: c.bgElevated,
            borderRadius: BorderRadius.circular(HangoutRadii.md),
            border: Border.all(color: c.borderSubtle),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: c.accentSecondary, size: 24),
              const SizedBox(height: 8),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: c.textPrimary,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
