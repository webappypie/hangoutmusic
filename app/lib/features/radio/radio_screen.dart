import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ads/ads_service.dart';
import '../ads/ad_slots.dart';

import '../../core/radio/radio_models.dart';
import '../../core/state/radio_providers.dart';
import '../../design_system/components/hangout_widgets.dart';
import '../../design_system/tokens.dart';
import 'location_sheet.dart';
import 'station_widgets.dart';

const _genres = [
  'pop',
  'news',
  'rock',
  'jazz',
  'classical',
  'dance',
  'hip hop',
  'talk',
  'bollywood',
  'lofi',
  'ambient',
  'country',
  'electronic',
  'folk',
  'oldies',
];

class RadioScreen extends ConsumerStatefulWidget {
  const RadioScreen({super.key, this.initialLanguage, this.initialCountry});
  final String? initialLanguage;
  final String? initialCountry;

  @override
  ConsumerState<RadioScreen> createState() => _RadioScreenState();
}

enum _RadioView { local, favourites, recent }

class _RadioScreenState extends ConsumerState<RadioScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';
  String? _language;
  String? _genre;
  bool _worldwide = false;
  _RadioView _view = _RadioView.local;

  @override
  void initState() {
    super.initState();
    _language = widget.initialLanguage;
  }

  @override
  void didUpdateWidget(covariant RadioScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialLanguage != oldWidget.initialLanguage &&
        widget.initialLanguage != null) {
      setState(() {
        _language = widget.initialLanguage;
        _view = _RadioView.local;
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  bool get _filtering =>
      _query.isNotEmpty || _language != null || _genre != null || _worldwide;

  RadioQuery _buildQuery(String countryCode) => RadioQuery(
    name: _query.isEmpty ? null : _query,
    countryCode: _worldwide || countryCode.isEmpty ? null : countryCode,
    language: _language,
    tag: _genre,
    limit: 60,
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final loc = ref.watch(locationProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  HangoutSpacing.md,
                  HangoutSpacing.sm,
                  HangoutSpacing.md,
                  0,
                ),
                child: Row(
                  children: [
                    Semantics(
                      header: true,
                      child: Text('Radio', style: t.headlineMedium),
                    ),
                    const Spacer(),
                    Flexible(
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: () => showLocationSheet(context),
                        icon: const Icon(Icons.place_rounded, size: 18),
                        label: Text(
                          loc.hasCountry ? loc.shortLabel : 'Set area',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  HangoutSpacing.md,
                  HangoutSpacing.xs,
                  HangoutSpacing.md,
                  0,
                ),
                child: TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onChanged: (v) {
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 450), () {
                      if (mounted) setState(() => _query = v.trim());
                    });
                  },
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _search.clear();
                              setState(() => _query = '');
                            },
                          ),
                    hintText: 'Search stations',
                    filled: true,
                    fillColor: c.bgSurface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(HangoutRadii.md),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 60,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: HangoutSpacing.md,
                    vertical: HangoutSpacing.xs,
                  ),
                  children: [
                    FilterChip(
                      selected: _worldwide,
                      label: const Text('Worldwide'),
                      avatar: const Icon(Icons.public_rounded, size: 16),
                      onSelected: (v) => setState(() => _worldwide = v),
                    ),
                    const SizedBox(width: 6),
                    if (_language != null) ...[
                      InputChip(
                        label: Text(
                          _language![0].toUpperCase() + _language!.substring(1),
                        ),
                        avatar: const Icon(Icons.translate_rounded, size: 16),
                        onDeleted: () => setState(() => _language = null),
                        deleteButtonTooltipMessage: 'Remove language filter',
                      ),
                      const SizedBox(width: 6),
                    ],
                    for (final g in _genres) ...[
                      ChoiceChip(
                        selected: _genre == g,
                        label: Text(g[0].toUpperCase() + g.substring(1)),
                        onSelected: (v) =>
                            setState(() => _genre = v ? g : null),
                      ),
                      const SizedBox(width: 6),
                    ],
                  ],
                ),
              ),
            ),
            if (!_filtering)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: HangoutSpacing.md,
                  ),
                  child: SegmentedButton<_RadioView>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: _RadioView.local,
                        label: Text('Local'),
                        icon: Icon(Icons.cell_tower_rounded),
                      ),
                      ButtonSegment(
                        value: _RadioView.favourites,
                        label: Text('Saved'),
                        icon: Icon(Icons.favorite_rounded),
                      ),
                      ButtonSegment(
                        value: _RadioView.recent,
                        label: Text('Recent'),
                        icon: Icon(Icons.history_rounded),
                      ),
                    ],
                    selected: {_view},
                    onSelectionChanged: (s) => setState(() => _view = s.first),
                  ),
                ),
              ),
            const SliverToBoxAdapter(
              child: SizedBox(height: HangoutSpacing.xs),
            ),
            if (_filtering)
              _ResultsSliver(query: _buildQuery(loc.countryCode))
            else
              switch (_view) {
                _RadioView.local => const _LocalSliver(),
                _RadioView.favourites => const _SavedSliver(),
                _RadioView.recent => const _RecentSliver(),
              },
            const SliverToBoxAdapter(
              child: SizedBox(height: HangoutSpacing.xl),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultsSliver extends ConsumerWidget {
  const _ResultsSliver({required this.query});
  final RadioQuery query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final results = ref.watch(radioSearchProvider(query));
    return results.when(
      loading: () => const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, _) => SliverFillRemaining(
        hasScrollBody: false,
        child: HangoutStateView(
          kind: HangoutViewStateKind.offline,
          title: 'Station search is offline',
          message: 'Searching needs a connection. Saved and recent stations are still available.',
          actionLabel: 'Try again',
          onAction: () => ref.invalidate(radioSearchProvider(query)),
        ),
      ),
      data: (r) {
        if (r.data.isEmpty) {
          return const SliverFillRemaining(
            hasScrollBody: false,
            child: HangoutStateView(
              kind: HangoutViewStateKind.empty,
              title: 'No working stations found',
              message:
                  'Try another name, remove a filter, or switch to Worldwide.',
            ),
          );
        }
        final ads = ref.watch(adsAllowedProvider);
        const interleave = NativeAdInterleave();
        return SliverList.builder(
          itemCount:
              interleave.itemCount(r.data.length, enabled: ads) +
              (r.freshness == RadioDataFreshness.staleOffline ? 1 : 0),
          itemBuilder: (_, i) {
            if (r.freshness == RadioDataFreshness.staleOffline) {
              if (i == 0) return const _OfflineBanner();
              i -= 1;
            }
            final slot = interleave.resolve(i, r.data.length, enabled: ads);
            if (slot.isAd) {
              return const NativeAdSlot(
                placementKey: AdPlacements.radioListNative,
              );
            }
            final ranked = r.data[slot.row];
            return StationTile(
              station: ranked.station,
              reason: ranked.reasons.firstOrNull,
            );
          },
        );
      },
    );
  }
}

