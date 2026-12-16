import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/ads/ads_service.dart';
import '../../core/models/music_models.dart';
import '../../core/models/player_style.dart';
import '../../core/state/hangout_providers.dart';
import '../../design_system/components/hangout_artwork.dart';
import '../../design_system/components/hangout_widgets.dart';
import '../../design_system/tokens.dart';
import '../premium/unlock_sheet.dart';
import 'player_skins.dart';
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
    final style = ref.watch(
      appSettingsProvider.select((s) => s.effectivePlayerStyle),
    );
    final remaining = track.duration - player.position;

    return PlayerExitAdScope(
      child: Scaffold(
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
                      onPressed: () => PlayerExitAdScope.leave(context),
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
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          key: const Key('player_style_button'),
                          onPressed: () => showPlayerStyleSheet(context),
                          tooltip: 'Player style',
                          icon: const Icon(Icons.style_outlined),
                        ),
                        IconButton(
                          onPressed: () => _showSleepTimerSheet(context, ref),
                          tooltip: 'Sleep timer',
                          icon: Icon(
                            player.hasSleepTimer
                                ? Icons.bedtime_rounded
                                : Icons.bedtime_outlined,
                            color: player.hasSleepTimer
                                ? c.accentSecondary
                                : c.textPrimary,
                          ),
                        ),
                      ],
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
                        if (style != PlayerStyle.classic) {
                          final w = constraints.maxWidth.clamp(0.0, 420.0);
                          final skinW =
                              (constraints.maxHeight * PlayerSkin.aspect).clamp(
                                0.0,
                                w,
                              );
                          return SizedBox(
                            width: skinW,
                            child: PlayerSkin(
                              style: style,
                              title: track.title,
                              subtitle: track.artist,
                              playing: player.isPlaying,
                              progress: player.progress,
                              elapsed: player.position,
                              label: HangoutArtwork(
                                seed: track.artworkSeed,
                                size: 120,
                                radius: 0,
                                hasEmbeddedArt: track.hasEmbeddedArt,
                              ),
                            ),
                          );
                        }
                        return Hero(
                          tag: 'now_playing_art',
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                HangoutRadii.lg,
                              ),
                              border: Border.all(
                                color: c.borderSubtle,
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: c.accentPrimary.withValues(
                                    alpha: 0.22,
                                  ),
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
                      if (player.hasSleepTimer)
                        Text(
                          player.sleepAfterTrack
                              ? 'Sleep: end of song'
                              : 'Sleep: ${player.sleepTimerMinutes}m',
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
                        color: player.shuffle
                            ? c.accentPrimary
                            : c.textSecondary,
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
      ),
    );
  }

  void _showSleepTimerSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (_) => const SleepTimerSheet(),
    );
  }
}

/// Choose the Now Playing look. Classic and CD are free; the four drawn players
/// are Premium (a lock opens the Premium page).
void showPlayerStyleSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (_) => const PlayerStyleSheet(),
  );
}

