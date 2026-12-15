import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hangout_music/app/hangout_app.dart';
import 'package:hangout_music/core/models/music_models.dart';
import 'package:hangout_music/core/notifications/notification_center.dart';
import 'package:hangout_music/core/notifications/notification_links.dart';
import 'package:hangout_music/core/notifications/notification_models.dart';
import 'package:hangout_music/core/persistence/prefs_store.dart';
import 'package:hangout_music/core/promotions/promotion_service.dart';
import 'package:hangout_music/core/services/billing_gateway.dart';
import 'package:hangout_music/core/services/wapcentral_client.dart';
import 'package:hangout_music/core/state/hangout_providers.dart';
import 'package:hangout_music/core/studio/studio_bridge.dart';
import 'package:hangout_music/design_system/tokens.dart';
import 'package:hangout_music/features/promotions/promotion_card.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wap_promo_sdk/wap_promo_sdk.dart';

import 'support/harness.dart';

/// The live WAPCentral feed shape (`data.items`, `read`, markdown body).
Map<String, Object?> feed(List<Map<String, Object?>> items) => {
  'success': true,
  'data': {'items': items, 'unreadCount': items.length},
};

Map<String, Object?> item(
  String id, {
  bool read = false,
  String category = 'SYSTEM',
  String? link,
}) => {
  'id': id,
  'title': 'Title $id',
  'message': 'Hello **there**',
  'category': category,
  'read': read,
  'createdAt': '2026-11-23T14:07:23.888Z',
  'deepLink': ?link,
};

class FakeWap {
  FakeWap(this.body);
  Map<String, Object?>? body;
  final requests = <http.Request>[];

  WapCentralClient client() => WapCentralClient(
    appKey: 'test_key',
    httpClient: MockClient((req) async {
      requests.add(req);
      if (req.method == 'GET' && req.url.path.endsWith('/notifications')) {
        final b = body;
        return b == null
            ? http.Response('down', 503)
            : http.Response(jsonEncode(b), 200);
      }
      return http.Response('{"success":true}', 200);
    }),
  );
}

