import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/context/listening_modes.dart';
import '../../core/library/recording_filter.dart';
import '../../core/location/location_context.dart';
import '../../core/models/music_models.dart';
import '../../core/notifications/notification_center.dart';
import '../../core/state/hangout_providers.dart';
import '../../core/state/radio_providers.dart';
import '../../design_system/components/hangout_artwork.dart';
import '../../design_system/tokens.dart';
import '../premium/ad_free_hour.dart';
import '../radio/location_sheet.dart';
import '../radio/station_widgets.dart';

/// Looping ambient motion on Home (equalizer bars). Off by default so widget
/// tests can settle; `main()` turns it on. Reduced motion always wins.
final homeAmbientMotionProvider = Provider<bool>((ref) => false);

/// Signature hue per listening mode; blended into the active palette so the
/// stage feels different at 7 am, at noon focus and on a night drive.
Color modeHue(ListeningMode mode) => switch (mode) {
  ListeningMode.morning => const Color(0xFFF59E0B),
  ListeningMode.focus => const Color(0xFF14B8A6),
  ListeningMode.workout => const Color(0xFFEF4444),
  ListeningMode.relax => const Color(0xFF10B981),
  ListeningMode.nightDrive => const Color(0xFF6366F1),
  ListeningMode.travel => const Color(0xFF0EA5E9),
  ListeningMode.sleep => const Color(0xFF3B4BA8),
  ListeningMode.localRadio => const Color(0xFF8B5CF6),
  ListeningMode.rainyDay => const Color(0xFF64748B),
  ListeningMode.party => const Color(0xFFEC4899),
};

Color _tone(Color c, double lightness, {double saturation = 0.7}) {
  final hsl = HSLColor.fromColor(c);
  return hsl
      .withLightness(lightness)
      .withSaturation(math.min(hsl.saturation, saturation))
      .toColor();
}

/// Top of Home: app bar, then a full-bleed "stage" card that is either the
/// suggested listening mode or what is playing right now.
class HomeStage extends ConsumerWidget {
  const HomeStage({
    super.key,
    required this.now,
    required this.mode,
    required this.suggestion,
  });

  final DateTime now;
  final ListeningMode mode;

