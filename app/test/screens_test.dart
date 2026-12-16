import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hangout_music/app/hangout_app.dart';
import 'package:hangout_music/core/models/music_models.dart';
import 'package:hangout_music/core/persistence/prefs_store.dart';
import 'package:hangout_music/core/radio/radio_models.dart';
import 'package:hangout_music/core/state/hangout_providers.dart';
import 'package:hangout_music/design_system/components/hangout_mini_player.dart';

import 'support/harness.dart';

Finder get mainScroll => find
    .byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    )
    .first;

FakeRadioSource liveSource() => FakeRadioSource((q) {
  if (q.state == 'Maharashtra') {
    return [
      for (var i = 0; i < 6; i++)
        station(
          i,
          name: 'Mumbai FM $i',
          state: 'Maharashtra',
          languages: const ['marathi'],
        ),
    ];
  }
  if (q.countryCode == null) {
    return [
      for (var i = 20; i < 28; i++)
        station(
          i,
          name: 'World $i',
          countryCode: 'GB',
          country: 'United Kingdom',
          tags: const ['jazz'],
        ),
    ];
  }
  return [
    for (var i = 40; i < 48; i++)
      station(i, name: 'India $i', tags: const ['pop', 'synthwave']),
  ];
});

Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  PrefsStore? store,
  FakeRadioSource? source,
  Size size = const Size(412, 915),
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final container = ProviderContainer(
    overrides: testOverrides(
      store: store ?? onboardedStore(region: 'Maharashtra'),
      source: source ?? liveSource(),
    ),
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: const HangoutApp(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

void main() {
  // A tap that would miss its target is a test bug, not a pass.
  setUpAll(() => WidgetController.hitTestWarningShouldBeFatal = true);

  testWidgets('first run shows onboarding; radio-only path reaches Home', (
    tester,
  ) async {
    await pumpApp(tester, store: PrefsStore.memory());
    expect(find.text('Music that moves with you.'), findsOneWidget);
    await tester.tap(find.text('Start with radio only'));
    await tester.pumpAndSettle();
    expect(find.text('Good evening'), findsOneWidget);
  });

  testWidgets('Home shows context, honest regional radio and modes', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('Good evening'), findsOneWidget);
    expect(find.textContaining('Maharashtra, IN'), findsWidgets);
    // 21:30 on a Monday → Night Drive, with the reason shown.
    expect(find.text('Night Drive'), findsWidgets);
    expect(find.text("Suggested because it's 9:30 pm"), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('On air in Maharashtra'),
      300,
      scrollable: mainScroll,
    );
    expect(find.text('On air in Maharashtra'), findsOneWidget);
    expect(find.text('Mumbai FM 0'), findsWidgets);
  });

  testWidgets('selecting a mode changes the radio section', (tester) async {
    await pumpApp(tester);
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Focus'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Focus'));
    await tester.pumpAndSettle();
    expect(find.text('Focus radio'), findsOneWidget);
  });

  testWidgets('offline: Home and Radio degrade gracefully, nothing crashes', (
    tester,
  ) async {
    final offline = FakeRadioSource(
      (_) => throw const RadioUnavailableException('offline'),
    );
    offline.failCountries = true;
    await pumpApp(tester, source: offline);
    expect(tester.takeException(), isNull);
    // The station lookup retries before it reports the error; let the
    // retries run out in fake time.
    final notice = find.textContaining('Radio needs a connection');
    for (var i = 0; i < 60 && notice.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle();
    expect(find.textContaining('Radio needs a connection'), findsOneWidget);
    await tester.tap(_navTab('Radio'));
    await tester.pumpAndSettle();
    expect(find.text("Can't reach the station directory"), findsOneWidget);
  });

  testWidgets('first station play asks about data use, then plays', (
    tester,
  ) async {
    final container = await pumpApp(tester);
    await tester.scrollUntilVisible(
      find.text('On air in Maharashtra'),
      300,
      scrollable: mainScroll,
    );
    final card = find.text('Mumbai FM 0').first;
    await tester.ensureVisible(card);
    await tester.pumpAndSettle();
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(find.text('Internet radio uses data'), findsOneWidget);
    await tester.tap(find.text('Start listening'));
    await tester.pumpAndSettle();
    expect(container.read(playerProvider).station?.name, 'Mumbai FM 0');
    final mini = find.descendant(
      of: find.byType(HangoutMiniPlayer),
      matching: find.text('Mumbai FM 0'),
    );
    expect(mini, findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(HangoutMiniPlayer),
        matching: find.text('LIVE'),
      ),
      findsOneWidget,
    );

    // Full-screen radio player (no seek bar for live streams).
    await tester.tap(mini);
    await tester.pumpAndSettle();
    expect(find.text('INTERNET RADIO'), findsOneWidget);
    expect(find.byType(Slider), findsNothing);
  });

  testWidgets('Radio tab: local list, saved and recent empty states, search', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(_navTab('Radio'));
    await tester.pumpAndSettle();
    expect(find.text('On air in Maharashtra'), findsOneWidget);
    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();
    expect(find.text('No saved stations yet'), findsOneWidget);
    await tester.tap(find.text('Recent'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing played yet'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilterChip, 'Worldwide'));
    await tester.pumpAndSettle();
    expect(find.text('World 20'), findsOneWidget);
  });

  testWidgets(
    'Settings (header gear): palettes, radio and privacy; no QA toggles',
    (tester) async {
      final container = await pumpApp(tester);
      await tester.tap(find.byKey(const Key('home_settings')));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsOneWidget);
      expect(find.byKey(const Key('settings_premium_card')), findsOneWidget);
      expect(find.textContaining('Unlimited custom equalizer'), findsNothing);
      expect(find.text('Aurora'), findsOneWidget);
      expect(find.textContaining('Simulate'), findsNothing);
      expect(find.textContaining('State Preview'), findsNothing);
      await tester.tap(find.text('Aurora'));
      await tester.pumpAndSettle();
      expect(container.read(appSettingsProvider).palette.name, 'aurora');
      // Ember is Premium: a free user gets the unlock choice.
      await tester.tap(find.text('Ember'));
      await tester.pumpAndSettle();
      expect(container.read(appSettingsProvider).palette.name, 'aurora');
      expect(find.text('Unlock Ember theme'), findsOneWidget);
      expect(find.byKey(const Key('unlock_premium')), findsOneWidget);
      await tester.tap(find.byKey(const Key('unlock_premium')));
      await tester.pumpAndSettle();
      expect(find.text('Go Premium'), findsOneWidget);
    },
  );

  testWidgets('Settings: support and legal links; no Credits or data blurb', (
    tester,
  ) async {
    final opened = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('com.webappypie.hangoutmusic/app'),
      (call) async {
        opened.add(call);
        if (call.method == 'appVersion') {
          return {'versionName': '4.0.1', 'versionCode': 41};
        }
        return true;
      },
    );
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('home_settings')));
    await tester.pumpAndSettle();

    expect(find.text('What leaves your phone'), findsNothing);
    expect(find.text('Credits'), findsNothing);

    Future<void> tapRow(String key) async {
      await tester.scrollUntilVisible(
        find.byKey(Key(key)),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    await tapRow('settings_help');
    await tapRow('settings_rate');
    await tapRow('settings_more_apps');
    await tapRow('settings_privacy_policy');
    await tapRow('settings_terms');
    expect(find.text('Hangout 4.0.1 (41)'), findsOneWidget);

    final urls = [
      for (final c in opened)
        if (c.method == 'openUrl') (c.arguments as Map)['url'],
    ];
    expect(urls, [
      'https://webappypie.com/support?platform=android&type=mobile-app&application=hangoutmusic',
      'https://webappypie.com/apps-products',
      'https://webappypie.com/apps-products/hangoutmusic/privacy-policy',
      'https://webappypie.com/apps-products/hangoutmusic/terms-conditions',
    ]);
    expect(opened.where((c) => c.method == 'openStoreListing'), hasLength(1));
  });

  testWidgets('Library states use real actions, not fake state flips', (
    tester,
  ) async {
    final container = await pumpApp(tester);
    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    expect(find.text('Play music saved on this phone'), findsOneWidget);
    container
        .read(appSettingsProvider.notifier)
        .setLibraryLoadState(LibraryLoadState.loading);
    await tester.pump();
    expect(find.text('Scanning your audio library...'), findsOneWidget);
    container
        .read(appSettingsProvider.notifier)
        .setPermissionState(MediaPermissionState.denied);
    await tester.pump();
    expect(find.text('Allow access'), findsOneWidget);
  });

  for (final scale in [1.4, 2.0]) {
    testWidgets(
      'large text ${scale}x on a 360x740 phone renders without overflow',
      (tester) async {
        await pumpApp(tester, size: const Size(360, 740), textScale: scale);
        expect(tester.takeException(), isNull);
        await tester.tap(_navTab('Radio'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Studio'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Home'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('home_settings')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }
}

/// The bottom navigation tab with [label] (Home also has a "Radio" button).
Finder _navTab(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));
