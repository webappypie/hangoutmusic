import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/location/location_context.dart';
import '../../core/radio/radio_models.dart';
import '../../core/state/radio_providers.dart';
import '../../design_system/tokens.dart';

Future<void> showLocationSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _LocationSheet(),
  );
}

class _LocationSheet extends ConsumerStatefulWidget {
  const _LocationSheet();

  @override
  ConsumerState<_LocationSheet> createState() => _LocationSheetState();
}

class _LocationSheetState extends ConsumerState<_LocationSheet> {
  String _filter = '';
  RadioCountry? _picked;
  bool _resolving = false;
  String? _message;

  Future<void> _useDevice() async {
    setState(() {
      _resolving = true;
      _message = null;
    });
    final result = await ref.read(locationProvider.notifier).useDeviceArea();
    if (!mounted) return;
    setState(() => _resolving = false);
    switch (result) {
      case DeviceLocationFound(:final context):
        Navigator.pop(this.context);
        ScaffoldMessenger.maybeOf(this.context)?.showSnackBar(
          SnackBar(content: Text('Area set to ${context.shortLabel}')),
        );
      case DeviceLocationDenied(:final permanently):
        setState(
          () => _message = permanently
              ? 'Location is turned off for Hangout. You can allow it in system settings, or pick a country below.'
              : 'No problem — pick a country below instead.',
        );
      case DeviceLocationUnavailable(:final reason):
        setState(
          () => _message =
              'Couldn\'t determine your area ($reason). Pick a country below.',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final loc = ref.watch(locationProvider);
    final countries = ref.watch(countriesProvider);
    final height = MediaQuery.sizeOf(context).height * 0.86;

    return SizedBox(
      height: height,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              HangoutSpacing.lg,
              0,
              HangoutSpacing.lg,
              HangoutSpacing.xs,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _picked == null
                      ? 'Your listening area'
                      : 'Region in ${_picked!.name}',
                  style: t.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  _picked == null
                      ? 'Used only to find radio from your country or region. Hangout never tracks you or stores coordinates.'
                      : 'Optional. Regions come from what stations list in the directory.',
                  style: t.bodyMedium,
                ),
                if (_picked == null) ...[
                  const SizedBox(height: HangoutSpacing.sm),
                  _CurrentAreaRow(loc: loc),
                ],
              ],
            ),
          ),
          if (_picked == null) ...[
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: HangoutSpacing.lg,
                vertical: HangoutSpacing.xs,
              ),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: _resolving ? null : _useDevice,
                  icon: _resolving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location_rounded),
                  label: Text(
                    _resolving
                        ? 'Finding your area…'
                        : 'Use my approximate area',
                  ),
                ),
              ),
            ),
            if (_message != null)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: HangoutSpacing.lg,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _message!,
                        style: t.bodySmall?.copyWith(color: c.textSecondary),
                      ),
                    ),
                    if (_message!.startsWith('Location is turned off'))
                      TextButton(
                        onPressed: () =>
                            ref.read(locationBridgeProvider).openAppSettings(),
                        child: const Text('Settings'),
                      ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                HangoutSpacing.lg,
                HangoutSpacing.xs,
                HangoutSpacing.lg,
                HangoutSpacing.xs,
              ),
              child: TextField(
                onChanged: (v) =>
                    setState(() => _filter = v.trim().toLowerCase()),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded),
                  hintText: 'Search countries',
                  filled: true,
                  fillColor: c.bgSurface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(HangoutRadii.md),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Expanded(
              child: countries.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => _OfflineCountries(
                  onRetry: () => ref.invalidate(countriesProvider),
                ),
                data: (list) {
                  final filtered = list
                      .where(
                        (cn) =>
                            _filter.isEmpty ||
                            cn.name.toLowerCase().contains(_filter) ||
                            cn.code.toLowerCase() == _filter,
                      )
                      .toList();
                  return ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final cn = filtered[i];
                      final selected = cn.code == loc.countryCode;
                      return ListTile(
                        leading: Text(
                          _flag(cn.code),
                          style: const TextStyle(fontSize: 22),
                        ),
                        title: Text(cn.name),
                        subtitle: Text(
                          '${cn.stationCount} station${cn.stationCount == 1 ? '' : 's'}',
                        ),
                        trailing: selected
                            ? Icon(Icons.check_rounded, color: c.accentPrimary)
                            : null,
                        onTap: () => setState(() => _picked = cn),
                      );
                    },
                  );
                },
              ),
            ),
          ] else
            Expanded(
              child: _RegionPicker(
                country: _picked!,
                onBack: () => setState(() => _picked = null),
              ),
            ),
        ],
      ),
    );
  }
}