  /// The time-based suggestion, or null when the user picked the mode.
  final ModeSuggestion? suggestion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(playerProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _TopBar(now: now),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            HangoutSpacing.md,
            HangoutSpacing.xs,
            HangoutSpacing.md,
            HangoutSpacing.xs,
          ),
          child: player.hasMedia
              ? _NowPlayingStage(player: player, mode: mode)
              : _SuggestionStage(mode: mode, suggestion: suggestion),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------

class _TopBar extends ConsumerWidget {
  const _TopBar({required this.now});
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final loc = ref.watch(locationProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        HangoutSpacing.md,
        HangoutSpacing.sm,
        HangoutSpacing.xs,
        HangoutSpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(greetingFor(now), style: t.headlineMedium),
                ),
                const SizedBox(height: 6),
                _LocationChip(loc: loc),
              ],
            ),
          ),
          const AdFreeHourPill(),
          const _BellButton(),
          IconButton(
            key: const Key('home_settings'),
            onPressed: () => context.push('/settings'),
            tooltip: 'Settings',
            icon: Icon(Icons.settings_outlined, color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _BellButton extends ConsumerWidget {
  const _BellButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final unread = ref.watch(unreadNotificationCountProvider);
    return IconButton(
      key: const Key('home_notifications'),
      onPressed: () => context.push('/notifications'),
      tooltip: unread == 0 ? 'Notifications' : 'Notifications, $unread unread',
      icon: Badge(
        isLabelVisible: unread > 0,
        backgroundColor: c.accentSecondary,
        textColor: c.onAccent,
        label: Text(unread > 9 ? '9+' : '$unread'),
        child: Icon(
          unread > 0
              ? Icons.notifications_rounded
              : Icons.notifications_none_rounded,
          color: c.textSecondary,
        ),
      ),
    );
  }
}

class _LocationChip extends StatelessWidget {
  const _LocationChip({required this.loc});
  final LocationContext loc;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final approx = loc.source == LocationSource.phoneRegion;
    return Semantics(
      button: true,
      label: 'Listening area: ${loc.shortLabel}, ${loc.source.label}. Change',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(HangoutRadii.pill),
        onTap: () => showLocationSheet(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 36),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: c.bgSurface,
              borderRadius: BorderRadius.circular(HangoutRadii.pill),
              border: Border.all(color: c.borderSubtle),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  loc.hasCountry
                      ? Icons.place_rounded
                      : Icons.add_location_alt_rounded,
                  size: 16,
                  color: c.accentPrimary,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    loc.hasCountry
                        ? loc.shortLabel
                        : 'Set your area for local radio',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodyMedium?.copyWith(
                      color: c.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (approx) ...[
                  const SizedBox(width: 6),
                  Text(
                    '· phone region',
                    style: t.bodySmall?.copyWith(color: c.textMuted),
                  ),
                ],
                const SizedBox(width: 4),
                Icon(Icons.expand_more_rounded, size: 18, color: c.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------

/// The stage surface: mode-tinted gradient, broadcast rings radiating from the
/// corner and a large watermark of the mode icon. Text on it is always light.
class _StageShell extends StatelessWidget {
  const _StageShell({
    required this.mode,
    required this.child,
    this.onTap,
    this.semanticsLabel,
  });

  final ListeningMode mode;
  final Widget child;
  final VoidCallback? onTap;
  final String? semanticsLabel;

  static const radius = 28.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hue = Color.lerp(c.accentPrimary, modeHue(mode), 0.65)!;
    final top = _tone(hue, 0.34);
    final bottom = _tone(Color.lerp(hue, c.bgBase, 0.35)!, 0.13);
    return Semantics(
      container: true,
      label: semanticsLabel,
      child: Material(
        color: bottom,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        elevation: 0,
        child: InkWell(
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [top, bottom],
              ),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _RingsPainter(color: _tone(hue, 0.78)),
                  ),
                ),
                Positioned(
                  right: -18,
                  bottom: -26,
                  child: ExcludeSemantics(
                    child: Icon(
                      mode.icon,
                      size: 150,
                      color: Colors.white.withValues(alpha: 0.07),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                  child: DefaultTextStyle.merge(
                    style: const TextStyle(color: Colors.white),
                    child: IconTheme.merge(
                      data: const IconThemeData(color: Colors.white),
                      child: child,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  _RingsPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width + 10, -20);
    for (var i = 1; i <= 6; i++) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = color.withValues(alpha: 0.16 - i * 0.02);
      canvas.drawCircle(center, 46.0 * i, paint);
    }
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [color.withValues(alpha: 0.22), color.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: center, radius: 160));
    canvas.drawCircle(center, 160, glow);
  }

  @override
  bool shouldRepaint(_RingsPainter old) => old.color != color;
}

/// Your own songs for a listening mode, in a stable order for today: the song
/// the stage shows as "up first" is the one Play starts. Keyword matches
/// first, then favourites, then the whole library. Clips under a minute,
/// voice notes and recordings (WhatsApp, call and voice recorders) never
/// join a mix.
List<Track> modeMix(
  LibraryState library,
  ListeningMode mode,
  DateTime now, {
  int shuffle = 0,
}) {
  bool longEnough(Track t) =>
      t.duration >= const Duration(seconds: 60) && !isPersonalRecording(t);
  bool visible(Track t) => !library.excludedFolders.contains(t.folder);
  var pool = library
      .matching(mode.libraryKeywords)
      .where((t) => visible(t) && longEnough(t))
      .toList();
  if (pool.isEmpty) {
    pool = library.tracks
        .where(
          (t) =>
              library.favoriteIds.contains(t.id) && visible(t) && longEnough(t),
        )
        .toList();
  }
  if (pool.isEmpty) {
    // Songs with real tags before files with no artist (app caches, clips).
    final all = library.tracks.where((t) => visible(t) && longEnough(t));
    pool = all.where(hasArtist).toList();
    if (pool.isEmpty) pool = all.toList();
  }
  final seed =
      now.year * 10000 +
      now.month * 100 +
      now.day +
      mode.index * 7919 +
      shuffle;
  return pool..shuffle(math.Random(seed));
}

/// True when the file is tagged with an artist (not "Unknown Artist").
bool hasArtist(Track t) {
  final a = t.artist.trim().toLowerCase();
  return a.isNotEmpty &&
      a != 'unknown artist' &&
      a != '<unknown>' &&
      a != 'unknown';
}

/// Option D: a record with the song that plays first, and player-style
/// controls. Your music leads; radio is the small button on the right.
class _SuggestionStage extends ConsumerStatefulWidget {
  const _SuggestionStage({required this.mode, required this.suggestion});
  final ListeningMode mode;
  final ModeSuggestion? suggestion;

  @override
  ConsumerState<_SuggestionStage> createState() => _SuggestionStageState();
}

class _SuggestionStageState extends ConsumerState<_SuggestionStage> {
  int _shuffle = 0;
  int _skip = 0;

  @override
  void didUpdateWidget(_SuggestionStage old) {
    super.didUpdateWidget(old);
    if (old.mode != widget.mode) {
      _shuffle = 0;
      _skip = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final mode = widget.mode;
    final t = Theme.of(context).textTheme;
    final muted = Colors.white.withValues(alpha: 0.78);
    final library = ref.watch(libraryProvider);
    final now = DateTime.now();
    final mix = modeMix(library, mode, now, shuffle: _shuffle);
    final hasMix = mix.isNotEmpty;
    final queue = hasMix
        ? [...mix.skip(_skip % mix.length), ...mix.take(_skip % mix.length)]
        : const <Track>[];
    final first = queue.firstOrNull;
    final stations = ref.watch(modeStationsProvider(mode));
    final top = stations.asData?.value.stations.firstOrNull?.station;
    final minutes = mode.suggestedSleepMinutes;

    void playMix() {
      if (!hasMix) return;
      ref.read(playerProvider.notifier).playTrack(queue.first, newQueue: queue);
      if (minutes != null) {
        ref.read(playerProvider.notifier).setSleepTimer(minutes);
      }
    }

    void playRadio() {
      if (top != null) {
        playStationWithNotice(context, ref, top);
      } else {
        context.go('/radio');
      }
    }

    return _StageShell(
      mode: mode,
      semanticsLabel: hasMix
          ? '${mode.label} mode. Up first: ${first!.title}'
          : '${mode.label} mode',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Vinyl(
                size: 84,
                spinning: false,
                accent: _tone(modeHue(mode), 0.62),
                label: first != null
                    ? HangoutArtwork(
                        seed: first.artworkSeed,
                        size: 30,
                        radius: 15,
                        hasEmbeddedArt: first.hasEmbeddedArt,
                      )
                    : Icon(mode.icon, size: 16, color: Colors.white),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ModeChip(icon: mode.icon, text: '${mode.label} mode'),
                    const SizedBox(height: 8),
                    Text(
                      first?.title ?? mode.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hasMix
                          ? 'Up first in your ${mode.label.toLowerCase()} mix'
                          : (widget.suggestion?.reason ?? mode.blurb),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodyMedium?.copyWith(color: muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _StageMeta(
                    icon: minutes != null
                        ? Icons.bedtime_outlined
                        : Icons.library_music_outlined,
                    text: minutes != null
                        ? '$minutes min'
                        : (hasMix ? '${mix.length} songs' : 'No songs'),
                  ),
                ),
              ),
              if (hasMix)
                _RoundIcon(
                  icon: Icons.shuffle_rounded,
                  tooltip: 'Shuffle the mix',
                  onPressed: () => setState(() {
                    _shuffle++;
                    _skip = 0;
                  }),
                ),
              const SizedBox(width: 10),
              _PlayDisc(
                buttonKey: const Key('home_stage_play'),
                icon: Icons.play_arrow_rounded,
                tooltip: hasMix
                    ? 'Play your ${mode.label.toLowerCase()} mix'
                    : 'Play ${mode.label} radio',
                onPressed: hasMix ? playMix : (top == null ? null : playRadio),
              ),
              const SizedBox(width: 10),
              if (hasMix)
                _RoundIcon(
                  icon: Icons.skip_next_rounded,
                  tooltip: 'Next song',
                  onPressed: () => setState(() => _skip++),
                ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _StageMeta(
                    key: const Key('home_stage_radio'),
                    icon: Icons.radio_rounded,
                    text: 'Radio',
                    onTap: playRadio,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NowPlayingStage extends ConsumerWidget {
  const _NowPlayingStage({required this.player, required this.mode});
  final PlayerState player;
  final ListeningMode mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final station = player.station;
    final track = player.currentTrack;
    final title = station?.name ?? track?.title ?? '';
    final subtitle = station != null
        ? (player.liveTitle ?? station.placeLabel)
        : track?.artist ?? '';
    final status = switch (player.status) {
      PlaybackStatus.buffering => 'Connecting…',
      PlaybackStatus.reconnecting => 'Reconnecting…',
      PlaybackStatus.error => player.errorMessage ?? 'Playback problem',
      PlaybackStatus.paused => 'Paused',
      _ => station != null ? 'On air now' : 'Now playing',
    };
    final playing = player.status == PlaybackStatus.playing;
    final notifier = ref.read(playerProvider.notifier);
    final minutes = player.sleepTimerMinutes;

    return _StageShell(
      mode: mode,
      onTap: () => context.push('/now-playing'),
      semanticsLabel: '$status: $title',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Vinyl(
                size: 84,
                spinning: playing,
                accent: _tone(modeHue(mode), 0.62),
                label: station != null
                    ? StationArtwork(station: station, size: 30, radius: 15)
                    : track != null
                    ? HangoutArtwork(
                        seed: track.artworkSeed,
                        size: 30,
                        radius: 15,
                        hasEmbeddedArt: track.hasEmbeddedArt,
                      )
                    : const SizedBox(width: 30, height: 30),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ModeChip(
                      leading: _EqualizerBars(active: playing),
                      text: status,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.78),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: station != null
                      ? const _LivePill()
                      : (minutes != null
                            ? _StageMeta(
                                icon: Icons.bedtime_outlined,
                                text: '$minutes min',
                              )
                            : const SizedBox.shrink()),
                ),
              ),
              if (station == null)
                _RoundIcon(
                  icon: Icons.skip_previous_rounded,
                  tooltip: 'Previous',
                  onPressed: notifier.skipPrevious,
                ),
              const SizedBox(width: 10),
              _PlayDisc(
                icon: player.status == PlaybackStatus.error
                    ? Icons.refresh_rounded
                    : (player.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded),
                tooltip: player.status == PlaybackStatus.error
                    ? 'Retry'
                    : (player.isPlaying ? 'Pause' : 'Play'),
                onPressed: notifier.togglePlayPause,
              ),
              const SizedBox(width: 10),
              if (station == null)
                _RoundIcon(
                  icon: Icons.skip_next_rounded,
                  tooltip: 'Next',
                  onPressed: notifier.skipNext,
                ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _StageMeta(
                    icon: Icons.open_in_full_rounded,
                    text: 'Open',
                    onTap: () => context.push('/now-playing'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Black record with grooves and a round label; turns slowly while music
/// plays (never under reduced motion or with ambient motion off).
class _Vinyl extends ConsumerStatefulWidget {
  const _Vinyl({
    required this.size,
    required this.spinning,
    required this.accent,
    required this.label,
  });
  final double size;
  final bool spinning;
  final Color accent;
  final Widget label;

  @override
  ConsumerState<_Vinyl> createState() => _VinylState();
}

class _VinylState extends ConsumerState<_Vinyl>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_Vinyl old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final animate =
        widget.spinning &&
        ref.read(homeAmbientMotionProvider) &&
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (animate && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!animate && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: RotationTransition(
          turns: _ctrl,
          child: SizedBox(
            width: s,
            height: s,
            child: CustomPaint(
              painter: _VinylPainter(accent: widget.accent),
              child: Center(
                child: ClipOval(
                  child: SizedBox(
                    width: s * 0.36,
                    height: s * 0.36,
                    child: FittedBox(fit: BoxFit.cover, child: widget.label),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VinylPainter extends CustomPainter {
  _VinylPainter({required this.accent});
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFF0E1018));
    canvas.drawCircle(
      c,
      r - 1.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = accent.withValues(alpha: 0.85),
    );
    final groove = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = Colors.white.withValues(alpha: 0.07);
    for (var g = r * 0.28; g < r - 5; g += 3.2) {
      canvas.drawCircle(c, g, groove);
    }
    // A soft sheen so the turn is visible.
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * 0.72),
      -2.4,
      0.9,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.3
        ..color = Colors.white.withValues(alpha: 0.06),
    );
    canvas.drawCircle(c, r * 0.2, Paint()..color = accent);
  }

  @override
  bool shouldRepaint(_VinylPainter old) => old.accent != accent;
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({required this.text, this.icon, this.leading});
  final String text;
  final IconData? icon;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(HangoutRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null)
            leading!
          else if (icon != null)
            Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small icon + text at the ends of the control row (timer, song count,
/// Radio, Open). Tappable when [onTap] is set; 48dp tall for touch.
class _StageMeta extends StatelessWidget {
  const _StageMeta({
    super.key,
    required this.icon,
    required this.text,
    this.onTap,
  });
  final IconData icon;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final body = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: Colors.white.withValues(alpha: 0.85)),
            const SizedBox(width: 4),
            // Shrinks a little on narrow phones or large text instead of
            // cutting "12 songs" to "12 so…".
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  text,
                  maxLines: 1,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (onTap == null) return body;
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(HangoutRadii.pill),
        onTap: onTap,
        child: body,
      ),
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      iconSize: 24,
      color: Colors.white,
      style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
      icon: Icon(icon),
    );
  }
}

class _PlayDisc extends StatelessWidget {
  const _PlayDisc({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.buttonKey,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) {
    return IconButton.filled(
      key: buttonKey,
      tooltip: tooltip,
      onPressed: onPressed,
      iconSize: 30,
      style: IconButton.styleFrom(
        minimumSize: const Size(56, 56),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF14121D),
        disabledBackgroundColor: Colors.white.withValues(alpha: 0.35),
      ),
      icon: Icon(icon),
    );
  }
}

class _LivePill extends StatelessWidget {
  const _LivePill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(HangoutRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: context.colors.live,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
          const Text(
            'LIVE',
            style: TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

/// Four bars that dance while audio plays; still when paused, under reduced
/// motion, or when ambient motion is off.
class _EqualizerBars extends ConsumerStatefulWidget {
  const _EqualizerBars({required this.active});
  final bool active;

  @override
  ConsumerState<_EqualizerBars> createState() => _EqualizerBarsState();
}

class _EqualizerBarsState extends ConsumerState<_EqualizerBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_EqualizerBars old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final animate =
        widget.active &&
        ref.read(homeAmbientMotionProvider) &&
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (animate && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!animate && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: 18,
        height: 14,
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, _) => CustomPaint(
            painter: _BarsPainter(phase: _ctrl.value, active: widget.active),
          ),
        ),
      ),
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter({required this.phase, required this.active});
  final double phase;
  final bool active;

  static const _offsets = [0.0, 0.35, 0.7, 0.15];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white;
    const bars = 4;
    final w = size.width / (bars * 2 - 1);
    for (var i = 0; i < bars; i++) {
      final v = active
          ? 0.35 +
                0.65 *
                    (0.5 + 0.5 * math.sin((phase + _offsets[i]) * 2 * math.pi))
          : 0.35;
      final h = size.height * v;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(i * w * 2, size.height - h, w, h),
          Radius.circular(w / 2),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.phase != phase || old.active != active;
}
