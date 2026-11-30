import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/state/hangout_providers.dart';
import '../tokens.dart';
import 'hangout_artwork.dart';

class HangoutMiniPlayer extends ConsumerWidget {
  const HangoutMiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(playerProvider);
    final track = player.currentTrack;
    if (track == null) return const SizedBox.shrink();

    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        HangoutSpacing.sm,
        0,
        HangoutSpacing.sm,
        HangoutSpacing.xs,
      ),
      child: Material(
        color: c.bgElevated,
        borderRadius: BorderRadius.circular(HangoutRadii.md),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push('/now-playing'),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(HangoutRadii.md),
              border: Border.all(color: c.borderSubtle),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: HangoutSpacing.sm,
                    vertical: HangoutSpacing.xs,
                  ),
                  child: Row(
                    children: [
                      HangoutArtwork(
                        seed: track.artworkSeed,
                        size: 44,
                        hasEmbeddedArt: track.hasEmbeddedArt,
                      ),
                      const SizedBox(width: HangoutSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              track.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontSize: 14.5),
                            ),
                            Text(
                              track.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(fontSize: 12.5),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () =>
                            ref.read(playerProvider.notifier).togglePlayPause(),
                        tooltip: player.isPlaying ? 'Pause' : 'Play',
                        icon: Icon(
                          player.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: c.textPrimary,
                        ),
                      ),
                      IconButton(
                        onPressed: () => context.push('/queue'),
                        tooltip: 'Open queue',
                        icon: Icon(
                          Icons.queue_music_rounded,
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                LinearProgressIndicator(
                  value: player.progress,
                  minHeight: 2.5,
                  backgroundColor: c.bgSurfaceHighlight,
                  valueColor: AlwaysStoppedAnimation<Color>(c.accentPrimary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
