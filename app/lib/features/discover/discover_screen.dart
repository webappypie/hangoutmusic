import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/data/dev_fixtures.dart';
import '../../core/state/hangout_providers.dart';
import '../../design_system/components/hangout_artwork.dart';
import '../../design_system/components/hangout_widgets.dart';
import '../../design_system/tokens.dart';

class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key});

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  String _selectedGenre = 'All';
  static const _genres = ['All', 'Indie Pop', 'Acoustic', 'Electronic', 'Ambient'];

  @override
  Widget build(BuildContext context, ) {
    final c = context.colors;
    final settings = ref.watch(appSettingsProvider);
    final library = ref.watch(libraryProvider);
    final player = ref.watch(playerProvider);

    if (settings.discoverOffline) {
      return Scaffold(
        body: SafeArea(
          child: HangoutStateView(
            kind: HangoutViewStateKind.offline,
            title: 'Discover is offline',
            message:
                'Connect to the internet to browse rights-cleared independent music, or return to your local library.',
            actionLabel: 'Retry Connection',
            onAction: () =>
                ref.read(appSettingsProvider.notifier).setDiscoverOffline(false),
          ),
        ),
      );
    }

    final releases = DevFixtures.tracks.where((t) {
      if (_selectedGenre == 'All') return true;
      return t.genre == _selectedGenre;
    }).toList();

    final featured = DevFixtures.discoverArtists.first;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(HangoutSpacing.md),
          children: [
            Text(
              'Discover',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            Text(
              'Independent & rights-cleared music only (Pilot Fixtures)',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: HangoutSpacing.md),

            // Featured Independent Artist
            Container(
              padding: const EdgeInsets.all(HangoutSpacing.lg),
              decoration: BoxDecoration(
                color: c.bgElevated,
                borderRadius: BorderRadius.circular(HangoutRadii.lg),
                border: Border.all(color: c.borderSubtle),
              ),
              child: Row(
                children: [
                  HangoutArtwork(
                    seed: featured.artworkSeed,
                    size: 84,
                    radius: HangoutRadii.md,
                  ),
                  const SizedBox(width: HangoutSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: c.accentSoft,
                            borderRadius: BorderRadius.circular(HangoutRadii.pill),
                          ),
                          child: Text(
                            'ARTIST SPOTLIGHT',
                            style: TextStyle(
                              color: c.accentSecondary,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          featured.name,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          featured.genre,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          featured.licenseNote,
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(color: c.success, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: HangoutSpacing.lg),

            // Genre Filter Chips
            SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _genres.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final genre = _genres[idx];
                  return HangoutPillChip(
                    label: genre,
                    selected: _selectedGenre == genre,
                    onTap: () => setState(() => _selectedGenre = genre),
                  );
                },
              ),
            ),
            const SizedBox(height: HangoutSpacing.md),

            const HangoutSectionHeader(title: 'Licensed Releases'),
            const SizedBox(height: HangoutSpacing.xs),
            for (final track in releases)
              HangoutTrackTile(
                title: track.title,
                subtitle: '${track.artist} • ${track.genre}',
                durationText: track.durationFormatted,
                artworkSeed: track.artworkSeed,
                isPlaying: player.currentTrack?.id == track.id,
                isFavorite: library.favoriteIds.contains(track.id),
                onFavoriteToggle: () =>
                    ref.read(libraryProvider.notifier).toggleFavorite(track.id),
                onTap: () => ref
                    .read(playerProvider.notifier)
                    .playTrack(track, newQueue: releases),
              ),
          ],
        ),
      ),
    );
  }
}
