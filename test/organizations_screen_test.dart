import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:omnisms/providers/organization_provider.dart';
import 'package:omnisms/screens/organizations/organizations_screen.dart';
import 'package:omnisms/services/org_api_service.dart';

Map<String, dynamic> org(String id, String name) => {
  'id': id,
  'name': name,
  'type': 'school',
  'ownerUid': 'uid',
  'createdAt': '2026-01-01T00:00:00Z',
  'plan': 'free',
  'settings': <String, dynamic>{},
};

void main() {
  testWidgets(
    'liste et création simulées avec mock HTTP, sans changer la navigation personnelle',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var creations = 0;
      final client = MockClient((request) async {
        expect(request.url.path, '/api/orgs');
        expect(request.headers['Authorization'], 'Bearer test-token');
        if (request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'items': [org('1', 'Ancienne école')],
              'nextCursor': null,
            }),
            200,
          );
        }
        expect(request.method, 'POST');
        expect(jsonDecode(request.body), {'name': 'École A', 'type': 'school'});
        creations++;
        return http.Response(jsonEncode(org('2', 'École A')), 201);
      });
      addTearDown(client.close);
      await tester.pumpWidget(
        MaterialApp(
          home: OrganizationsScreen(
            api: OrgApiService(client: client, token: () async => 'test-token'),
            locale: const Locale('fr'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ancienne école'), findsOneWidget);
      await tester.tap(find.text('Créer une organisation'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'École A');
      await tester.tap(find.text('Créer'));
      await tester.pumpAndSettle();
      expect(creations, 1);
      expect(find.text('École A'), findsOneWidget);
      expect(find.text('Ancienne école'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'écriture incertaine : un seul POST et confirmation après lecture complète',
    () async {
      var posts = 0;
      final client = MockClient((request) async {
        if (request.method == 'POST') {
          posts++;
          throw TimeoutException('timeout');
        }
        final cursor = request.url.queryParameters['cursor'];
        return http.Response(
          jsonEncode(
            cursor == null
                ? {
                    'items': [org('1', 'A')],
                    'nextCursor': 'page-2',
                  }
                : {
                    'items': [org('2', 'B')],
                    'nextCursor': null,
                  },
          ),
          200,
        );
      });
      final state = OrganizationProvider(
        OrgApiService(client: client, token: () async => 'token'),
      );
      await state.refresh();
      expect(await state.create(name: 'Nouvelle', type: 'school'), false);
      expect(posts, 1);
      expect(state.creationUncertain, true);
      expect(await state.create(name: 'Nouvelle', type: 'school'), false);
      await state.refresh();
      expect(state.checkedAfterUncertain, false);
      state.acknowledgeUncertain();
      expect(state.creationUncertain, true);
      await state.refresh(more: true);
      expect(state.checkedAfterUncertain, true);
      state.acknowledgeUncertain();
      expect(state.creationUncertain, false);
      expect(posts, 1);
      state.dispose();
      client.close();
    },
  );

  test(
    'réponse serveur perdue après création ne déclenche pas de relance',
    () async {
      var posts = 0;
      final client = MockClient((request) async {
        posts++;
        return http.Response('malformed', 201);
      });
      final api = OrgApiService(client: client, token: () async => 'token');
      await expectLater(
        api.createOrganization(name: 'A', type: 'school'),
        throwsA(
          isA<OrgApiException>().having(
            (e) => e.code,
            'code',
            'OUTCOME_UNKNOWN',
          ),
        ),
      );
      expect(posts, 1);
      client.close();
    },
  );
}
