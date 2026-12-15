import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hangout_music/core/models/music_models.dart';
import 'package:hangout_music/core/services/billing_gateway.dart';
import 'package:hangout_music/core/services/wapcentral_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('WapCentralClient', () {
    test('fails open when network throws or returns 500', () async {
      final client = WapCentralClient(
        httpClient: MockClient((_) async => http.Response('error', 500)),
      );
      final status = await client.checkServiceStatus();
      expect(status.enabled, isTrue);

      final throwingClient = WapCentralClient(
        httpClient: MockClient((_) async => throw Exception('No internet')),
      );
      final offlineStatus = await throwingClient.checkServiceStatus();
      expect(offlineStatus.enabled, isTrue);
    });

    test('parses remote service-status disabled response accurately', () async {
      final client = WapCentralClient(
        httpClient: MockClient((req) async {
          expect(req.headers['X-App-Id'], 'app_1796034286191');
          return http.Response(
            jsonEncode({
              'success': true,
              'appId': 'app_1796034286191',
              'service': 'service_control',
              'data': {
                'enabled': false,
                'title': 'Maintenance',
                'message': 'Back shortly.',
                'buttonText': 'Status',
                'destinationUrl': 'https://webappypie.com',
              },
            }),
            200,
          );
        }),
      );

      final status = await client.checkServiceStatus();
      expect(status.enabled, isFalse);
      expect(status.title, 'Maintenance');
      expect(status.buttonText, 'Status');
    });
  });

  group('LocalDevBillingGateway', () {
    test('purchases and restores lifetime entitlement', () async {
      final gateway = LocalDevBillingGateway();
      expect(
        await gateway.queryEntitlement(),
        PremiumPurchaseState.notPurchased,
      );
      expect(await gateway.purchaseLifetime(), PremiumPurchaseState.purchased);
      expect(await gateway.restorePurchases(), PremiumPurchaseState.purchased);
    });
  });
}