class _CurrentAreaRow extends ConsumerWidget {
  const _CurrentAreaRow({required this.loc});
  final LocationContext loc;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(HangoutSpacing.sm),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(HangoutRadii.md),
      ),
      child: Row(
        children: [
          Icon(Icons.place_rounded, color: c.accentPrimary),
          const SizedBox(width: HangoutSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  loc.hasCountry ? loc.shortLabel : 'Not set',
                  style: t.titleMedium?.copyWith(fontSize: 15),
                ),
                Text(
                  loc.source.label,
                  style: t.bodySmall?.copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
          if (loc.source == LocationSource.manual ||
              loc.source == LocationSource.device)
            TextButton(
              onPressed: () => ref.read(locationProvider.notifier).reset(),
              child: const Text('Reset'),
            ),
        ],
      ),
    );
  }
}

class _RegionPicker extends ConsumerWidget {
  const _RegionPicker({required this.country, required this.onBack});
  final RadioCountry country;
  final VoidCallback onBack;

  void _choose(BuildContext context, WidgetRef ref, String region) {
    ref
        .read(locationProvider.notifier)
        .setManual(
          countryCode: country.code,
          countryName: country.name,
          region: region,
        );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final result = ref.watch(
      radioSearchProvider(RadioQuery(countryCode: country.code, limit: 100)),
    );
    return Column(
      children: [
        ListTile(
          leading: Icon(Icons.public_rounded, color: c.accentPrimary),
          title: Text('All of ${country.name}'),
          subtitle: const Text('Recommended'),
          onTap: () => _choose(context, ref, ''),
        ),
        const Divider(height: 1),
        Expanded(
          child: result.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Center(
              child: Text(
                'Regions need a connection. "All of ${country.name}" works offline later.',
                textAlign: TextAlign.center,
              ),
            ),
            data: (r) {
              final counts = <String, int>{};
              for (final s in r.data) {
                final st = s.station.state.trim();
                if (st.isNotEmpty) counts[st] = (counts[st] ?? 0) + 1;
              }
              final regions = counts.entries.where((e) => e.value >= 2).toList()
                ..sort((a, b) => b.value.compareTo(a.value));
              if (regions.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(HangoutSpacing.lg),
                  child: Text(
                    'Stations in ${country.name} don\'t list regions, so Hangout will show the whole country.',
                    textAlign: TextAlign.center,
                  ),
                );
              }
              return ListView(
                children: [
                  for (final e in regions)
                    ListTile(
                      title: Text(e.key),
                      subtitle: Text(
                        '${e.value} popular stations list this region',
                      ),
                      onTap: () => _choose(context, ref, e.key),
                    ),
                ],
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(HangoutSpacing.sm),
          child: TextButton.icon(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text('Countries'),
          ),
        ),
      ],
    );
  }
}

class _OfflineCountries extends StatelessWidget {
  const _OfflineCountries({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(HangoutSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 36),
            const SizedBox(height: HangoutSpacing.xs),
            const Text(
              'The country list needs a connection the first time.',
              textAlign: TextAlign.center,
            ),
            TextButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}

/// Regional-indicator flag emoji from an ISO 3166-1 alpha-2 code.
String _flag(String code) {
  if (code.length != 2) return '🏳';
  final a = code.toUpperCase().codeUnitAt(0) - 0x41 + 0x1F1E6;
  final b = code.toUpperCase().codeUnitAt(1) - 0x41 + 0x1F1E6;
  return String.fromCharCodes([a, b]);
}
