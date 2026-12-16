import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/ads/ads_service.dart';
import '../../core/models/player_style.dart';
import '../../core/state/hangout_providers.dart';
import '../../core/state/radio_providers.dart';
import '../../design_system/tokens.dart';
import '../radio/station_widgets.dart';
import 'now_playing_screen.dart' show showPlayerStyleSheet;
import 'player_skins.dart';

/// Full-screen player for a live internet-radio station.
/// No seek bar: live streams have no timeline, and pretending otherwise misleads.
class RadioNowPlaying extends ConsumerWidget {
  const RadioNowPlaying({super.key, required this.onSleepTimer});
  final VoidCallback onSleepTimer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final player = ref.watch(playerProvider);
    final station = player.station!;
    final fav = ref.watch(
      radioUserProvider.select((u) => u.isFavorite(station.uuid)),
    );
    final size = MediaQuery.sizeOf(context);
    final art = (size.width - HangoutSpacing.lg * 2).clamp(
      160.0,
      size.height * 0.38,
    );
    final busy =
        player.status == PlaybackStatus.buffering ||
        player.status == PlaybackStatus.reconnecting;
    final isError = player.status == PlaybackStatus.error;
    final statusText = switch (player.status) {
      PlaybackStatus.buffering => 'Connecting to ${station.name}…',
      PlaybackStatus.reconnecting => player.errorMessage ?? 'Reconnecting…',
      PlaybackStatus.error =>
        player.errorMessage ?? 'This station isn\'t responding',
      PlaybackStatus.paused => 'Paused',
      _ => null,
    };
    final mbh = station.megabytesPerHour;
    final style = ref.watch(
      appSettingsProvider.select((s) => s.effectivePlayerStyle),
    );

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: HangoutSpacing.lg,
            vertical: HangoutSpacing.sm,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    tooltip: 'Close player',
                    icon: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 30,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          'INTERNET RADIO',
                          style: t.labelSmall?.copyWith(
                            letterSpacing: 1.4,
                            color: c.textMuted,
                          ),
                        ),
                        Text(
                          station.placeLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => showPlayerStyleSheet(context),
                    tooltip: 'Player style',
                    icon: const Icon(Icons.style_outlined),
                  ),
                  IconButton(
                    onPressed: () => showStationActions(context, ref, station),
                    tooltip: 'Station options',
                    icon: const Icon(Icons.more_vert_rounded),
                  ),
                ],
              ),
              const SizedBox(height: HangoutSpacing.lg),
              if (style != PlayerStyle.classic)
                SizedBox(
                  width: art * PlayerSkin.aspect > size.width
                      ? size.width - HangoutSpacing.lg * 2
                      : art * PlayerSkin.aspect,
                  child: PlayerSkin(
                    style: style,
                    title: station.name,
                    subtitle: station.placeLabel,
                    playing: player.status == PlaybackStatus.playing,
                    progress: null,
                    label: StationArtwork(
                      station: station,
                      size: 120,
                      radius: 0,
                    ),
                  ),
                )
              else
                Semantics(
                  image: true,
                  label: '${station.name} logo',
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: c.accentPrimary.withValues(alpha: 0.25),
                          blurRadius: 40,
                          offset: const Offset(0, 18),
                        ),
                      ],
                    ),
                    child: StationArtwork(
                      station: station,
                      size: art,
                      radius: 28,
                    ),
                  ),
                ),
              const SizedBox(height: HangoutSpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (player.status == PlaybackStatus.playing) ...[
                              const LiveBadge(),
                              const SizedBox(width: 8),
                            ],
                            if (station.codec.isNotEmpty)
                              Text(
                                station.bitrateKbps > 0
                                    ? '${station.codec} · ${station.bitrateKbps} kbps'
                                    : station.codec,
                                style: t.bodySmall?.copyWith(
                                  color: c.textMuted,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          station.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: t.headlineMedium,
                        ),
                        const SizedBox(height: 4),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            statusText ??
                                player.liveTitle ??
                                (station.descriptor.isEmpty
                                    ? 'On air'
                                    : station.descriptor),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: t.bodyLarge?.copyWith(
                              color: isError ? c.error : c.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    iconSize: 28,
                    tooltip: fav
                        ? 'Remove from favourites'
                        : 'Add to favourites',
                    onPressed: () => ref
                        .read(radioUserProvider.notifier)
                        .toggleFavorite(station),
                    icon: Icon(
                      fav
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: fav ? c.accentPrimary : c.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: HangoutSpacing.xl),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    iconSize: 28,
                    tooltip: player.sleepTimerMinutes == null
                        ? 'Sleep timer'
                        : 'Sleep timer: ${player.sleepTimerMinutes} minutes',
                    onPressed: onSleepTimer,
                    icon: Icon(
                      player.sleepTimerMinutes == null
                          ? Icons.bedtime_outlined
                          : Icons.bedtime_rounded,
                      color: player.sleepTimerMinutes == null
                          ? c.textSecondary
                          : c.accentPrimary,
                    ),
                  ),
                  SizedBox(
                    width: 84,
                    height: 84,
                    child: busy
                        ? Center(
                            child: SizedBox(
                              width: 44,
                              height: 44,
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                color: c.accentPrimary,
                              ),
                            ),
                          )
                        : IconButton.filled(
                            iconSize: 42,
                            tooltip: isError
                                ? 'Retry'
                                : (player.isPlaying ? 'Pause' : 'Play'),
                            onPressed: () => ref
                                .read(playerProvider.notifier)
                                .togglePlayPause(),
                            icon: Icon(
                              isError
                                  ? Icons.refresh_rounded
                                  : (player.isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded),
                            ),
                          ),
                  ),
                  IconButton(
                    iconSize: 28,
                    tooltip: 'Stop radio',
                    onPressed: () async {
                      ref.read(playerProvider.notifier).stopRadio();
                      // Listening is over: a natural break for an ad.
                      await maybeShowBreakInterstitial(
                        context,
                        ref,
                        AdPlacements.radioStopInterstitial,
                      );
                      if (context.mounted) context.pop();
                    },
                    icon: Icon(Icons.stop_rounded, color: c.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: HangoutSpacing.lg),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: HangoutSpacing.xs,
                runSpacing: HangoutSpacing.xs,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.tune_rounded, size: 18),
                    label: const Text('Audio Studio'),
                    onPressed: () => context.push('/audio-studio'),
                  ),
                  if (mbh != null)
                    Chip(
                      avatar: const Icon(Icons.data_usage_rounded, size: 18),
                      label: Text('≈ ${mbh.round()} MB/hour'),
                    ),
                  if (player.sleepTimerEndsAt != null)
                    Chip(
                      avatar: const Icon(Icons.bedtime_rounded, size: 18),
                      label: Text(
                        'Stops at ${TimeOfDay.fromDateTime(player.sleepTimerEndsAt!).format(context)}',
                      ),
                    ),
                ],
              ),
              const SizedBox(height: HangoutSpacing.lg),
              Text(
                'Live stream from the station. Hangout doesn\'t record or store broadcasts.',
                textAlign: TextAlign.center,
                style: t.bodySmall?.copyWith(color: c.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
