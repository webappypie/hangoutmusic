import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/ads/ads_service.dart';
import '../../core/state/hangout_providers.dart';
import '../../features/radio/station_widgets.dart';
import '../tokens.dart';
import 'hangout_artwork.dart';

class HangoutMiniPlayer extends ConsumerWidget {
  const HangoutMiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(playerProvider);
    if (!player.hasMedia) return const SizedBox.shrink();

    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final station = player.station;
    final track = player.currentTrack;
    final title = station?.name ?? track!.title;
    final subtitle = switch (player.status) {
      PlaybackStatus.buffering => 'Connecting…',
      PlaybackStatus.reconnecting => 'Reconnecting…',
      PlaybackStatus.error => player.errorMessage ?? 'Can\'t play right now',
      _ =>
        station != null
            ? (player.liveTitle ?? station.placeLabel)
            : track!.artist,
    };
    final isError = player.status == PlaybackStatus.error;
    final busy =
        player.status == PlaybackStatus.buffering ||
        player.status == PlaybackStatus.reconnecting;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        HangoutSpacing.sm,
        0,
        HangoutSpacing.sm,
        HangoutSpacing.xs,
      ),
      child: Semantics(
        container: true,
        label:
            '${station != null ? 'Radio' : 'Now playing'}: $title, $subtitle',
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
                        if (station != null)
                          StationArtwork(station: station, size: 44, radius: 10)
                        else
                          HangoutArtwork(
                            seed: track!.artworkSeed,
                            size: 44,
                            hasEmbeddedArt: track.hasEmbeddedArt,
                          ),
                        const SizedBox(width: HangoutSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  if (station != null &&
                                      player.status ==
                                          PlaybackStatus.playing) ...[
                                    const LiveBadge(compact: true),
                                    const SizedBox(width: 6),
                                  ],
                                  Expanded(
                                    child: Text(
                                      title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: t.titleMedium?.copyWith(
                                        fontSize: 14.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.bodyMedium?.copyWith(
                                  fontSize: 12.5,
                                  color: isError ? c.error : c.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 48,
                          height: 48,
                          child: busy
                              ? Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: c.accentPrimary,
                                  ),
                                )
                              : IconButton(
                                  onPressed: () => ref
                                      .read(playerProvider.notifier)
                                      .togglePlayPause(),
                                  tooltip: isError
                                      ? 'Retry'
                                      : (player.isPlaying ? 'Pause' : 'Play'),
                                  icon: Icon(
                                    isError
                                        ? Icons.refresh_rounded
                                        : (player.isPlaying
                                              ? Icons.pause_rounded
                                              : Icons.play_arrow_rounded),
                                    color: c.textPrimary,
                                  ),
                                ),
                        ),
                        if (station != null)
                          IconButton(
                            onPressed: () {
                              ref.read(playerProvider.notifier).stopRadio();
                              maybeShowBreakInterstitial(
                                context,
                                ref,
                                AdPlacements.radioStopInterstitial,
                              );
                            },
                            tooltip: 'Stop radio',
                            icon: Icon(
                              Icons.close_rounded,
                              color: c.textSecondary,
                            ),
                          )
                        else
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
                  if (station == null)
                    LinearProgressIndicator(
                      value: player.progress,
                      minHeight: 2.5,
                      backgroundColor: c.bgSurfaceHighlight,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        c.accentPrimary,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
