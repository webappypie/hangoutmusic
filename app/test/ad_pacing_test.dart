import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hangout_music/core/ads/ad_pacing.dart';
import 'package:hangout_music/core/models/player_style.dart';
import 'package:hangout_music/core/persistence/prefs_store.dart';
import 'package:hangout_music/core/state/hangout_providers.dart';
import 'package:hangout_music/core/state/radio_providers.dart';
import 'package:hangout_music/design_system/tokens.dart';

void main() {
  late DateTime now;
  late PrefsStore store;

  ProviderContainer make() {
    final c = ProviderContainer(
      overrides: [
        prefsStoreProvider.overrideWithValue(store),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  setUp(() {
    now = DateTime(2026, 12, 16, 10);
    store = PrefsStore.memory();
  });

  group('Interstitial pacing', () {
    const limits = AdLimits();

    test('never on the first day after install', () {
      final c = make();
      final p = c.read(adPacingProvider.notifier);
      now = now.add(const Duration(hours: 23));
      expect(p.canShowInterstitial(limits), isFalse);
    });

    test('not in the first 2 minutes of a session', () {
      make().read(adPacingProvider); // first open: install time recorded
      now = now.add(const Duration(days: 2));
      final c = make(); // a new session two days later
      final p = c.read(adPacingProvider.notifier);
      now = now.add(const Duration(minutes: 1));
      expect(p.canShowInterstitial(limits), isFalse);
      now = now.add(const Duration(minutes: 2));
      expect(p.canShowInterstitial(limits), isTrue);
    });

    test('3-minute gap, 5 a day, new count tomorrow', () {
      make().read(adPacingProvider);
      now = now.add(const Duration(days: 2));
      final c = make();
      final p = c.read(adPacingProvider.notifier);
      now = now.add(const Duration(minutes: 5));
      for (var i = 0; i < 5; i++) {
        expect(p.canShowInterstitial(limits), isTrue, reason: 'ad ${i + 1}');
        p.recordInterstitial();
        now = now.add(const Duration(minutes: 2));
        expect(p.canShowInterstitial(limits), isFalse, reason: 'gap');
        now = now.add(const Duration(minutes: 2));
      }
      expect(p.canShowInterstitial(limits), isFalse, reason: 'daily cap');
      now = DateTime(now.year, now.month, now.day + 1, 9);
      expect(p.canShowInterstitial(limits), isTrue, reason: 'next day');
    });

    test('counts survive an app restart', () {
      make().read(adPacingProvider);
      now = now.add(const Duration(days: 2, minutes: 5));
      make().read(adPacingProvider.notifier).recordInterstitial();
      final again = make();
      expect(again.read(adPacingProvider).interstitials, 1);
    });
  });

  group('Rewarded pacing', () {
    test('at most 5 a day, no first-day wait', () {
      final c = make();
      final p = c.read(adPacingProvider.notifier);
      const limits = AdLimits();
      for (var i = 0; i < 5; i++) {
        expect(p.canShowRewarded(limits), isTrue);
        p.recordRewarded();
      }
      expect(p.canShowRewarded(limits), isFalse);
      expect(p.rewardedLeft(limits), 0);
    });
  });

  test('limits fall back to gentle defaults without WAPCentral values', () {
    final l = AdLimits.fromConfig(null);
    expect(l.interstitialsPerDay, 5);
    expect(l.rewardedPerDay, 5);
    expect(l.interstitialGap, const Duration(minutes: 3));
  });

  group('Rewarded trials', () {
    test('a theme trial unlocks it; it falls back when the trial ends', () {
      final c = make();
      final n = c.read(appSettingsProvider.notifier);
      expect(n.setPalette(HangoutPalette.gold), isFalse);
      n.grantTrial(
        RewardKeys.theme(HangoutPalette.gold),
        const Duration(hours: 24),
      );
      expect(n.setPalette(HangoutPalette.gold), isTrue);
      expect(c.read(appSettingsProvider).effectivePalette, HangoutPalette.gold);

      final ended = c
          .read(appSettingsProvider)
          .copyWith(
            trials: {
              RewardKeys.theme(HangoutPalette.gold): DateTime.now().subtract(
                const Duration(minutes: 1),
              ),
            },
          );
      expect(ended.effectivePalette, HangoutPalette.midnight);
    });

    test('a player trial unlocks only that player', () {
      final c = make();
      final n = c.read(appSettingsProvider.notifier);
      n.grantTrial(
        RewardKeys.player(PlayerStyle.boombox),
        const Duration(hours: 24),
      );
      expect(n.setPlayerStyle(PlayerStyle.boombox), isTrue);
      expect(n.setPlayerStyle(PlayerStyle.turntable), isFalse);
    });

    test('sleep extras and the ad-free hour', () {
      final c = make();
      final n = c.read(appSettingsProvider.notifier);
      expect(c.read(appSettingsProvider).sleepExtras, isFalse);
      n.grantTrial(RewardKeys.sleepExtras, const Duration(hours: 12));
      expect(c.read(appSettingsProvider).sleepExtras, isTrue);
      expect(c.read(appSettingsProvider).adFreeNow, isFalse);
      n.grantTrial(RewardKeys.adFree, const Duration(hours: 1));
      expect(c.read(appSettingsProvider).adFreeNow, isTrue);
    });

    test('a second ad extends a running trial', () {
      final c = make();
      final n = c.read(appSettingsProvider.notifier);
      n.grantTrial(RewardKeys.adFree, const Duration(hours: 1));
      final first = c.read(appSettingsProvider).trials[RewardKeys.adFree]!;
      n.grantTrial(RewardKeys.adFree, const Duration(hours: 1));
      final second = c.read(appSettingsProvider).trials[RewardKeys.adFree]!;
      expect(second.difference(first), const Duration(hours: 1));
    });

    test('export credits: earned, spent once, kept after restart', () {
      final c = make();
      final n = c.read(appSettingsProvider.notifier);
      expect(c.read(appSettingsProvider).losslessExport, isFalse);
      n.grantExportCredit();
      expect(c.read(appSettingsProvider).losslessExport, isTrue);
      expect(make().read(appSettingsProvider).exportCredits, 1);
      n.consumeExportCredit();
      expect(c.read(appSettingsProvider).losslessExport, isFalse);
    });

    test('trials survive an app restart', () {
      make()
          .read(appSettingsProvider.notifier)
          .grantTrial(
            RewardKeys.player(PlayerStyle.cassette),
            const Duration(hours: 24),
          );
      final again = make().read(appSettingsProvider);
      expect(again.canUsePlayer(PlayerStyle.cassette), isTrue);
    });
  });

  group('1-hour Premium pass', () {
    test('unlocks every Premium perk and removes ads', () {
      final c = make();
      final n = c.read(appSettingsProvider.notifier);
      var s = c.read(appSettingsProvider);
      expect(s.premiumAccess, isFalse);
      n.grantTrial(RewardKeys.premiumPass, const Duration(hours: 1));
      s = c.read(appSettingsProvider);
      expect(s.premiumPassActive, isTrue);
      expect(s.premiumAccess, isTrue);
      expect(s.isPremium, isFalse, reason: 'bought Premium stays separate');
      expect(s.canUseTheme(HangoutPalette.neon), isTrue);
      expect(s.canUsePlayer(PlayerStyle.turntable), isTrue);
      expect(s.sleepExtras, isTrue);
      expect(s.losslessExport, isTrue);
      expect(s.adFreeNow, isTrue);
      expect(n.setPalette(HangoutPalette.gold), isTrue);
    });

    test('export credits are not spent during the pass', () {
      final c = make();
      final n = c.read(appSettingsProvider.notifier);
      n.grantExportCredit();
      n.grantTrial(RewardKeys.premiumPass, const Duration(hours: 1));
      n.consumeExportCredit();
      expect(c.read(appSettingsProvider).exportCredits, 1);
    });

    test('when the hour ends everything falls back', () {
      final c = make();
      c.read(appSettingsProvider.notifier)
        ..grantTrial(RewardKeys.premiumPass, const Duration(hours: 1))
        ..setPalette(HangoutPalette.neon);
      final ended = c
          .read(appSettingsProvider)
          .copyWith(
            trials: {
              RewardKeys.premiumPass: DateTime.now().subtract(
                const Duration(seconds: 1),
              ),
            },
          );
      expect(ended.premiumAccess, isFalse);
      expect(ended.adFreeNow, isFalse);
      expect(ended.effectivePalette, HangoutPalette.midnight);
    });
  });
}