class _LocalSliver extends ConsumerWidget {
  const _LocalSliver();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = ref.watch(locationProvider);
    if (!loc.hasCountry) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: HangoutStateView(
          kind: HangoutViewStateKind.empty,
          title: 'Where are you listening from?',
          message: 'Pick a country, or let Hangout use your approximate area once. You can still search worldwide.',
          actionLabel: 'Set area',
          onAction: () => showLocationSheet(context),
        ),
      );
    }
    final local = ref.watch(localStationsProvider);
    return local.when(
      loading: () => const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, _) => SliverFillRemaining(
        hasScrollBody: false,
        child: HangoutStateView(
          kind: HangoutViewStateKind.offline,
          title: 'Can\'t reach the station directory',
          message: 'Check your connection. Saved stations keep working when their streams are reachable.',
          actionLabel: 'Try again',
          onAction: () => ref.invalidate(localStationsProvider),
        ),
      ),
      data: (l) {
        final ads = ref.watch(adsAllowedProvider);
        const interleave = NativeAdInterleave();
        return SliverList.builder(
          itemCount: interleave.itemCount(l.stations.length, enabled: ads) + 1,
          itemBuilder: (context, i) {
            if (i == 0) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(
                  HangoutSpacing.md,
                  HangoutSpacing.xs,
                  HangoutSpacing.md,
                  HangoutSpacing.xs,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (l.regionHadTooFew)
                      Text(
                        'Few stations list ${loc.region}, so this covers the whole country.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    if (l.freshness == RadioDataFreshness.staleOffline)
                      const _OfflineBanner(),
                  ],
                ),
              );
            }
            final slot = interleave.resolve(
              i - 1,
              l.stations.length,
              enabled: ads,
            );
            if (slot.isAd) {
              return const NativeAdSlot(
                placementKey: AdPlacements.radioListNative,
              );
            }
            final ranked = l.stations[slot.row];
            return StationTile(
              station: ranked.station,
              reason: ranked.reasons.firstOrNull,
            );
          },
        );
      },
    );
  }
}

class _SavedSliver extends ConsumerWidget {
  const _SavedSliver();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favs = ref.watch(radioUserProvider.select((u) => u.favorites));
    if (favs.isEmpty) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: HangoutStateView(
          kind: HangoutViewStateKind.empty,
          title: 'No saved stations yet',
          message: 'Tap the heart on any station to keep it here. Saved stations stay on this device.',
        ),
      );
    }
    return SliverList.builder(
      itemCount: favs.length,
      itemBuilder: (_, i) => StationTile(station: favs[i]),
    );
  }
}

class _RecentSliver extends ConsumerWidget {
  const _RecentSliver();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recents = ref.watch(radioUserProvider.select((u) => u.recents));
    if (recents.isEmpty) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: HangoutStateView(
          kind: HangoutViewStateKind.empty,
          title: 'Nothing played yet',
          message: 'Stations you listen to appear here. History never leaves your phone.',
        ),
      );
    }
    return SliverList.builder(
      itemCount: recents.length + 1,
      itemBuilder: (_, i) {
        if (i == recents.length) {
          return Center(
            child: TextButton(
              onPressed: () =>
                  ref.read(radioUserProvider.notifier).clearRecents(),
              child: const Text('Clear history'),
            ),
          );
        }
        return StationTile(station: recents[i]);
      },
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: HangoutSpacing.md,
        vertical: 4,
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_off_rounded, size: 16, color: c.warning),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'Offline — showing stations saved earlier. Streams still need a connection.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
