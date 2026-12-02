import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/location/location_context.dart';
import '../../core/models/music_models.dart';
import '../../core/state/hangout_providers.dart';
import '../../core/state/radio_providers.dart';
import '../../design_system/tokens.dart';
import '../premium/premium_banners.dart';
import '../radio/location_sheet.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final settings = ref.watch(appSettingsProvider);
    final radio = ref.watch(radioUserProvider);
    final loc = ref.watch(locationProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            HangoutSpacing.md,
            0,
            HangoutSpacing.md,
            HangoutSpacing.md,
          ),
          children: [
            Text(
              'Your settings stay on this phone. No account needed.',
              style: t.bodyMedium,
            ),
            const SizedBox(height: HangoutSpacing.md),
            const PremiumSettingsCard(),

            const _GroupLabel('Look & feel'),
            _Group(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    HangoutSpacing.md,
                    HangoutSpacing.sm,
                    HangoutSpacing.md,
                    0,
                  ),
                  child: SegmentedButton<ThemeMode>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('Dark'),
                        icon: Icon(Icons.dark_mode_rounded),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('Light'),
                        icon: Icon(Icons.light_mode_rounded),
                      ),
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('Auto'),
                        icon: Icon(Icons.brightness_auto_rounded),
                      ),
                    ],
                    selected: {settings.themeMode},
                    onSelectionChanged: (s) => ref
                        .read(appSettingsProvider.notifier)
                        .setThemeMode(s.first),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(HangoutSpacing.md),
                  child: _PalettePicker(selected: settings.palette),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.motion_photos_off_outlined),
                  title: const Text('Reduce motion'),
                  subtitle: const Text('Fewer animations across the app'),
                  value: settings.reducedMotion,
                  onChanged: (v) => ref
                      .read(appSettingsProvider.notifier)
                      .setReducedMotion(v),
                ),
              ],
            ),

            const _GroupLabel('Radio'),
            _Group(
              children: [
                ListTile(
                  leading: const Icon(Icons.place_rounded),
                  title: const Text('Listening area'),
                  subtitle: Text(
                    '${loc.hasCountry ? loc.shortLabel : 'Not set'} · ${loc.source.label}',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showLocationSheet(context),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.data_saver_on_rounded),
                  title: const Text('Data saver'),
                  subtitle: const Text('Prefer stations at 64 kbps or lower'),
                  value: radio.dataSaver,
                  onChanged: (v) =>
                      ref.read(radioUserProvider.notifier).setDataSaver(v),
                ),
                if (radio.hidden.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.visibility_rounded),
                    title: Text(
                      'Show ${radio.hidden.length} hidden station${radio.hidden.length == 1 ? '' : 's'}',
                    ),
                    onTap: () =>
                        ref.read(radioUserProvider.notifier).unhideAll(),
                  ),
                ListTile(
                  leading: const Icon(Icons.history_toggle_off_rounded),
                  title: const Text('Clear radio history'),
                  subtitle: Text(
                    '${radio.recents.length} recent stations on this device',
                  ),
                  enabled: radio.recents.isNotEmpty,
                  onTap: () =>
                      ref.read(radioUserProvider.notifier).clearRecents(),
                ),
              ],
            ),

            const _GroupLabel('Sound'),
            _Group(
              children: [
                ListTile(
                  leading: const Icon(Icons.tune_rounded),
                  title: const Text('Sound & EQ'),
                  subtitle: const Text(
                    'Equalizer, bass and virtualizer for Hangout playback',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/audio-studio'),
                ),
              ],
            ),

            const _GroupLabel('Notifications'),
            _Group(
              children: [
                ListTile(
                  leading: const Icon(Icons.notifications_none_rounded),
                  title: const Text('Notification Center'),
                  subtitle: const Text('News, updates and offers from Hangout'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/notifications'),
                ),
              ],
            ),

            const _GroupLabel('Privacy'),
            _Group(
              children: [
                ListTile(
                  leading: const Icon(Icons.library_music_outlined),
                  title: const Text('Music on this phone'),
                  subtitle: Text(switch (settings.permissionState) {
                    MediaPermissionState.granted => 'Access allowed',
                    MediaPermissionState.denied => 'Access off — tap to allow',
                    MediaPermissionState.notRequested =>
                      'Not set up — tap to allow',
                  }),
                  onTap:
                      settings.permissionState == MediaPermissionState.granted
                      ? null
                      : () => ref
                            .read(libraryProvider.notifier)
                            .scanDeviceLibrary(),
                ),
                ListTile(
                  leading: const Icon(Icons.location_off_outlined),
                  title: const Text('Location'),
                  subtitle: Text(
                    loc.source == LocationSource.device
                        ? 'Approximate area used once and saved as ${loc.shortLabel}. No coordinates stored.'
                        : 'Not used. Only a country/region you chose or your phone\'s region setting.',
                  ),
                  trailing:
                      loc.source == LocationSource.device ||
                          loc.source == LocationSource.manual
                      ? TextButton(
                          onPressed: () =>
                              ref.read(locationProvider.notifier).reset(),
                          child: const Text('Forget'),
                        )
                      : null,
                ),
                const ListTile(
                  leading: Icon(Icons.shield_outlined),
                  title: Text('What leaves your phone'),
                  subtitle: Text(
                    'Station searches go to the radio-browser.info directory, and each stream is fetched from its station. '
                    'WebAppyPie WAPCentral service receives a random install ID (to deliver notifications and sync read state), '
                    'a push token, and anonymous promotion views and taps. Google Play handles purchases. '
                    'Your songs, Studio edits, listening history and favourites are never uploaded.',
                  ),
                ),
              ],
            ),

            const _GroupLabel('About'),
            _Group(
              children: [
                const ListTile(
                  leading: Icon(Icons.info_outline_rounded),
                  title: Text('Hangout 1.2.0'),
                  subtitle: Text('Music that moves with you'),
                ),
                ListTile(
                  leading: const Icon(Icons.favorite_outline_rounded),
                  title: const Text('Credits'),
                  subtitle: const Text(
                    'Station directory: radio-browser.info, a free community project. Streams belong to their stations.',
                  ),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: 'Hangout',
                    applicationVersion: '1.2.0',
                  ),
                ),
              ],
            ),
            const SizedBox(height: HangoutSpacing.xl),
          ],
        ),
      ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        4,
        HangoutSpacing.md,
        4,
        HangoutSpacing.xs,
      ),
      child: Semantics(
        header: true,
        child: Text(
          text.toUpperCase(),
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: context.colors.textMuted,
            letterSpacing: 1.1,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // A Material (not a decorated Container) so ListTile ink splashes stay visible.
    return Material(
      color: c.bgElevated,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(HangoutRadii.lg),
        side: BorderSide(color: c.borderSubtle),
      ),
      child: Column(children: children),
    );
  }
}

