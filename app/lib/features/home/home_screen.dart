import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/context/listening_modes.dart';
import '../../core/location/location_context.dart';
import '../../core/models/music_models.dart';
import '../../core/notifications/notification_center.dart';
import '../../core/radio/radio_models.dart';
import '../../core/radio/station_ranking.dart';
import '../../core/state/hangout_providers.dart';
import '../../core/state/radio_providers.dart';
import '../../design_system/components/hangout_artwork.dart';
import '../../design_system/tokens.dart';
import '../premium/premium_banners.dart';
import '../promotions/promotion_card.dart';
import '../radio/location_sheet.dart';
import '../radio/station_widgets.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();
    final selected = ref.watch(selectedModeProvider);
    final suggestion = suggestModeFor(now);
    final activeMode = selected ?? suggestion.mode;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(localStationsProvider);
            ref.invalidate(globalTopProvider);
            ref.invalidate(modeStationsProvider(activeMode));
            await ref
                .read(localStationsProvider.future)
                .catchError(
                  (_) => const LocalStations(
                    scope: LocalScope.none,
                    title: '',
                    stations: [],
                    freshness: RadioDataFreshness.live,
                  ),
                );
          },
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _Header(now: now)),
              SliverToBoxAdapter(
                child: _ContextHero(
                  mode: activeMode,
                  suggestion: selected == null ? suggestion : null,
                ),
              ),
              SliverToBoxAdapter(
                child: _ModeRow(active: activeMode, suggested: suggestion.mode),
              ),
              SliverToBoxAdapter(child: _ModeStationsSection(mode: activeMode)),
              const SliverToBoxAdapter(child: _LocalRadioSection()),
              const SliverToBoxAdapter(child: _RecentStationsSection()),
              const SliverToBoxAdapter(child: _YourMusicSection()),
              const SliverToBoxAdapter(child: PromotionSection()),
              const SliverToBoxAdapter(child: _WorldSection()),
              const SliverToBoxAdapter(child: PremiumHomeBanner()),
              const SliverToBoxAdapter(child: _Attribution()),
              const SliverToBoxAdapter(
                child: SizedBox(height: HangoutSpacing.xl),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _Header extends ConsumerWidget {
  const _Header({required this.now});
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
        crossAxisAlignment: CrossAxisAlignment.start,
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
          unread > 0 ? Icons.notifications_rounded : Icons.notifications_none_rounded,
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

class _ContextHero extends ConsumerWidget {
  const _ContextHero({required this.mode, required this.suggestion});
  final ListeningMode mode;
  final ModeSuggestion? suggestion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(playerProvider);
    if (player.hasMedia) return _NowPlayingHero(player: player);
    return _SuggestionHero(mode: mode, suggestion: suggestion);
  }
}

class _HeroShell extends StatelessWidget {
  const _HeroShell({required this.child, this.onTap, this.semanticsLabel});
  final Widget child;
  final VoidCallback? onTap;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        HangoutSpacing.md,
        HangoutSpacing.sm,
        HangoutSpacing.md,
        HangoutSpacing.xs,
      ),
      child: Semantics(
        container: true,
        label: semanticsLabel,
        child: Material(
          borderRadius: BorderRadius.circular(HangoutRadii.lg + 4),
          clipBehavior: Clip.antiAlias,
          color: c.bgElevated,
          child: InkWell(
            onTap: onTap,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(HangoutRadii.lg + 4),
                border: Border.all(color: c.borderSubtle),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [c.accentSoft, c.bgElevated, c.bgElevated],
                  stops: const [0, 0.55, 1],
                ),
              ),
              padding: const EdgeInsets.all(HangoutSpacing.md),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _SuggestionHero extends ConsumerWidget {
  const _SuggestionHero({required this.mode, required this.suggestion});
  final ListeningMode mode;
  final ModeSuggestion? suggestion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final stations = ref.watch(modeStationsProvider(mode));
    final library = ref.watch(libraryProvider);
    final localMatches = library.matching(mode.libraryKeywords);
    final top = stations.asData?.value.stations.firstOrNull?.station;

    return _HeroShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: c.accentPrimary,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(mode.icon, color: c.onAccent),
              ),
              const SizedBox(width: HangoutSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(mode.label, style: t.titleLarge),
                    Text(
                      suggestion?.reason ?? 'Your chosen mode · ${mode.blurb}',
                      style: t.bodySmall?.copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: HangoutSpacing.md),
          Wrap(
            spacing: HangoutSpacing.xs,
            runSpacing: HangoutSpacing.xs,
            children: [
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: top == null
                    ? null
                    : () => playStationWithNotice(context, ref, top),
                icon: stations.isLoading
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: c.onAccent,
                        ),
                      )
                    : const Icon(Icons.radio_rounded),
                label: Text(
                  top == null
                      ? (stations.hasError
                            ? 'Radio offline'
                            : 'Finding stations…')
                      : 'Play ${mode.label} radio',
                ),
              ),
              if (localMatches.isNotEmpty)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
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
                  label: Text('${localMatches.length} of your songs'),
                ),
            ],
          ),
          if (top != null) ...[
            const SizedBox(height: HangoutSpacing.xs),
            Text(
              'Top pick: ${top.name}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.bodySmall?.copyWith(color: c.textSecondary),
            ),
          ],
          if (mode.suggestedSleepMinutes != null) ...[
            const SizedBox(height: HangoutSpacing.xs),
            Text(
              'Starts a ${mode.suggestedSleepMinutes}-minute sleep timer with your songs.',
              style: t.bodySmall?.copyWith(color: c.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

class _NowPlayingHero extends ConsumerWidget {
  const _NowPlayingHero({required this.player});
  final PlayerState player;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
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

    return _HeroShell(
      onTap: () => context.push('/now-playing'),
      semanticsLabel: '$status: $title',
      child: Row(
        children: [
          if (station != null)
            StationArtwork(station: station, size: 76, radius: 16)
          else if (track != null)
            HangoutArtwork(
              seed: track.artworkSeed,
              size: 76,
              radius: 16,
              hasEmbeddedArt: track.hasEmbeddedArt,
            ),
          const SizedBox(width: HangoutSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (station != null &&
                        player.status == PlaybackStatus.playing) ...[
                      const LiveBadge(compact: true),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        status,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall?.copyWith(
                          color: player.status == PlaybackStatus.error
                              ? c.error
                              : c.accentSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.titleLarge,
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodyMedium,
                ),
              ],
            ),
          ),
          IconButton.filled(
            iconSize: 30,
            style: IconButton.styleFrom(minimumSize: const Size(56, 56)),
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

// ---------------------------------------------------------------------------

class _ModeRow extends ConsumerWidget {
  const _ModeRow({required this.active, required this.suggested});
  final ListeningMode active;
  final ListeningMode suggested;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    return SizedBox(
      height: 64,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: HangoutSpacing.md,
          vertical: HangoutSpacing.xs,
        ),
        itemCount: ListeningMode.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: HangoutSpacing.xs),
        itemBuilder: (_, i) {
          // Active mode first so it is always visible without scrolling.
          final ordered = [
            active,
            ...ListeningMode.values.where((m) => m != active),
          ];
          final mode = ordered[i];
          final selected = mode == active;
          return Semantics(
            selected: selected,
            button: true,
            label:
                '${mode.label} mode${mode == suggested ? ', suggested' : ''}',
            excludeSemantics: true,
            child: ChoiceChip(
              selected: selected,
              showCheckmark: false,
              avatar: Icon(
                mode.icon,
                size: 18,
                color: selected ? c.onAccent : c.textSecondary,
              ),
              label: Text(mode.label),
              labelStyle: TextStyle(
                color: selected ? c.onAccent : c.textPrimary,
                fontWeight: FontWeight.w600,
              ),
              selectedColor: c.accentPrimary,
              backgroundColor: c.bgSurface,
              side: BorderSide(
                color: selected ? c.accentPrimary : c.borderSubtle,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(HangoutRadii.pill),
              ),
              materialTapTargetSize: MaterialTapTargetSize.padded,
              onSelected: (_) => ref
                  .read(selectedModeProvider.notifier)
                  .select(mode == suggested && selected ? null : mode),
            ),
          );
        },
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.subtitle, this.trailing});
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        HangoutSpacing.md,
        HangoutSpacing.lg,
        HangoutSpacing.xs,
        HangoutSpacing.xs,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(title, style: t.titleLarge),
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      subtitle!,
                      style: t.bodySmall?.copyWith(color: c.textSecondary),
                    ),
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class _Carousel extends StatelessWidget {
  const _Carousel({required this.items});
  final List<RankedStation> items;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: stationCarouselHeight(context),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: HangoutSpacing.md),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: HangoutSpacing.sm),
        itemBuilder: (_, i) => StationCard(ranked: items[i]),
      ),
    );
  }
}

