import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/radio/radio_models.dart';
import '../../core/radio/station_ranking.dart';
import '../../core/state/hangout_providers.dart';
import '../../core/state/radio_providers.dart';
import '../../design_system/tokens.dart';

/// Station logo from the directory (https only), with an original monogram
/// fallback. Logos are the station's own branding, shown as a directory would.
class StationArtwork extends StatelessWidget {
  const StationArtwork({
    super.key,
    required this.station,
    this.size = 56,
    this.radius = 14,
  });

  final RadioStation station;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final fallback = _Monogram(station: station, size: size, radius: radius);
    if (station.faviconUrl.isEmpty) return fallback;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        width: size,
        height: size,
        color: Colors.white,
        child: Image.network(
          station.faviconUrl,
          width: size,
          height: size,
          fit: BoxFit.contain,
          cacheWidth: (size * dpr).round(),
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, _, _) => fallback,
          frameBuilder: (context, child, frame, sync) =>
              frame == null && !sync ? fallback : child,
        ),
      ),
    );
  }
}

class _Monogram extends StatelessWidget {
  const _Monogram({
    required this.station,
    required this.size,
    required this.radius,
  });
  final RadioStation station;
  final double size;
  final double radius;

  static const _hues = [262.0, 172.0, 18.0, 214.0, 330.0, 44.0, 140.0];

  @override
  Widget build(BuildContext context) {
    final hash = station.uuid.codeUnits.fold<int>(
      0,
      (a, e) => (a * 31 + e) & 0x7fffffff,
    );
    final hue = _hues[hash % _hues.length];
    final a = HSLColor.fromAHSL(1, hue, 0.55, 0.32).toColor();
    final b = HSLColor.fromAHSL(1, (hue + 40) % 360, 0.65, 0.52).toColor();
    final letters = station.name
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty && RegExp(r'[A-Za-z0-9]').hasMatch(w[0]))
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          colors: [a, b],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: letters.isEmpty
          ? Icon(
              Icons.radio_rounded,
              color: Colors.white.withValues(alpha: 0.9),
              size: size * 0.42,
            )
          : Text(
              letters,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: size * 0.34,
                letterSpacing: -0.5,
              ),
            ),
    );
  }
}

