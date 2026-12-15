import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ads/ads_service.dart';
import '../ads/ad_slots.dart';

import '../../core/models/music_models.dart';
import '../../core/state/hangout_providers.dart';
import '../../design_system/components/hangout_artwork.dart';
import '../../design_system/components/hangout_widgets.dart';
import '../../design_system/tokens.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  int _selectedCategory = 0;
  static const _categories = [
    'Songs',
    'Albums',
    'Artists',
    'Folders',
    'Genres',
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final settings = ref.watch(appSettingsProvider);
    final library = ref.watch(libraryProvider);
    final player = ref.watch(playerProvider);
    final tracks = library.filteredTracks;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                HangoutSpacing.md,
                HangoutSpacing.md,
                HangoutSpacing.md,
                HangoutSpacing.xs,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Library',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        Text(
                          'Your personal music collection',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<LibrarySortOrder>(
                    tooltip: 'Sort library',
                    icon: const Icon(Icons.sort_rounded),
                    initialValue: library.sortOrder,
                    onSelected: (order) =>
                        ref.read(libraryProvider.notifier).setSortOrder(order),
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: LibrarySortOrder.recentlyAdded,
                        child: Text('Recently Added'),
                      ),
                      PopupMenuItem(
                        value: LibrarySortOrder.titleAsc,
                        child: Text('Title (A–Z)'),
                      ),
                      PopupMenuItem(
                        value: LibrarySortOrder.artistAsc,
                        child: Text('Artist (A–Z)'),
                      ),
                      PopupMenuItem(
                        value: LibrarySortOrder.durationDesc,
                        child: Text('Longest First'),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Search bar
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: HangoutSpacing.md,
              ),
              child: TextField(
                onChanged: (q) =>
                    ref.read(libraryProvider.notifier).setSearchQuery(q),
                decoration: InputDecoration(
                  hintText: 'Search in your library...',
                  prefixIcon: Icon(Icons.search_rounded, color: c.textMuted),
                  filled: true,
                  fillColor: c.bgElevated,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(HangoutRadii.pill),
                    borderSide: BorderSide(color: c.borderSubtle),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(HangoutRadii.pill),
                    borderSide: BorderSide(color: c.borderSubtle),
                  ),
                ),
              ),
            ),
            const SizedBox(height: HangoutSpacing.sm),

            // Category chips
            SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: HangoutSpacing.md,
                ),
                itemCount: _categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, index) => HangoutPillChip(
                  label: _categories[index],
                  selected: _selectedCategory == index,
                  onTap: () => setState(() => _selectedCategory = index),
                ),
              ),
            ),
            const SizedBox(height: HangoutSpacing.sm),

            // Body with full state coverage
            Expanded(
              child: _buildBody(context, settings, library, player, tracks),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AppSettingsState settings,
    LibraryState library,
    PlayerState player,
    List<Track> tracks,
  ) {
    if (settings.permissionState == MediaPermissionState.denied) {
      return HangoutStateView(
        kind: HangoutViewStateKind.permissionDenied,
        title: 'Media permission required',
        message: 'Allow audio access to scan and organize your local music.',
        actionLabel: 'Allow access',
        onAction: () => ref.read(libraryProvider.notifier).scanDeviceLibrary(),
      );
    }

    switch (settings.libraryLoadState) {
      case LibraryLoadState.idle:
        if (tracks.isEmpty &&
            settings.permissionState != MediaPermissionState.granted) {
          return HangoutStateView(
            kind: HangoutViewStateKind.empty,
            title: 'Play music saved on this phone',
            message: 'Allow music access to browse your songs. Files stay on your device.',
            actionLabel: 'Allow access',
            onAction: () =>
                ref.read(libraryProvider.notifier).scanDeviceLibrary(),
          );
        }
        return const HangoutStateView(
          kind: HangoutViewStateKind.loading,
          title: 'Getting your library ready…',
          message: 'Reading your music on this phone.',
        );
      case LibraryLoadState.loading:
        return const HangoutStateView(
          kind: HangoutViewStateKind.loading,
          title: 'Scanning your audio library...',
          message: 'Reading MediaStore tags off the main thread.',
        );
      case LibraryLoadState.error:
        return HangoutStateView(
          kind: HangoutViewStateKind.error,
          title: 'Could not read MediaStore',
          message: 'A recoverable indexing error occurred. Try rescanning.',
          actionLabel: 'Retry scan',
          onAction: () =>
              ref.read(libraryProvider.notifier).scanDeviceLibrary(),
        );
      case LibraryLoadState.empty:
        return HangoutStateView(
          kind: HangoutViewStateKind.empty,
          title: 'No audio files found',
          message: 'Add MP3, FLAC, AAC, or WAV files to your device to see them here.',
          actionLabel: 'Rescan',
          onAction: () =>
              ref.read(libraryProvider.notifier).scanDeviceLibrary(),
        );
      case LibraryLoadState.ready:
        if (tracks.isEmpty) {
          return HangoutStateView(
            kind: HangoutViewStateKind.empty,
            title: 'No matching tracks',
            message: 'Try clearing your search filter or excluded folders.',
            actionLabel: 'Clear Search',
            onAction: () =>
                ref.read(libraryProvider.notifier).setSearchQuery(''),
          );
        }

        if (_selectedCategory == 1) {
          // Albums Grid
          final albums = <String, List<Track>>{};
          for (final t in tracks) {
            albums.putIfAbsent(t.album, () => []).add(t);
          }
          final entries = albums.entries.toList();
          return GridView.builder(
            padding: const EdgeInsets.all(HangoutSpacing.md),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: HangoutSpacing.sm,
              mainAxisSpacing: HangoutSpacing.sm,
              childAspectRatio: 0.84,
            ),
            itemCount: entries.length,
            itemBuilder: (_, idx) {
              final albumTracks = entries[idx].value;
              final first = albumTracks.first;
              return Card(
                child: InkWell(
                  onTap: () => ref
                      .read(playerProvider.notifier)
                      .playTrack(first, newQueue: albumTracks),
                  borderRadius: BorderRadius.circular(HangoutRadii.md),
                  child: Padding(
                    padding: const EdgeInsets.all(HangoutSpacing.xs),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: LayoutBuilder(
                            builder: (_, constraints) => HangoutArtwork(
                              seed: first.artworkSeed,
                              size: constraints.maxWidth,
                              hasEmbeddedArt: first.hasEmbeddedArt,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          entries[idx].key,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontSize: 14),
                        ),
                        Text(
                          '${first.artist} • ${albumTracks.length} songs',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        }

        if (_selectedCategory >= 2) {
          // Artists / Folders / Genres grouped list
          final grouped = <String, List<Track>>{};
          for (final t in tracks) {
            final key = switch (_selectedCategory) {
              2 => t.artist,
              3 => t.folder,
              _ => t.genre,
            };
            grouped.putIfAbsent(key, () => []).add(t);
          }
          final entries = grouped.entries.toList();
          return ListView.separated(
            padding: const EdgeInsets.all(HangoutSpacing.md),
            itemCount: entries.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (_, idx) {
              final entry = entries[idx];
              return Card(
                child: ListTile(
                  leading: HangoutArtwork(
                    seed: entry.value.first.artworkSeed,
                    size: 46,
                  ),
                  title: Text(entry.key),
                  subtitle: Text('${entry.value.length} tracks'),
                  trailing: const Icon(Icons.play_arrow_rounded),
                  onTap: () => ref
                      .read(playerProvider.notifier)
                      .playTrack(entry.value.first, newQueue: entry.value),
                ),
              );
            },
          );
        }

        // Songs list
        final ads = ref.watch(adsAllowedProvider);
        const interleave = NativeAdInterleave(firstAfter: 6, every: 15);
        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: HangoutSpacing.xs),
          itemCount: interleave.itemCount(tracks.length, enabled: ads),
          itemBuilder: (_, i) {
            final slot = interleave.resolve(i, tracks.length, enabled: ads);
            if (slot.isAd) {
              return const NativeAdSlot(
                placementKey: AdPlacements.libraryListNative,
                padding: EdgeInsets.fromLTRB(
                  HangoutSpacing.xs,
                  HangoutSpacing.xs,
                  HangoutSpacing.xs,
                  HangoutSpacing.xs,
                ),
              );
            }
            final idx = slot.row;
            final track = tracks[idx];
            return HangoutTrackTile(
              title: track.title,
              subtitle: '${track.artist} • ${track.album}',
              durationText: track.durationFormatted,
              artworkSeed: track.artworkSeed,
              isPlaying: player.currentTrack?.id == track.id,
              isFavorite: library.favoriteIds.contains(track.id),
              onFavoriteToggle: () =>
                  ref.read(libraryProvider.notifier).toggleFavorite(track.id),
              onTap: () => ref
                  .read(playerProvider.notifier)
                  .playTrack(track, newQueue: tracks),
            );
          },
        );
    }
  }
}
