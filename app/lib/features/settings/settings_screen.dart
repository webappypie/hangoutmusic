import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/location/location_context.dart';
import '../../core/models/music_models.dart';
import '../../core/notifications/notification_links.dart';
import '../../core/platform/app_links.dart';
import '../../core/state/hangout_providers.dart';
import '../../core/state/radio_providers.dart';
import '../../design_system/tokens.dart';
import '../premium/premium_banners.dart';
import '../premium/unlock_sheet.dart';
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
                  child: _PalettePicker(selected: settings.effectivePalette),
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
                SwitchListTile(
                  key: const Key('settings_hide_recordings'),
                  secondary: const Icon(Icons.voice_over_off_outlined),
                  title: const Text('Hide voice notes and recordings'),
                  subtitle: const Text(
                    'WhatsApp and WhatsApp Business audio, call and voice recordings. They stay on your phone.',
                  ),
                  value: settings.hideRecordings,
                  onChanged: (v) => ref
                      .read(appSettingsProvider.notifier)
                      .setHideRecordings(v),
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
                SwitchListTile(
                  key: const Key('settings_usage_analytics'),
                  secondary: const Icon(Icons.insights_outlined),
                  title: const Text('Share anonymous usage statistics'),
                  subtitle: const Text(
                    'App opens and screens viewed, via Google Analytics. Never your songs, files or searches.',
                  ),
                  value: settings.usageAnalytics,
                  onChanged: (v) => ref
                      .read(appSettingsProvider.notifier)
                      .setUsageAnalytics(v),
                ),
              ],
            ),

            const _GroupLabel('Support'),
            _Group(
              children: [
                _LinkTile(
                  key: const Key('settings_help'),
                  icon: Icons.support_agent_rounded,
                  title: 'Help & Contact',
                  subtitle: 'Questions, feedback or a problem to report',
                  url: HangoutLinks.help,
                ),
                ListTile(
                  key: const Key('settings_rate'),
                  leading: const Icon(Icons.star_outline_rounded),
                  title: const Text('Rate App'),
                  subtitle: const Text(
                    'Tell others what you think on Google Play',
                  ),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 20),
                  onTap: () async {
                    final ok = await openStoreListing();
                    if (!ok && context.mounted) {
                      _cannotOpen(context, HangoutLinks.playStoreWeb);
                    }
                  },
                ),
                _LinkTile(
                  key: const Key('settings_more_apps'),
                  icon: Icons.apps_rounded,
                  title: 'More Apps',
                  subtitle: 'Other apps from WebAppyPie',
                  url: HangoutLinks.moreApps,
                ),
              ],
            ),

            const _GroupLabel('About'),
            _Group(
              children: [
                ListTile(
                  key: const Key('settings_version'),
                  leading: const Icon(Icons.info_outline_rounded),
                  title: Text(
                    'Hangout ${ref.watch(appVersionProvider).value ?? ''}'
                        .trim(),
                  ),
                  subtitle: const Text(
                    'Music that moves with you · Open-source licences',
                  ),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: 'Hangout',
                    applicationVersion: ref.read(appVersionProvider).value,
                  ),
                ),
                _LinkTile(
                  key: const Key('settings_privacy_policy'),
                  icon: Icons.privacy_tip_outlined,
                  title: 'Privacy Policy',
                  url: HangoutLinks.privacyPolicy,
                ),
                _LinkTile(
                  key: const Key('settings_terms'),
                  icon: Icons.description_outlined,
                  title: 'Terms of Use',
                  url: HangoutLinks.termsOfUse,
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

void _cannotOpen(BuildContext context, String url) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text('Couldn\'t open a browser. Visit $url'),
        action: SnackBarAction(
          label: 'Copy link',
          onPressed: () => Clipboard.setData(ClipboardData(text: url)),
        ),
      ),
    );
}

/// A Settings row that opens a public web page in the user's browser.
class _LinkTile extends StatelessWidget {
  const _LinkTile({
    super.key,
    required this.icon,
    required this.title,
    required this.url,
    this.subtitle,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final String url;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: const Icon(Icons.open_in_new_rounded, size: 20),
      onTap: () async {
        final ok = await openLink(context, url);
        if (!ok && context.mounted) _cannotOpen(context, url);
      },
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
    final settings = ref.watch(appSettingsProvider);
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
                label:
                    '${p.label} palette, ${p.description}'
                    '${settings.canUseTheme(p) ? '' : ', Premium'}',
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(HangoutRadii.md),
                  onTap: () {
                    if (!ref.read(appSettingsProvider.notifier).setPalette(p)) {
                      showUnlockSheet(context, UnlockOffer.theme(p));
                    }
                  },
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
                          )
                        else if (!settings.canUseTheme(p))
                          Icon(
                            Icons.lock_rounded,
                            size: 16,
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