class PlayerStyleSheet extends ConsumerWidget {
  const PlayerStyleSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final settings = ref.watch(appSettingsProvider);
    final selected = settings.effectivePlayerStyle;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(HangoutSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Player style', style: t.titleLarge),
            const SizedBox(height: HangoutSpacing.sm),
            LayoutBuilder(
              builder: (context, box) {
                final w = (box.maxWidth - HangoutSpacing.sm) / 2;
                return Wrap(
                  spacing: HangoutSpacing.sm,
                  runSpacing: HangoutSpacing.sm,
                  children: [
                    for (final s in PlayerStyle.values)
                      Semantics(
                        button: true,
                        selected: s == selected,
                        label:
                            '${s.label} player, ${s.description}'
                            '${settings.canUsePlayer(s) ? '' : ', Premium'}',
                        excludeSemantics: true,
                        child: InkWell(
                          key: Key('player_style_${s.name}'),
                          borderRadius: BorderRadius.circular(HangoutRadii.md),
                          onTap: () {
                            final ok = ref
                                .read(appSettingsProvider.notifier)
                                .setPlayerStyle(s);
                            final root = Navigator.of(
                              context,
                              rootNavigator: true,
                            ).context;
                            Navigator.pop(context);
                            if (!ok) {
                              showUnlockSheet(root, UnlockOffer.player(s));
                            }
                          },
                          child: Container(
                            width: w,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: c.bgElevated,
                              borderRadius: BorderRadius.circular(
                                HangoutRadii.md,
                              ),
                              border: Border.all(
                                color: s == selected
                                    ? c.accentPrimary
                                    : c.borderSubtle,
                                width: s == selected ? 2 : 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: s == PlayerStyle.classic
                                      ? AspectRatio(
                                          aspectRatio: PlayerSkin.aspect,
                                          child: ColoredBox(
                                            color: c.bgSurface,
                                            child: Center(
                                              child: Icon(
                                                Icons.album_rounded,
                                                size: 40,
                                                color: c.accentPrimary,
                                              ),
                                            ),
                                          ),
                                        )
                                      : PlayerSkin(
                                          style: s,
                                          title: 'City Lights',
                                          subtitle: '',
                                          playing: true,
                                          progress: 0.4,
                                          elapsed: const Duration(
                                            minutes: 1,
                                            seconds: 42,
                                          ),
                                          animate: false,
                                        ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        s.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: t.titleSmall?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    if (s == selected)
                                      Icon(
                                        Icons.check_circle_rounded,
                                        size: 18,
                                        color: c.accentPrimary,
                                      )
                                    else if (!settings.canUsePlayer(s))
                                      Icon(
                                        Icons.lock_rounded,
                                        size: 16,
                                        color: c.accentPrimary,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Sleep timer choices. Free: off, 15, 30, 45, 60 minutes. Premium adds a
/// custom length, "end of this song" and a soft fade-out at the end.
class SleepTimerSheet extends ConsumerStatefulWidget {
  const SleepTimerSheet({super.key});

  @override
  ConsumerState<SleepTimerSheet> createState() => _SleepTimerSheetState();
}

class _SleepTimerSheetState extends ConsumerState<SleepTimerSheet> {
  bool _fade = true;

  void _set(int? minutes) {
    final premium = ref.read(appSettingsProvider).sleepExtras;
    ref
        .read(playerProvider.notifier)
        .setSleepTimer(minutes, fadeOut: premium && _fade);
    Navigator.pop(context);
  }

  void _toPremium() {
    final root = Navigator.of(context, rootNavigator: true).context;
    Navigator.pop(context);
    showUnlockSheet(root, UnlockOffer.sleep);
  }

  Future<void> _custom() async {
    var minutes = 90.0;
    final picked = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Custom sleep timer'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${minutes.round()} minutes',
                style: Theme.of(ctx).textTheme.headlineSmall,
              ),
              Slider(
                key: const Key('sleep_custom_slider'),
                min: 5,
                max: 180,
                divisions: 35,
                value: minutes,
                label: '${minutes.round()} min',
                onChanged: (v) => setD(() => minutes = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, minutes.round()),
              child: const Text('Start'),
            ),
          ],
        ),
      ),
    );
    if (picked != null && mounted) _set(picked);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final premium = ref.watch(appSettingsProvider.select((s) => s.sleepExtras));
    final player = ref.watch(playerProvider);
    final active = player.hasSleepTimer;
    Widget lock() => Icon(Icons.lock_rounded, size: 18, color: c.accentPrimary);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(HangoutSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Sleep timer', style: t.titleLarge),
            const SizedBox(height: HangoutSpacing.sm),
            Wrap(
              spacing: HangoutSpacing.xs,
              runSpacing: HangoutSpacing.xs,
              children: [
                for (final m in const [15, 30, 45, 60])
                  ChoiceChip(
                    label: Text('$m min'),
                    selected: player.sleepTimerMinutes == m,
                    onSelected: (_) => _set(m),
                  ),
              ],
            ),
            if (active)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.timer_off_outlined),
                title: const Text('Turn off timer'),
                onTap: () => _set(null),
              ),
            const Divider(height: HangoutSpacing.lg),
            Row(
              children: [
                Icon(
                  Icons.workspace_premium_rounded,
                  size: 18,
                  color: c.accentPrimary,
                ),
                const SizedBox(width: 6),
                Text(
                  'Premium',
                  style: t.labelLarge?.copyWith(color: c.accentPrimary),
                ),
              ],
            ),
            ListTile(
              key: const Key('sleep_custom'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.tune_rounded),
              title: const Text('Custom time'),
              subtitle: const Text('Any length from 5 minutes to 3 hours'),
              trailing: premium ? null : lock(),
              onTap: premium ? _custom : _toPremium,
            ),
            if (!player.isRadio)
              ListTile(
                key: const Key('sleep_end_of_track'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.music_off_outlined),
                title: const Text('End of this song'),
                subtitle: const Text('Stops when the current song finishes'),
                trailing: premium
                    ? (player.sleepAfterTrack
                          ? Icon(Icons.check_rounded, color: c.accentPrimary)
                          : null)
                    : lock(),
                onTap: premium
                    ? () {
                        ref
                            .read(playerProvider.notifier)
                            .setSleepAfterCurrentTrack();
                        Navigator.pop(context);
                      }
                    : _toPremium,
              ),
            SwitchListTile(
              key: const Key('sleep_fade'),
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.trending_down_rounded),
              title: const Text('Fade out at the end'),
              subtitle: const Text(
                'Lowers the volume over the last 30 seconds',
              ),
              value: premium && _fade,
              onChanged: premium
                  ? (v) => setState(() => _fade = v)
                  : (_) => _toPremium(),
            ),
          ],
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

/// Wraps the song player: leaving it after [minListen] on the screen, with
/// nothing playing, is a natural break for one paced interstitial (see
/// `maybeShowBreakInterstitial` for every other rule). Back gesture and the
/// close button both go through [leave].
class PlayerExitAdScope extends ConsumerStatefulWidget {
  const PlayerExitAdScope({super.key, required this.child});
  final Widget child;

  static const minListen = Duration(minutes: 10);

  /// Close the player, showing the break ad first when it applies.
  static void leave(BuildContext context) {
    final state = context.findAncestorStateOfType<_PlayerExitAdScopeState>();
    if (state == null) {
      Navigator.of(context).maybePop();
    } else {
      state._leave();
    }
  }

  @override
  ConsumerState<PlayerExitAdScope> createState() => _PlayerExitAdScopeState();
}

class _PlayerExitAdScopeState extends ConsumerState<PlayerExitAdScope> {
  final DateTime _opened = DateTime.now();
  bool _leaving = false;

  bool get _wantsAd =>
      !_leaving &&
      DateTime.now().difference(_opened) >= PlayerExitAdScope.minListen &&
      !ref.read(playerProvider).isPlaying &&
      ref.read(adsAllowedProvider);

  Future<void> _leave() async {
    if (_wantsAd) {
      _leaving = true;
      await maybeShowBreakInterstitial(
        context,
        ref,
        AdPlacements.playerExitInterstitial,
      );
    }
    _leaving = true;
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _leaving || !_wantsAd,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: widget.child,
    );
  }
}
