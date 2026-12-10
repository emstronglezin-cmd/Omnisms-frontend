import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:omnisms/services/org_api_service.dart';

void main() {
  test('lectures paginées, données isolées et filtres du contrat', () async {
    final urls = <Uri>[];
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      urls.add(request.url);
      final path = request.url.path;
      if (path.endsWith('/credits')) {
        return http.Response(
          jsonEncode({
            'balance': 10,
            'reserved': 2,
            'history': [],
            'nextCursor': null,
          }),
          200,
        );
      }
      if (path.endsWith('/stats')) {
        return http.Response(
          jsonEncode({
            'from': '2026-01-01T00:00:00Z',
            'to': '2026-02-01T00:00:00Z',
            'campaignsSent': 1,
            'sentApp': 1,
            'sentSms': 1,
            'delivered': 1,
            'deliveryRate': 0.5,
            'creditsConsumed': 1,
            'topLists': [],
          }),
          200,
        );
      }
      if (path.endsWith('/contacts/import/job-1')) {
        return http.Response(
          jsonEncode({'jobId': 'job-1', 'status': 'done'}),
          200,
        );
      }
      return http.Response(jsonEncode({'items': [], 'nextCursor': null}), 200);
    });
    final api = OrgApiService(client: client, token: () async => 'token');
    await api.listContacts('org-1', limit: 10, cursor: 'a+b');
    await api.listLists('org-1');
    await api.listListContacts('org-1', 'list-1');
    await api.listTemplates('org-1');
    await api.getImportJob('org-1', 'job-1');
    await api.listCampaigns('org-1');
    await api.listRecipients('org-1', 'campaign-1', status: 'failed');
    final credits = await api.getCredits('org-1');
    final stats = await api.getStats('org-1', from: DateTime.utc(2026));
    expect(credits.balance, 10);
    expect(stats.deliveryRate, 0.5);
    expect(urls.map((u) => u.path), [
      '/api/orgs/org-1/contacts',
      '/api/orgs/org-1/lists',
      '/api/orgs/org-1/lists/list-1/contacts',
      '/api/orgs/org-1/templates',
      '/api/orgs/org-1/contacts/import/job-1',
      '/api/orgs/org-1/campaigns',
      '/api/orgs/org-1/campaigns/campaign-1/recipients',
      '/api/orgs/org-1/credits',
      '/api/orgs/org-1/stats',
    ]);
    expect(urls[0].queryParameters, {'limit': '10', 'cursor': 'a+b'});
    expect(urls[6].queryParameters, {'status': 'failed'});
    expect(urls[8].queryParameters['from'], '2026-01-01T00:00:00.000Z');
    await expectLater(
      api.listRecipients('org-1', 'c', status: 'invented'),
      throwsArgumentError,
    );
    await expectLater(api.getList('org-1', '../bad'), throwsArgumentError);
    await expectLater(
      api.listContacts('org-1', limit: 101),
      throwsArgumentError,
    );
    expect(urls.length, 9);
    client.close();
  });
}