class _PalettePicker extends ConsumerWidget {
  const _PalettePicker({required this.selected});
  final HangoutPalette selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth > 520 ? 4 : 2;
        final width =
            (constraints.maxWidth - (columns - 1) * HangoutSpacing.sm) /
            columns;
        return Wrap(
          spacing: HangoutSpacing.sm,
          runSpacing: HangoutSpacing.sm,
          children: [
            for (final p in HangoutPalette.values)
              Semantics(
                selected: p == selected,
                button: true,
                label: '${p.label} palette, ${p.description}',
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(HangoutRadii.md),
                  onTap: () =>
                      ref.read(appSettingsProvider.notifier).setPalette(p),
                  child: Container(
                    width: width,
                    padding: const EdgeInsets.all(HangoutSpacing.sm),
                    decoration: BoxDecoration(
                      color: (isDark ? p.dark : p.light).bgBase,
                      borderRadius: BorderRadius.circular(HangoutRadii.md),
                      border: Border.all(
                        color: p == selected ? c.accentPrimary : c.borderSubtle,
                        width: p == selected ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        _Swatch(colors: isDark ? p.dark : p.light),
                        const SizedBox(width: HangoutSpacing.xs),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.label,
                                style: TextStyle(
                                  color:
                                      (isDark ? p.dark : p.light).textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                p.description,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color:
                                      (isDark ? p.dark : p.light).textSecondary,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (p == selected)
                          Icon(
                            Icons.check_circle_rounded,
                            size: 18,
                            color: (isDark ? p.dark : p.light).accentPrimary,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.colors});
  final HangoutColors colors;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 30,
      height: 30,
      child: Stack(
        children: [
          Positioned(left: 0, top: 0, child: _dot(colors.accentPrimary, 22)),
          Positioned(
            right: 0,
            bottom: 0,
            child: _dot(colors.bgSurfaceHighlight, 16),
          ),
        ],
      ),
    );
  }

  Widget _dot(Color color, double size) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}