class _InlineNotice extends StatelessWidget {
  const _InlineNotice({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: HangoutSpacing.md),
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          HangoutSpacing.sm,
          HangoutSpacing.xs,
          HangoutSpacing.xs,
          HangoutSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: c.bgSurface,
          borderRadius: BorderRadius.circular(HangoutRadii.md),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: c.textSecondary),
            const SizedBox(width: HangoutSpacing.xs),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: c.textSecondary),
              ),
            ),
            if (actionLabel != null)
              TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
          ],
        ),
      ),
    );
  }
}

String? _freshnessNote(RadioDataFreshness f) => switch (f) {
  RadioDataFreshness.staleOffline => 'Offline · showing saved stations',
  _ => null,
};

class _ModeStationsSection extends ConsumerWidget {
  const _ModeStationsSection({required this.mode});
  final ListeningMode mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (mode == ListeningMode.localRadio) return const SizedBox.shrink();
    final data = ref.watch(modeStationsProvider(mode));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          title: '${mode.label} radio',
          subtitle: data.asData == null
              ? mode.blurb
              : [
                  data.asData!.value.scopeLabel,
                  _freshnessNote(data.asData!.value.freshness),
                ].nonNulls.join(' · '),
        ),
        data.when(
          loading: () => const StationCarouselSkeleton(),
          error: (_, _) => _InlineNotice(
            icon: Icons.cloud_off_rounded,
            message:
                'Radio needs a connection. Your own music still works offline.',
            actionLabel: 'Retry',
            onAction: () => ref.invalidate(modeStationsProvider(mode)),
          ),
          data: (d) => d.stations.isEmpty
              ? const _InlineNotice(
                  icon: Icons.radio_rounded,
                  message: 'No working stations for this mode right now.',
                )
              : _Carousel(items: d.stations.take(12).toList()),
        ),
      ],
    );
  }
}

