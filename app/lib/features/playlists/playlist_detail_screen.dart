import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/state/hangout_providers.dart';
import '../../design_system/components/hangout_artwork.dart';
import '../../design_system/components/hangout_widgets.dart';
import '../../design_system/tokens.dart';

class PlaylistDetailScreen extends ConsumerWidget {
  const PlaylistDetailScreen({super.key, required this.playlistId});

  final String playlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final library = ref.watch(libraryProvider);
    final player = ref.watch(playerProvider);
    final playlist = library.playlists
        .where((p) => p.id == playlistId)
        .firstOrNull;

    if (playlist == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Playlist')),
        body: const HangoutStateView(
          kind: HangoutViewStateKind.error,
          title: 'Playlist not found',
          message: 'This playlist may have been deleted.',
        ),
      );
    }

    final tracks = library.tracks
        .where((t) => playlist.trackIds.contains(t.id))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(playlist.name),
        actions: [
          IconButton(
            onPressed: () => _showAddTracksSheet(context, ref, playlist.id),
            tooltip: 'Add songs',
            icon: const Icon(Icons.playlist_add_rounded),
          ),
        ],
      ),
      body: tracks.isEmpty
          ? HangoutStateView(
              kind: HangoutViewStateKind.empty,
              title: 'No songs in this playlist',
              message: 'Add tracks from your local library to get started.',
              actionLabel: 'Add Songs',
              onAction: () => _showAddTracksSheet(context, ref, playlist.id),
            )
          : ListView(
              padding: const EdgeInsets.all(HangoutSpacing.md),
              children: [
                Row(
                  children: [
                    HangoutArtwork(
                      seed: playlist.artworkSeed,
                      size: 88,
                      radius: HangoutRadii.md,
                    ),
                    const SizedBox(width: HangoutSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            playlist.name,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            playlist.description,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${tracks.length} songs',
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: HangoutSpacing.md),
                HangoutPrimaryButton(
                  label: 'Play Playlist',
                  icon: Icons.play_arrow_rounded,
                  onPressed: () => ref
                      .read(playerProvider.notifier)
                      .playTrack(tracks.first, newQueue: tracks),
                ),
                const SizedBox(height: HangoutSpacing.md),
                for (final track in tracks)
                  HangoutTrackTile(
                    title: track.title,
                    subtitle: track.artist,
                    durationText: track.durationFormatted,
                    artworkSeed: track.artworkSeed,
                    isPlaying: player.currentTrack?.id == track.id,
                    onTap: () => ref
                        .read(playerProvider.notifier)
                        .playTrack(track, newQueue: tracks),
                    trailing: IconButton(
                      tooltip: 'Remove from playlist',
                      icon: const Icon(Icons.remove_circle_outline_rounded),
                      onPressed: () => ref
                          .read(libraryProvider.notifier)
                          .removeTrackFromPlaylist(playlist.id, track.id),
                    ),
                  ),
              ],
            ),
    );
  }

  void _showAddTracksSheet(
    BuildContext context,
    WidgetRef ref,
    String playlistId,
  ) {
    final library = ref.read(libraryProvider);
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(HangoutSpacing.md),
          children: [
            Text('Add to Playlist', style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: HangoutSpacing.sm),
            for (final track in library.tracks)
              ListTile(
                leading: HangoutArtwork(seed: track.artworkSeed, size: 42),
                title: Text(track.title),
                subtitle: Text(track.artist),
                trailing: const Icon(Icons.add_rounded),
                onTap: () {
                  ref
                      .read(libraryProvider.notifier)
                      .addTrackToPlaylist(playlistId, track.id);
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    );
  }
}