/// "LIVE" label: colour plus text, never colour alone.
class LiveBadge extends StatelessWidget {
  const LiveBadge({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 8, vertical: 2),
      decoration: BoxDecoration(
        color: c.live.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(HangoutRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: c.live, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            'LIVE',
            style: TextStyle(
              color: c.textPrimary,
              fontSize: compact ? 9.5 : 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

/// Starts a station, showing the one-time data-use notice first.
Future<void> playStationWithNotice(
  BuildContext context,
  WidgetRef ref,
  RadioStation station,
) async {
  final user = ref.read(radioUserProvider);
  if (!user.dataNoticeSeen) {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _DataNoticeSheet(station: station),
    );
    if (ok != true) return;
    ref.read(radioUserProvider.notifier).acknowledgeDataNotice();
  }
  await ref.read(playerProvider.notifier).playStation(station);
}

class _DataNoticeSheet extends ConsumerWidget {
  const _DataNoticeSheet({required this.station});
  final RadioStation station;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final mbh = station.megabytesPerHour;
    final dataSaver = ref.watch(radioUserProvider).dataSaver;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          HangoutSpacing.xl,
          0,
          HangoutSpacing.xl,
          HangoutSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.wifi_tethering_rounded,
              color: c.accentPrimary,
              size: 30,
            ),
            const SizedBox(height: HangoutSpacing.sm),
            Text('Internet radio uses data', style: t.titleLarge),
            const SizedBox(height: HangoutSpacing.xs),
            Text(
              'Stations stream live over the internet — this is not an FM tuner. '
              '${mbh != null ? '${station.name} uses about ${mbh.round()} MB per hour. ' : ''}'
              'Streams come directly from each station; Hangout lists them using the '
              'community-run radio-browser.info directory.',
              style: t.bodyMedium,
            ),
            const SizedBox(height: HangoutSpacing.sm),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: dataSaver,
              onChanged: (v) =>
                  ref.read(radioUserProvider.notifier).setDataSaver(v),
              title: const Text('Data saver'),
              subtitle: const Text('Prefer stations at 64 kbps or lower'),
            ),
            const SizedBox(height: HangoutSpacing.sm),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Start listening'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact card for horizontal carousels.
class StationCard extends ConsumerWidget {
  const StationCard({super.key, required this.ranked, this.width = 148});
  final RankedStation ranked;
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final s = ranked.station;
    final player = ref.watch(playerProvider);
    final isCurrent = player.station?.uuid == s.uuid;
    final reason = ranked.reasons.isNotEmpty
        ? ranked.reasons.first
        : s.descriptor;
    return Semantics(
      button: true,
      label: '${s.name}, ${s.placeLabel}${isCurrent ? ', now playing' : ''}',
      child: SizedBox(
        width: width,
        child: Material(
          color: c.bgElevated,
          borderRadius: BorderRadius.circular(HangoutRadii.lg),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => playStationWithNotice(context, ref, s),
            onLongPress: () => showStationActions(context, ref, s),
            child: Container(
              padding: const EdgeInsets.all(HangoutSpacing.sm),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(HangoutRadii.lg),
                border: Border.all(
                  color: isCurrent ? c.accentPrimary : c.borderSubtle,
                  width: isCurrent ? 1.5 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      StationArtwork(
                        station: s,
                        size: width - 26,
                        radius: HangoutRadii.md,
                      ),
                      if (isCurrent)
                        const Positioned(
                          left: 6,
                          top: 6,
                          child: LiveBadge(compact: true),
                        ),
                    ],
                  ),
                  const SizedBox(height: HangoutSpacing.xs),
                  Text(
                    s.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    reason.isEmpty ? s.placeLabel : reason,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: c.textSecondary),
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

/// Full-width row for lists.
class StationTile extends ConsumerWidget {
  const StationTile({super.key, required this.station, this.reason});
  final RadioStation station;
  final String? reason;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final player = ref.watch(playerProvider);
    final fav = ref.watch(
      radioUserProvider.select((u) => u.isFavorite(station.uuid)),
    );
    final isCurrent = player.station?.uuid == station.uuid;
    final hasReason = reason != null && reason!.isNotEmpty;
    // Don't repeat the region when the reason already names it.
    final showPlace =
        !hasReason ||
        (station.state.isNotEmpty && !reason!.contains(station.state));
    final subtitle = [
      if (hasReason) reason!,
      if (showPlace) station.placeLabel,
      if (station.codec.isNotEmpty)
        station.bitrateKbps > 0
            ? '${station.codec} ${station.bitrateKbps}k'
            : station.codec,
    ].where((e) => e.isNotEmpty).join(' · ');

    return Semantics(
      button: true,
      label: '${station.name}. $subtitle${isCurrent ? '. Now playing' : ''}',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => playStationWithNotice(context, ref, station),
        onLongPress: () => showStationActions(context, ref, station),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: HangoutSpacing.md,
            vertical: HangoutSpacing.xs,
          ),
          child: Row(
            children: [
              StationArtwork(station: station, size: 52, radius: 12),
              const SizedBox(width: HangoutSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (isCurrent) ...[
                          const LiveBadge(compact: true),
                          const SizedBox(width: 6),
                        ],
                        Expanded(
                          child: Text(
                            station.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.titleMedium?.copyWith(
                              fontSize: 15,
                              color: isCurrent
                                  ? c.accentPrimary
                                  : c.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodySmall?.copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: fav ? 'Remove from favourites' : 'Add to favourites',
                onPressed: () => ref
                    .read(radioUserProvider.notifier)
                    .toggleFavorite(station),
                icon: Icon(
                  fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  color: fav ? c.accentPrimary : c.textMuted,
                ),
              ),
              IconButton(
                tooltip: 'More options for ${station.name}',
                onPressed: () => showStationActions(context, ref, station),
                icon: Icon(Icons.more_vert_rounded, color: c.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showStationActions(
  BuildContext context,
  WidgetRef ref,
  RadioStation station,
) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => Consumer(
      builder: (context, ref, _) {
        final c = context.colors;
        final t = Theme.of(context).textTheme;
        final fav = ref.watch(
          radioUserProvider.select((u) => u.isFavorite(station.uuid)),
        );
        final mbh = station.megabytesPerHour;
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    HangoutSpacing.lg,
                    0,
                    HangoutSpacing.lg,
                    HangoutSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      StationArtwork(station: station, size: 56),
                      const SizedBox(width: HangoutSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              station.name,
                              style: t.titleMedium,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              station.placeLabel,
                              style: t.bodySmall?.copyWith(
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: HangoutSpacing.lg,
                  ),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final tag in station.tags.take(4)) _InfoChip(tag),
                      for (final l in station.languages.take(2)) _InfoChip(l),
                      if (station.codec.isNotEmpty)
                        _InfoChip(
                          station.bitrateKbps > 0
                              ? '${station.codec} · ${station.bitrateKbps} kbps'
                              : station.codec,
                        ),
                      if (mbh != null) _InfoChip('≈ ${mbh.round()} MB/hour'),
                      _InfoChip(
                        station.isSecureStream
                            ? 'Secure stream'
                            : 'Unencrypted stream',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: HangoutSpacing.xs),
                ListTile(
                  leading: const Icon(Icons.play_circle_rounded),
                  title: const Text('Play'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    playStationWithNotice(context, ref, station);
                  },
                ),
                ListTile(
                  leading: Icon(
                    fav
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                  ),
                  title: Text(
                    fav ? 'Remove from favourites' : 'Add to favourites',
                  ),
                  onTap: () => ref
                      .read(radioUserProvider.notifier)
                      .toggleFavorite(station),
                ),
                ListTile(
                  leading: const Icon(Icons.visibility_off_rounded),
                  title: const Text('Hide this station'),
                  subtitle: const Text(
                    'Not working or not for you. You can unhide in Settings.',
                  ),
                  onTap: () {
                    ref.read(radioUserProvider.notifier).hide(station);
                    if (ref.read(playerProvider).station?.uuid ==
                        station.uuid) {
                      ref.read(playerProvider.notifier).stopRadio();
                    }
                    Navigator.pop(sheetContext);
                    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                      SnackBar(
                        content: Text('${station.name} hidden on this device'),
                      ),
                    );
                  },
                ),
                const SizedBox(height: HangoutSpacing.xs),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class _InfoChip extends StatelessWidget {
  const _InfoChip(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(HangoutRadii.pill),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: c.textSecondary),
      ),
    );
  }
}

/// Carousel height that grows with the user's text size so cards never clip.
double stationCarouselHeight(BuildContext context, {double cardWidth = 148}) {
  final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
  return (cardWidth - 26) + 24 + 2 + (14 * 1.55 + 12 * 1.5) * scale + 10;
}

/// Horizontal loading placeholder that matches [StationCard] geometry.
class StationCarouselSkeleton extends StatelessWidget {
  const StationCarouselSkeleton({super.key, this.count = 4});
  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: 'Loading stations',
      child: SizedBox(
        height: stationCarouselHeight(context),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: HangoutSpacing.md),
          itemCount: count,
          separatorBuilder: (_, _) => const SizedBox(width: HangoutSpacing.sm),
          itemBuilder: (_, _) => Container(
            width: 148,
            decoration: BoxDecoration(
              color: c.bgElevated,
              borderRadius: BorderRadius.circular(HangoutRadii.lg),
              border: Border.all(color: c.borderSubtle),
            ),
          ),
        ),
      ),
    );
  }
}