ProviderContainer container(FakeWap wap, {PrefsStore? store}) {
  final c = ProviderContainer(
    overrides: testOverrides(store: store, wapClient: wap.client()),
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  group('WapCentralClient', () {
    test(
      'sends identity headers, parses data.items, null when offline',
      () async {
        final wap = FakeWap(feed([item('a')]));
        final c = wap.client();
        final list = await c.fetchNotifications('hg_1');
        expect(list, hasLength(1));
        final req = wap.requests.single;
        expect(req.headers['X-App-Id'], WapCentralConfig.appId);
        expect(req.headers['X-App-Key'], 'test_key');
        expect(req.url.queryParameters['deviceId'], 'hg_1');
        wap.body = null;
        expect(await c.fetchNotifications('hg_1'), isNull);
      },
    );

    test('without a key nothing is requested', () async {
      var calls = 0;
      final c = WapCentralClient(
        appKey: '',
        httpClient: MockClient((_) async {
          calls++;
          return http.Response('{}', 200);
        }),
      );
      expect(await c.fetchNotifications('x'), isNull);
      expect(await c.markAllNotificationsRead('x'), isFalse);
      expect(calls, 0);
    });

    test('service status fails open on bad data and honours disabled', () async {
      Future<ServiceStatusData> status(String body, [int code = 200]) =>
          WapCentralClient(
            httpClient: MockClient((_) async => http.Response(body, code)),
          ).checkServiceStatus();
      expect((await status('nope')).enabled, isTrue);
      expect((await status('{}', 500)).enabled, isTrue);
      // The live payload sends updatedAt as an object; it must not break parsing.
      expect(
        (await status(
          '{"success":true,"data":{"enabled":true,"updatedAt":{"_seconds":1}}}',
        )).enabled,
        isTrue,
      );
      final off = await status(
        '{"success":true,"data":{"enabled":false,"title":"Paused","message":"Back soon"}}',
      );
      expect(off.enabled, isFalse);
      expect(off.title, 'Paused');
    });
  });

  group('Notification Center', () {
    test('maps WAPCentral items and categories', () {
      final n = HangoutNotification.fromWap({
        ...item('p1', category: 'PROMOTION'),
        'imageUrl': 'http://insecure.example/img.png',
      })!;
      expect(n.id, 'wap_p1');
      expect(n.kind, NotificationKind.offer);
      expect(n.imageUrl, isNull, reason: 'only https images are kept');
      expect(HangoutNotification.fromWap({'id': ''}), isNull);
      expect(
        NotificationKind.fromWap(category: 'FEATURE'),
        NotificationKind.update,
      );
      expect(
        NotificationKind.fromWap(category: 'MAINTENANCE'),
        NotificationKind.important,
      );
    });

    test(
      'sync merges, keeps local read state and mirrors it to WAPCentral',
      () async {
        final wap = FakeWap(feed([item('a'), item('b', read: true)]));
        final store = PrefsStore.memory();
        final c = container(wap, store: store);
        final center = c.read(notificationCenterProvider.notifier);
        await center.sync();
        expect(c.read(notificationCenterProvider).items, hasLength(2));
        expect(c.read(unreadNotificationCountProvider), 1);

        center.markRead('wap_a');
        await Future<void>.delayed(Duration.zero);
        expect(c.read(unreadNotificationCountProvider), 0);
        expect(
          wap.requests.any((r) => r.url.path.endsWith('/notifications/a/read')),
          isTrue,
        );

        // Server still says unread: stays read locally and is re-sent.
        wap.requests.clear();
        await center.sync();
        await Future<void>.delayed(Duration.zero);
        expect(c.read(unreadNotificationCountProvider), 0);
        expect(
          wap.requests.any((r) => r.url.path.endsWith('/notifications/a/read')),
          isTrue,
        );

        // Persisted across restarts.
        final c2 = container(FakeWap(null), store: store);
        expect(c2.read(notificationCenterProvider).items, hasLength(2));
      },
    );

    test(
      'deleted notifications never come back from the feed; undo restores',
      () async {
        final wap = FakeWap(feed([item('a'), item('b')]));
        final c = container(wap);
        final center = c.read(notificationCenterProvider.notifier);
        await center.sync();
        final a = center.byId('wap_a')!;
        center.delete('wap_a');
        await center.sync();
        expect(center.byId('wap_a'), isNull);
        center.restore(a);
        expect(center.byId('wap_a'), isNotNull);
        center.clearAll();
        await center.sync();
        expect(c.read(notificationCenterProvider).items, isEmpty);
      },
    );

    test('offline sync keeps what is there and flags the failure', () async {
      final wap = FakeWap(feed([item('a')]));
      final c = container(wap);
      await c.read(notificationCenterProvider.notifier).sync();
      wap.body = null;
      await c.read(notificationCenterProvider.notifier).sync();
      expect(c.read(notificationCenterProvider).items, hasLength(1));
      expect(c.read(notificationCenterProvider).lastSyncFailed, isTrue);
    });

    test('push payloads appear at once without duplicates', () async {
      final c = container(FakeWap(feed([])));
      final center = c.read(notificationCenterProvider.notifier);
      center.addFromPush({'notificationId': 'z'}, title: 'Hi', body: 'There');
      center.addFromPush({'notificationId': 'z'}, title: 'Hi', body: 'There');
      expect(c.read(notificationCenterProvider).items.single.id, 'wap_z');
    });

    test('filters', () {
      final offer = HangoutNotification.fromWap(
        item('o', category: 'PROMOTION'),
      )!;
      final news = HangoutNotification.fromWap(item('n', read: true))!;
      expect(NotificationFilter.offers.matches(offer), isTrue);
      expect(NotificationFilter.updates.matches(offer), isFalse);
      expect(NotificationFilter.unread.matches(news), isFalse);
    });

    test('links: https and known routes only', () {
      expect(
        isOpenableLink('https://play.google.com/store/apps/details?id=x'),
        isTrue,
      );
      expect(isOpenableLink('hangout://studio'), isTrue);
      expect(isOpenableLink('/premium'), isTrue);
      expect(isOpenableLink('http://insecure.example'), isFalse);
      expect(isOpenableLink('javascript:alert(1)'), isFalse);
      expect(isOpenableLink('hangout://admin'), isFalse);
    });

    test('relative times', () {
      final now = DateTime(2026, 12, 2, 12);
      expect(relativeTime(now, now: now), 'Just now');
      expect(
        relativeTime(now.subtract(const Duration(minutes: 5)), now: now),
        '5m ago',
      );
      expect(relativeTime(DateTime(2026, 12, 1, 9), now: now), 'Yesterday');
      expect(relativeTime(DateTime(2026, 10, 3), now: now), '3 Oct');
    });
  });

  group('Promotions', () {
    PromoPayload payload({bool enabled = true}) => PromoPayload.fromJson({
      'schemaVersion': 1,
      'enabled': enabled,
      'campaignId': 'camp_01',
      'title': 'Unlock Scientific Functions',
      'description': 'Upgrade to Pie Calc Pro',
      'ctaText': 'Get 50% Off',
      'storeUrl':
          'https://play.google.com/store/apps/details?id=com.webappypie.calc',
      'sponsorLabel': 'Sponsored',
      'cacheTtlSeconds': 21600,
      'signature': 'x',
    });

    ProviderContainer withPromo(PromotionService s, {bool premium = false}) {
      final store = PrefsStore.memory();
      if (premium) {
        store.setJson('settings.v1', {
          'premium': true,
          'onboardingComplete': true,
        });
      }
      final c = ProviderContainer(
        overrides: [
          ...testOverrides(store: store),
          promotionServiceProvider.overrideWithValue(s),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('shown only while WAPCentral has an enabled campaign', () {
      final s = PromotionService(enabled: false);
      final c = withPromo(s);
      expect(c.read(activePromotionProvider), isNull);
      s.current.value = payload();
      expect(c.read(activePromotionProvider)?.campaignId, 'camp_01');
      s.current.value = payload(enabled: false);
      expect(c.read(activePromotionProvider), isNull);
      s.current.value = null; // offline / failure
      expect(c.read(activePromotionProvider), isNull);
    });

    test('sponsored promotions show to Premium users too', () {
      final s = PromotionService(enabled: false)..current.value = payload();
      expect(
        withPromo(s, premium: true).read(activePromotionProvider)?.campaignId,
        'camp_01',
      );
    });

    testWidgets('card shows the sponsor label, title and CTA', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [HangoutColors.dark]),
          home: Scaffold(
            body: PromotionCard(promo: payload(), onOpen: (_) {}),
          ),
        ),
      );
      expect(find.text('Sponsored'), findsOneWidget);
      expect(find.text('Unlock Scientific Functions'), findsOneWidget);
      expect(find.text('Get 50% Off'), findsOneWidget);
    });
  });

  group('Premium', () {
    test('entitlement persists and Play revocation removes it', () async {
      final store = PrefsStore.memory();
      final gateway = _ScriptedGateway(PremiumPurchaseState.purchased);
      final c = ProviderContainer(
        overrides: [
          ...testOverrides(store: store),
          billingGatewayProvider.overrideWithValue(gateway),
        ],
      );
      addTearDown(c.dispose);
      await c.read(appSettingsProvider.notifier).purchasePremium();
      expect(c.read(appSettingsProvider).isPremium, isTrue);

      // Next launch: cached as Premium; Play offline keeps it.
      gateway.entitlement = PremiumPurchaseState.unavailable;
      final c2 = ProviderContainer(
        overrides: [
          ...testOverrides(store: store),
          billingGatewayProvider.overrideWithValue(gateway),
        ],
      );
      addTearDown(c2.dispose);
      expect(c2.read(appSettingsProvider).isPremium, isTrue);
      await c2.read(appSettingsProvider.notifier).refreshEntitlement();
      expect(c2.read(appSettingsProvider).isPremium, isTrue);

      // Refunded: Play says not owned.
      gateway.entitlement = PremiumPurchaseState.notPurchased;
      await c2.read(appSettingsProvider.notifier).refreshEntitlement();
      expect(c2.read(appSettingsProvider).isPremium, isFalse);
    });
  });

  group('Studio requests', () {
    test('cut = two segments of the same source with a short crossfade', () {
      const r = RenderRequest(
        name: 'x',
        segments: [
          StudioSegment(uri: 'content://a', end: Duration(seconds: 10)),
          StudioSegment(uri: 'content://a', start: Duration(seconds: 20)),
        ],
        crossfade: Duration(milliseconds: 40),
        format: StudioFormat.wav,
        bitrateKbps: 256,
      );
      final m = r.toMap('job');
      final segs = m['segments']! as List;
      expect((segs[0] as Map)['endMs'], 10000);
      expect((segs[0] as Map)['startMs'], 0);
      expect((segs[1] as Map)['endMs'], -1, reason: 'to the end');
      expect(m['crossfadeMs'], 40);
      expect(m['format'], 'wav');
      expect(m['bitrate'], 256000);
    });
  });

  group('Screens', () {
    testWidgets('animated splash shows the brand, then reveals the app', (
      tester,
    ) async {
      final c = ProviderContainer(
        overrides: testOverrides(store: onboardedStore()),
      );
      addTearDown(c.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: const HangoutApp(showSplash: true),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1500));
      expect(find.text('Hangout'), findsOneWidget);
      expect(find.text('MUSIC THAT MOVES WITH YOU'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('MUSIC THAT MOVES WITH YOU'), findsNothing);
      expect(find.byKey(const Key('home_settings')), findsOneWidget);
    });

    testWidgets('bell shows unread count and opens the Notification Center', (
      tester,
    ) async {
      final store = onboardedStore();
      store.setJson('notifications.v1', [
        HangoutNotification.fromWap(item('a'))!.toJson(),
        HangoutNotification.fromWap(item('b', category: 'PROMOTION'))!.toJson(),
      ]);
      final c = ProviderContainer(overrides: testOverrides(store: store));
      addTearDown(c.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: c, child: const HangoutApp()),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Notifications, 2 unread'), findsOneWidget);
      await tester.tap(find.byKey(const Key('home_notifications')));
      await tester.pumpAndSettle();
      expect(find.text('Title a'), findsOneWidget);
      await tester.tap(find.text('Offers'));
      await tester.pumpAndSettle();
      expect(find.text('Title a'), findsNothing);
      expect(find.text('Title b'), findsOneWidget);
      await tester.tap(find.text('Title b'));
      await tester.pumpAndSettle();
      expect(find.text('Notification'), findsOneWidget);
      expect(c.read(unreadNotificationCountProvider), 1);
    });

    testWidgets('Home has the Premium banner; Studio tab lists tools', (
      tester,
    ) async {
      final c = ProviderContainer(
        overrides: testOverrides(store: onboardedStore()),
      );
      addTearDown(c.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: c, child: const HangoutApp()),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('home_premium_banner')),
        400,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.byKey(const Key('home_premium_banner')), findsOneWidget);
      await tester.tap(find.text('Studio'));
      await tester.pumpAndSettle();
      for (final label in [
        'Trim',
        'Cut out',
        'Split',
        'Merge',
        'Mix',
        'Fade & volume',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.byKey(const Key('studio_sound_eq')), findsOneWidget);
    });

    testWidgets('trim editor loads a waveform and offers export', (
      tester,
    ) async {
      final c = ProviderContainer(
        overrides: testOverrides(store: onboardedStore()),
      );
      addTearDown(c.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: c, child: const HangoutApp()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Studio'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('studio_tool_trim')));
      await tester.pumpAndSettle();
      // Source picker opens first; the fake library is empty → file browser offered.
      expect(find.text('Browse audio files'), findsOneWidget);
    });
  });
}

class _ScriptedGateway implements BillingGateway {
  _ScriptedGateway(this.entitlement);
  PremiumPurchaseState entitlement;

  @override
  Stream<PremiumPurchaseState> get updates => const Stream.empty();
  @override
  Future<String?> lifetimePrice() async => '₹299.00';
  @override
  Future<PremiumPurchaseState> purchaseLifetime() async =>
      PremiumPurchaseState.purchased;
  @override
  Future<PremiumPurchaseState> queryEntitlement() async => entitlement;
  @override
  Future<PremiumPurchaseState> restorePurchases() async => entitlement;
}
