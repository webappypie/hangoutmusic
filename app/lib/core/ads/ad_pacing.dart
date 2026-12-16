import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wap_ads_sdk/wap_ads_sdk.dart';

import '../state/hangout_providers.dart';
import '../state/radio_providers.dart';

/// How often full-screen ads may appear. Defaults are deliberately gentle;
/// WAPCentral can change them per format (`frequency.dailyCap`,
/// `frequency.minIntervalSeconds`) without an app release.
@immutable
class AdLimits {
  const AdLimits({
    this.interstitialsPerDay = 5,
    this.rewardedPerDay = 5,
    this.interstitialGap = const Duration(minutes: 3),
    this.newUserQuietPeriod = const Duration(hours: 24),
    this.sessionQuietPeriod = const Duration(minutes: 2),
  });

  final int interstitialsPerDay;
  final int rewardedPerDay;
  final Duration interstitialGap;

  /// No interstitials during the first day after install.
  final Duration newUserQuietPeriod;

  /// No interstitials in the first minutes after opening the app.
  final Duration sessionQuietPeriod;

  /// Server values win when WAPCentral sets them (the SDK's own defaults,
  /// a 500/day cap and no interval, mean "not configured").
  factory AdLimits.fromConfig(EffectiveAdConfig? config) {
    const d = _qa
        ? AdLimits(
            newUserQuietPeriod: Duration.zero,
            sessionQuietPeriod: Duration.zero,
          )
        : AdLimits();
    final inter = config?.formats[AdFormat.interstitial]?.frequency;
    final reward = config?.formats[AdFormat.rewarded]?.frequency;
    int cap(int? server, int fallback) =>
        (server != null && server > 0 && server < 500) ? server : fallback;
    return AdLimits(
      interstitialsPerDay: cap(inter?.dailyCap, d.interstitialsPerDay),
      rewardedPerDay: cap(reward?.dailyCap, d.rewardedPerDay),
      interstitialGap: (inter?.minIntervalSeconds ?? 0) > 0
          ? Duration(seconds: inter!.minIntervalSeconds)
          : d.interstitialGap,
      newUserQuietPeriod: d.newUserQuietPeriod,
      sessionQuietPeriod: d.sessionQuietPeriod,
    );
  }

  /// Device QA only: `--dart-define=HANGOUT_ADS_QA=true` drops the day-one
  /// and session-start waits so interstitials can be checked at once. Caps
  /// and the gap still apply. Never set in store builds.
  static const _qa = bool.fromEnvironment('HANGOUT_ADS_QA');
}

/// Today's full-screen ad counts, kept on the device.
@immutable
class AdPacingState {
  const AdPacingState({
    required this.day,
    required this.firstOpen,
    required this.sessionStart,
    this.interstitials = 0,
    this.rewarded = 0,
    this.lastInterstitial,
  });

  /// Local date these counts belong to, `yyyy-mm-dd`.
  final String day;
  final DateTime firstOpen;
  final DateTime sessionStart;
  final int interstitials;
  final int rewarded;
  final DateTime? lastInterstitial;

  AdPacingState copyWith({
    String? day,
    int? interstitials,
    int? rewarded,
    DateTime? lastInterstitial,
  }) => AdPacingState(
    day: day ?? this.day,
    firstOpen: firstOpen,
    sessionStart: sessionStart,
    interstitials: interstitials ?? this.interstitials,
    rewarded: rewarded ?? this.rewarded,
    lastInterstitial: lastInterstitial ?? this.lastInterstitial,
  );
}

String _dayKey(DateTime t) =>
    '${t.year}-${t.month.toString().padLeft(2, '0')}-'
    '${t.day.toString().padLeft(2, '0')}';

/// Decides whether an interstitial or a rewarded ad may show now.
class AdPacingNotifier extends Notifier<AdPacingState> {
  static const _key = 'ads.pacing.v1';

  DateTime _now() => ref.read(clockProvider)();

  @override
  AdPacingState build() {
    final now = _now();
    final json = ref.read(prefsStoreProvider).getJson(_key);
    final map = json is Map ? json : const {};
    final firstOpen = DateTime.tryParse('${map['firstOpen']}') ?? now;
    final sameDay = map['day'] == _dayKey(now);
    final s = AdPacingState(
      day: _dayKey(now),
      firstOpen: firstOpen,
      sessionStart: now,
      interstitials: sameDay ? (map['interstitials'] as int? ?? 0) : 0,
      rewarded: sameDay ? (map['rewarded'] as int? ?? 0) : 0,
      lastInterstitial: DateTime.tryParse('${map['lastInterstitial']}'),
    );
    if (map['firstOpen'] == null) _persist(s);
    return s;
  }

  void _persist(AdPacingState s) => ref.read(prefsStoreProvider).setJson(_key, {
    'day': s.day,
    'firstOpen': s.firstOpen.toIso8601String(),
    'interstitials': s.interstitials,
    'rewarded': s.rewarded,
    if (s.lastInterstitial != null)
      'lastInterstitial': s.lastInterstitial!.toIso8601String(),
  });

  /// Counts roll over at local midnight.
  AdPacingState _today() {
    final key = _dayKey(_now());
    if (state.day != key) {
      state = AdPacingState(
        day: key,
        firstOpen: state.firstOpen,
        sessionStart: state.sessionStart,
        lastInterstitial: state.lastInterstitial,
      );
      _persist(state);
    }
    return state;
  }

  /// Every rule for a "natural break" interstitial except "ads allowed"
  /// and "nothing playing", which the caller checks.
  bool canShowInterstitial(AdLimits limits) {
    final s = _today();
    final now = _now();
    if (now.difference(s.firstOpen) < limits.newUserQuietPeriod) return false;
    if (now.difference(s.sessionStart) < limits.sessionQuietPeriod) {
      return false;
    }
    if (s.interstitials >= limits.interstitialsPerDay) return false;
    final last = s.lastInterstitial;
    if (last != null && now.difference(last) < limits.interstitialGap) {
      return false;
    }
    return true;
  }

  bool canShowRewarded(AdLimits limits) =>
      _today().rewarded < limits.rewardedPerDay;

  int rewardedLeft(AdLimits limits) =>
      (limits.rewardedPerDay - _today().rewarded).clamp(0, 99);

  void recordInterstitial() {
    state = _today().copyWith(
      interstitials: state.interstitials + 1,
      lastInterstitial: _now(),
    );
    _persist(state);
  }

  void recordRewarded() {
    state = _today().copyWith(rewarded: state.rewarded + 1);
    _persist(state);
  }
}

final adPacingProvider = NotifierProvider<AdPacingNotifier, AdPacingState>(
  AdPacingNotifier.new,
);

/// Current limits: WAPCentral's when set, else the gentle defaults.
final adLimitsProvider = Provider<AdLimits>((ref) {
  try {
    return AdLimits.fromConfig(WapAdsCore.instance.config);
  } catch (_) {
    return const AdLimits();
  }
});
