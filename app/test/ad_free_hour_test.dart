import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hangout_music/core/persistence/prefs_store.dart';
import 'package:hangout_music/core/state/hangout_providers.dart';
import 'package:hangout_music/design_system/tokens.dart';
import 'package:hangout_music/features/premium/ad_free_hour.dart';
import 'package:hangout_music/features/premium/unlock_sheet.dart';

import 'support/harness.dart';

Future<ProviderContainer> _pump(
  WidgetTester tester,
  PrefsStore store,
  Widget child,
) async {
  final c = ProviderContainer(overrides: testOverrides(store: store));
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        theme: ThemeData(extensions: const [HangoutColors.dark]),
        home: Scaffold(body: Center(child: child)),
      ),
    ),
  );
  await tester.pump();
  return c;
}

Future<void> _end(WidgetTester tester, ProviderContainer c) async {
  await tester.pumpWidget(const SizedBox());
  c.dispose();
}

void main() {
  testWidgets('pill hidden when no rewarded ad can be offered', (tester) async {
    final c = await _pump(tester, PrefsStore.memory(), const AdFreeHourPill());
    expect(find.byKey(const Key('home_ad_free_pill')), findsNothing);
    expect(find.byKey(const Key('home_ad_free_active')), findsNothing);
    await _end(tester, c);
  });

  testWidgets('during the hour: green countdown, amber in the last 5 min', (
    tester,
  ) async {
    final c = await _pump(tester, PrefsStore.memory(), const AdFreeHourPill());
    c
        .read(appSettingsProvider.notifier)
        .grantTrial(RewardKeys.premiumPass, adFreeHourLength);
    await tester.pump();
    expect(find.byKey(const Key('home_ad_free_active')), findsOneWidget);
    expect(find.byIcon(Icons.verified_user_rounded), findsOneWidget);
    final left = tester.widget<Text>(find.byKey(const Key('home_ad_free_left')));
    expect(left.data, matches(RegExp(r'^(59|60):\d\d$')));
    expect(c.read(appSettingsProvider).premiumAccess, isTrue);
    expect(c.read(appSettingsProvider).adFreeNow, isTrue);
    await _end(tester, c);

    // A pass with only 4 minutes left shows the amber timer.
    final c2 = await _pump(
      tester,
      PrefsStore.memory(),
      const AdFreeHourPill(),
    );
    c2
        .read(appSettingsProvider.notifier)
        .grantTrial(RewardKeys.premiumPass, const Duration(minutes: 4));
    await tester.pump();
    expect(find.byIcon(Icons.timer_outlined), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await _end(tester, c2);
  });

  testWidgets('hidden for Premium owners', (tester) async {
    final store = PrefsStore.memory()
      ..setJson('settings.v1', {'premium': true});
    final c = await _pump(tester, store, const AdFreeHourPill());
    c
        .read(appSettingsProvider.notifier)
        .grantTrial(RewardKeys.premiumPass, adFreeHourLength);
    await tester.pump();
    expect(find.byKey(const Key('home_ad_free_active')), findsNothing);
    await _end(tester, c);
  });

  testWidgets('dialog shows the offer and closes on Cancel', (tester) async {
    final c = await _pump(
      tester,
      PrefsStore.memory(),
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showAdFreeHourDialog(context),
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Get 1 Hour Ad-Free'), findsOneWidget);
    expect(find.text('No ads for 60 minutes'), findsOneWidget);
    expect(find.text('Watch & Get Ad-Free'), findsOneWidget);
    await tester.tap(find.byKey(const Key('ad_free_cancel')));
    await tester.pumpAndSettle();
    expect(find.text('Get 1 Hour Ad-Free'), findsNothing);
    await _end(tester, c);
  });

  testWidgets('locked feature sheet offers Premium first', (tester) async {
    final c = await _pump(
      tester,
      PrefsStore.memory(),
      Builder(
        builder: (context) => TextButton(
          onPressed: () =>
              showUnlockSheet(context, UnlockOffer.theme(HangoutPalette.neon)),
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Unlock Neon theme'), findsOneWidget);
    expect(find.text('Go with Premium'), findsOneWidget);
    await _end(tester, c);
  });
}
