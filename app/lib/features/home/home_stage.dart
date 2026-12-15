import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/context/listening_modes.dart';
import '../../core/location/location_context.dart';
import '../../core/models/music_models.dart';
import '../../core/notifications/notification_center.dart';
import '../../core/state/hangout_providers.dart';
import '../../core/state/radio_providers.dart';
import '../../design_system/components/hangout_artwork.dart';
import '../../design_system/tokens.dart';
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
                Text(greetingFor(now), style: t.headlineMedium),
                const SizedBox(height: 6),
                _LocationChip(loc: loc),
              ],
            ),
          ),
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

/// Small uppercase line above the stage title.
class _Eyebrow extends StatelessWidget {
  const _Eyebrow({required this.text, this.leading});
  final String text;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ?leading,
        if (leading != null) const SizedBox(width: 8),
        Flexible(
          child: Text(
            text.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.78),
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

class _StageButton extends StatelessWidget {
  const _StageButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.primary = false,
    this.buttonKey,
  });

  final String label;
  final Widget icon;
  final VoidCallback? onPressed;
  final bool primary;
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) {
    final fg = primary ? const Color(0xFF14121D) : Colors.white;
    final style = FilledButton.styleFrom(
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      backgroundColor: primary
          ? Colors.white
          : Colors.white.withValues(alpha: 0.14),
      foregroundColor: fg,
      disabledBackgroundColor: Colors.white.withValues(alpha: 0.10),
      disabledForegroundColor: Colors.white.withValues(alpha: 0.75),
      shape: const StadiumBorder(),
      side: primary
          ? null
          : BorderSide(color: Colors.white.withValues(alpha: 0.22)),
      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
    );
    return FilledButton.icon(
      key: buttonKey,
      style: style,
      onPressed: onPressed,
      icon: icon,
      label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}

class _SuggestionStage extends ConsumerWidget {
  const _SuggestionStage({required this.mode, required this.suggestion});
  final ListeningMode mode;
  final ModeSuggestion? suggestion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final stations = ref.watch(modeStationsProvider(mode));
    final library = ref.watch(libraryProvider);
    final localMatches = library.matching(mode.libraryKeywords);
    final top = stations.asData?.value.stations.firstOrNull?.station;
    final muted = Colors.white.withValues(alpha: 0.78);

    return _StageShell(
      mode: mode,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Eyebrow(
            text: suggestion != null ? 'Suggested for now' : 'Your mode',
            leading: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(mode.icon, size: 18),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            mode.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.displaySmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              height: 1.05,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            suggestion?.reason ?? 'Your chosen mode · ${mode.blurb}',
            style: t.bodyMedium?.copyWith(color: muted),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: HangoutSpacing.xs,
            runSpacing: HangoutSpacing.xs,
            children: [
              _StageButton(
                primary: true,
                buttonKey: const Key('home_stage_play'),
                onPressed: top == null
                    ? null
                    : () => playStationWithNotice(context, ref, top),
                icon: stations.isLoading
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      )
                    : const Icon(Icons.play_arrow_rounded),
                label: top == null
                    ? (stations.hasError
                          ? 'Radio offline'
                          : 'Finding stations…')
                    : 'Play ${mode.label} radio',
              ),
              if (localMatches.isNotEmpty)
                _StageButton(
                  onPressed: () {
                    final shuffled = List<Track>.from(localMatches)..shuffle();
                    ref
                        .read(playerProvider.notifier)
                        .playTrack(shuffled.first, newQueue: shuffled);
                    if (mode.suggestedSleepMinutes != null) {
                      ref
                          .read(playerProvider.notifier)
                          .setSleepTimer(mode.suggestedSleepMinutes);
                    }
                  },
                  icon: const Icon(Icons.shuffle_rounded),
                  label: '${localMatches.length} of your songs',
                ),
            ],
          ),
          if (top != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  StationArtwork(station: top, size: 40, radius: 10),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Top pick',
                          style: TextStyle(
                            color: muted,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          top.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const _LivePill(),
                ],
              ),
            ),
          ],
          if (mode.suggestedSleepMinutes != null) ...[
            const SizedBox(height: 10),
            Text(
              'Starts a ${mode.suggestedSleepMinutes}-minute sleep timer with your songs.',
              style: t.bodySmall?.copyWith(color: muted),
            ),
          ],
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
        : '${track?.artist ?? ''} · ${track?.album ?? ''}';
    final status = switch (player.status) {
      PlaybackStatus.buffering => 'Connecting…',
      PlaybackStatus.reconnecting => 'Reconnecting…',
      PlaybackStatus.error => player.errorMessage ?? 'Playback problem',
      PlaybackStatus.paused => 'Paused',
      _ => station != null ? 'On air now' : 'Now playing',
    };
    final playing = player.status == PlaybackStatus.playing;

    return _StageShell(
      mode: mode,
      onTap: () => context.push('/now-playing'),
      semanticsLabel: '$status: $title',
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: station != null
                ? StationArtwork(station: station, size: 88, radius: 18)
                : track != null
                ? HangoutArtwork(
                    seed: track.artworkSeed,
                    size: 88,
                    radius: 18,
                    hasEmbeddedArt: track.hasEmbeddedArt,
                  )
                : const SizedBox(width: 88, height: 88),
          ),
          const SizedBox(width: HangoutSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Eyebrow(
                  text: status,
                  leading: _EqualizerBars(active: playing),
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
          const SizedBox(width: 8),
          IconButton.filled(
            iconSize: 32,
            style: IconButton.styleFrom(
              minimumSize: const Size(60, 60),
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF14121D),
            ),
            tooltip: player.status == PlaybackStatus.error
                ? 'Retry'
                : (player.isPlaying ? 'Pause' : 'Play'),
            onPressed: () =>
                ref.read(playerProvider.notifier).togglePlayPause(),
            icon: Icon(
              player.status == PlaybackStatus.error
                  ? Icons.refresh_rounded
                  : (player.isPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded),
            ),
          ),
        ],
      ),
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