class _LocalRadioSection extends ConsumerWidget {
  const _LocalRadioSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final loc = ref.watch(locationProvider);
    final data = ref.watch(localStationsProvider);

    if (!loc.hasCountry) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionHeader(title: 'Radio from your area'),
          _InlineNotice(
            icon: Icons.add_location_alt_rounded,
            message: 'Choose a country or use your approximate area to hear local stations.',
            actionLabel: 'Set area',
            onAction: () => showLocationSheet(context),
          ),
        ],
      );
    }

    return data.when(
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            title: 'On air in ${loc.hasRegion ? loc.region : loc.shortLabel}',
          ),
          const StationCarouselSkeleton(),
        ],
      ),
      error: (_, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionHeader(title: 'Radio from your area'),
          _InlineNotice(
            icon: Icons.cloud_off_rounded,
            message:
                'Couldn\'t reach the station directory. Check your connection.',
            actionLabel: 'Retry',
            onAction: () => ref.invalidate(localStationsProvider),
          ),
        ],
      ),
      data: (local) {
        final subtitle = [
          if (local.regionHadTooFew)
            'Few stations list ${loc.region}, so showing the whole country',
          _freshnessNote(local.freshness),
        ].nonNulls.join(' · ');
        final languages = local.languages;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionHeader(
              title: local.title,
              subtitle: subtitle.isEmpty
                  ? 'Ranked by region, language and stream health'
                  : subtitle,
              trailing: TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () => context.go('/radio'),
                child: const Text('See all'),
              ),
            ),
            if (local.stations.isEmpty)
              const _InlineNotice(
                icon: Icons.radio_rounded,
                message: 'No working stations listed here yet. Try "Around the world" below.',
              )
            else
              _Carousel(items: local.stations.take(12).toList()),
            if (languages.length > 1) ...[
              const _SectionHeader(
                title: 'Languages on air',
                subtitle: 'From stations in your area',
              ),
              SizedBox(
                height: 56,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: HangoutSpacing.md,
                    vertical: 4,
                  ),
                  itemCount: languages.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: HangoutSpacing.xs),
                  itemBuilder: (_, i) => ActionChip(
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    backgroundColor: c.bgSurface,
                    side: BorderSide(color: c.borderSubtle),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(HangoutRadii.pill),
                    ),
                    avatar: Icon(
                      Icons.translate_rounded,
                      size: 16,
                      color: c.accentPrimary,
                    ),
                    label: Text(
                      languages[i][0].toUpperCase() + languages[i].substring(1),
                    ),
                    onPressed: () => context.go(
                      Uri(
                        path: '/radio',
                        queryParameters: {
                          'language': languages[i],
                          'country': loc.countryCode,
                        },
                      ).toString(),
                    ),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _RecentStationsSection extends ConsumerWidget {
  const _RecentStationsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recents = ref.watch(radioUserProvider.select((u) => u.recents));
    if (recents.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeader(
          title: 'Recently on air',
          subtitle: 'Stations you played, kept on this device',
        ),
        _Carousel(
          items: recents.map((s) => RankedStation(s, 0, const [])).toList(),
        ),
      ],
    );
  }
}

