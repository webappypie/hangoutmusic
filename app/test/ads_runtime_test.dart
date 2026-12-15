import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hangout_music/core/ads/ads_service.dart';
import 'package:hangout_music/core/persistence/prefs_store.dart';
import 'package:hangout_music/core/services/runtime_config_service.dart';
import 'package:hangout_music/core/state/hangout_providers.dart';
import 'package:hangout_music/features/ads/ad_slots.dart';
import 'package:wap_core_sdk/wap_core_sdk.dart';

WapRuntimeSnapshot _snap({
  Map<String, dynamic> data = const {'appId': 'app_1796034286191'},
  WapKillSwitches kill = const WapKillSwitches(),
}) => WapRuntimeSnapshot(
  bundle: jsonEncode(data),
  signature: 'x',
  killSwitches: kill,
);

void main() {
  group('NativeAdInterleave', () {
    const il = NativeAdInterleave(firstAfter: 4, every: 12, max: 3);

    test('no ads in short lists or when disabled', () {
      expect(il.adCount(0), 0);
      expect(il.adCount(4), 0);
      expect(il.itemCount(50, enabled: false), 50);
    });

    test('first ad after 4 rows, then every 12, capped at 3', () {
      expect(il.adCount(5), 1);
      expect(il.adCount(17), 2);
      expect(il.adCount(500), 3);
      expect(il.itemCount(30, enabled: true), 33); // after rows 4, 16, 28
    });

    test('every content row is shown exactly once, in order', () {
      for (final rows in [0, 3, 5, 16, 17, 40, 200]) {
        final total = il.itemCount(rows, enabled: true);
        final seen = <int>[];
        var ads = 0;
        for (var i = 0; i < total; i++) {
          final s = il.resolve(i, rows, enabled: true);
          s.isAd ? ads++ : seen.add(s.row);
        }
        expect(seen, List.generate(rows, (i) => i), reason: 'rows=$rows');
        expect(ads, il.adCount(rows));
      }
      expect(il.resolve(4, 30, enabled: true).isAd, isTrue);
      expect(il.resolve(3, 30, enabled: true).isAd, isFalse);
    });
  });

  group('RuntimeConfigService kill switches', () {
    test('no published config: nothing is blocked', () {
      final s = RuntimeConfigService(enabled: false);
      expect(s.allows('ads'), isTrue);
      expect(s.pausedStatus, isNull);
    });

    test('global, app and per-service switches win', () {
      final s = RuntimeConfigService(enabled: false);
      s.snapshot.value = _snap(
        kill: const WapKillSwitches(services: {'ads': true}),
      );
      expect(s.allows('ads'), isFalse);
      expect(s.allows('promotion'), isTrue);
      s.snapshot.value = _snap(kill: const WapKillSwitches(global: true));
      expect(s.allows('promotion'), isFalse);
      s.snapshot.value = _snap(kill: const WapKillSwitches(app: true));
      expect(s.allows('notifications'), isFalse);
    });

    test('suspended access and explicit per-service off', () {
      final s = RuntimeConfigService(enabled: false);
      s.snapshot.value = _snap(
        data: {
          'appId': 'a',
          'access': {'status': 'suspended'},
        },
      );
      expect(s.allows('ads'), isFalse);
      s.snapshot.value = _snap(
        data: {
          'appId': 'a',
          'access': {
            'status': 'active',
            'services': {'ads': false},
          },
        },
      );
      expect(s.allows('ads'), isFalse);
      expect(s.allows('promotion'), isTrue);
    });

    test('bundle serviceStatus pauses the app', () {
      final s = RuntimeConfigService(enabled: false);
      s.snapshot.value = _snap(
        data: {
          'appId': 'a',
          'serviceStatus': {'enabled': false, 'title': 'Maintenance'},
        },
      );
      expect(s.pausedStatus?.title, 'Maintenance');
    });
  });

  test('ads stay off by default (tests, no key, not started)', () {
    final c = ProviderContainer(
      overrides: [prefsStoreProvider.overrideWithValue(PrefsStore.memory())],
    );
    addTearDown(c.dispose);
    expect(c.read(adsAllowedProvider), isFalse);
  });
}
