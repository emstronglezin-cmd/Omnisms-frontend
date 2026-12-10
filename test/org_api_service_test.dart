import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:omnisms/models/organizations/org_api_models.dart';
import 'package:omnisms/services/org_api_service.dart';

Map<String, dynamic> organization() => {
  'id': 'org-1',
  'name': 'École',
  'type': 'school',
  'ownerUid': 'user-1',
  'createdAt': '2026-01-01T00:00:00Z',
  'plan': 'free',
  'settings': {'timezone': 'Africa/Ouagadougou'},
};

void main() {
  test('pagination et authentification suivent le contrat', () async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/orgs');
      expect(request.url.queryParameters, {'limit': '10', 'cursor': 'a+b/='});
      expect(request.headers['Authorization'], 'Bearer test-token');
      return http.Response(
        jsonEncode({
          'items': [organization()],
          'nextCursor': null,
        }),
        200,
      );
    });
    final api = OrgApiService(client: client, token: () async => 'test-token');
    final page = await api.listOrganizations(limit: 10, cursor: 'a+b/=');
    expect(page.items.single.name, 'École');
    expect(page.items.single.settings.timezone, 'Africa/Ouagadougou');
    expect(page.nextCursor, isNull);
    client.close();
  });

  test('une route 404 ne devient jamais une liste vide', () async {
    var requests = 0;
    final client = MockClient((_) async {
      requests++;
      return http.Response('{"code":"NOT_FOUND"}', 404);
    });
    final api = OrgApiService(client: client, token: () async => 'test-token');
    await expectLater(
      api.listOrganizations(),
      throwsA(
        isA<OrgApiException>().having((e) => e.statusCode, 'status', 404),
      ),
    );
    expect(requests, 1);
    client.close();
  });

  test('lecture relancée une fois après 503, jamais après 403', () async {
    var requests = 0;
    final client = MockClient((request) async {
      requests++;
      return requests == 1
          ? http.Response('', 503)
          : http.Response(jsonEncode(organization()), 200);
    });
    final api = OrgApiService(client: client, token: () async => 'test-token');
    expect((await api.getOrganization('org-1')).id, 'org-1');
    expect(requests, 2);
    client.close();

    var refusals = 0;
    final denied = MockClient((_) async {
      refusals++;
      return http.Response('', 403);
    });
    await expectLater(
      OrgApiService(
        client: denied,
        token: () async => 'token',
      ).getOrganization('org-1'),
      throwsA(
        isA<OrgApiException>().having((e) => e.statusCode, 'status', 403),
      ),
    );
    expect(refusals, 1);
    denied.close();
  });

  test('sans session ni identifiant sûr : aucun appel réseau', () async {
    var requests = 0;
    final client = MockClient((_) async {
      requests++;
      return http.Response('', 500);
    });
    final api = OrgApiService(client: client, token: () async => null);
    await expectLater(api.listOrganizations(), throwsA(isA<OrgApiException>()));
    await expectLater(api.getOrganization('../x'), throwsArgumentError);
    expect(requests, 0);
    client.close();
  });

  test('un champ obligatoire nullable doit être présent', () {
    expect(
      () => OrganizationPage.fromJson({'items': []}),
      throwsFormatException,
    );
    expect(
      OrganizationPage.fromJson({'items': [], 'nextCursor': null}).items,
      isEmpty,
    );
  });

  test('montants et nombre de segments suivent les valeurs du contrat', () {
    final estimate = CampaignEstimate.fromJson({
      'uniqueRecipients': 2,
      'optedOut': 1,
      'segmentDistribution': [
        {'encoding': 'GSM7', 'segments': 2, 'recipients': 2},
      ],
      'worstCaseCredits': 4,
      'probableCredits': 3,
    });
    expect(estimate.segmentDistribution.single.segments, 2);
    expect(estimate.worstCaseCredits, 4);
    final balance = CreditBalance.fromJson({
      'balance': 10,
      'reserved': 4,
      'history': [],
      'nextCursor': null,
    });
    expect(balance.reserved, 4);
  });
}