class _YourMusicSection extends ConsumerWidget {
  const _YourMusicSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final library = ref.watch(libraryProvider);
    final settings = ref.watch(appSettingsProvider);
    final tracks = library.tracks;

    if (tracks.isEmpty) {
      final loading = settings.libraryLoadState == LibraryLoadState.loading;
      final empty = settings.libraryLoadState == LibraryLoadState.empty;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionHeader(title: 'Your music'),
          _InlineNotice(
            icon: Icons.library_music_rounded,
            message: loading
                ? 'Scanning your music…'
                : empty
                ? 'No music files found on this phone yet. Radio works without them.'
                : settings.permissionState == MediaPermissionState.denied
                ? 'Music access is off. Allow it to play songs saved on this phone.'
                : 'Play songs saved on this phone — they stay on your device.',
            actionLabel: loading || empty ? null : 'Add music',
            onAction: () =>
                ref.read(libraryProvider.notifier).scanDeviceLibrary(),
          ),
        ],
      );
    }

    final recent = tracks.take(10).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          title: 'Your music',
          subtitle: '${tracks.length} songs on this phone',
          trailing: TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => context.go('/library'),
            child: const Text('Library'),
          ),
        ),
        SizedBox(
          height:
              128 +
              6 +
              (13.5 * 1.35 + 12 * 1.45) *
                  (MediaQuery.textScalerOf(context).scale(14) / 14) +
              8,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: HangoutSpacing.md),
            itemCount: recent.length,
            separatorBuilder: (_, _) =>
                const SizedBox(width: HangoutSpacing.sm),
            itemBuilder: (_, i) {
              final track = recent[i];
              return Semantics(
                button: true,
                label: '${track.title} by ${track.artist}',
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(HangoutRadii.md),
                  onTap: () => ref
                      .read(playerProvider.notifier)
                      .playTrack(track, newQueue: tracks),
                  child: SizedBox(
                    width: 128,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        HangoutArtwork(
                          seed: track.artworkSeed,
                          size: 128,
                          radius: HangoutRadii.md,
                          hasEmbeddedArt: track.hasEmbeddedArt,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.titleMedium?.copyWith(fontSize: 13.5),
                        ),
                        Text(
                          track.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodySmall?.copyWith(color: c.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _WorldSection extends ConsumerWidget {
  const _WorldSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(globalTopProvider);
    return data.maybeWhen(
      data: (stations) => stations.isEmpty
          ? const SizedBox.shrink()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SectionHeader(
                  title: 'Around the world',
                  subtitle: 'Most-loved stations in the directory',
                ),
                _Carousel(items: stations.take(14).toList()),
              ],
            ),
      loading: () => const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(title: 'Around the world'),
          StationCarouselSkeleton(),
        ],
      ),
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class _Attribution extends StatelessWidget {
  const _Attribution();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        HangoutSpacing.md,
        HangoutSpacing.xl,
        HangoutSpacing.md,
        0,
      ),
      child: Text(
        'Internet radio streams come directly from each station. Station directory by radio-browser.info (community-maintained).',
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: c.textMuted),
      ),
    );
  }
}
