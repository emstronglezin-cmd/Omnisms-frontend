import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omnisms/services/service_status_service.dart';
import 'package:omnisms/widgets/common/maintenance_gate.dart';

/// Tests de l'écran de maintenance (application mobile et web).
///
/// Aucun réseau : le chargeur est injecté, la réponse du serveur est simulée.
/// Ce que l'on vérifie ici, c'est la règle la plus importante : **l'application
/// ne se bloque que si le serveur le dit explicitement**.

Widget _enveloppe(Widget enfant) => MaterialApp(home: enfant);

void main() {
  group('Interpretation de GET /api/status', () {
    test('une maintenance désactivée ne bloque rien', () {
      final etat = ServiceStatusService.interpreter({
        'maintenance': {'enabled': false, 'message': '', 'blockedSurfaces': []},
      }, plateforme: 'android');
      expect(etat.maintenanceActive, isFalse);
      expect(etat.bloquePour('android'), isFalse);
    });

    test('une maintenance active bloque avec le message du serveur', () {
      final etat = ServiceStatusService.interpreter({
        'maintenance': {
          'enabled': true,
          'message': 'Mise à jour du service, retour vers 14 h.',
          'endsAt': '2026-12-24T14:00:00.000Z',
          'blockedSurfaces': ['android', 'web'],
        },
      }, plateforme: 'android');
      expect(etat.maintenanceActive, isTrue);
      expect(etat.bloquePour('android'), isTrue);
      expect(etat.bloquePour('ios'), isFalse);
      expect(etat.message, contains('14 h'));
      expect(etat.fin, isNotNull);
    });

    test('une liste de plateformes vide bloque toutes les plateformes', () {
      final etat = ServiceStatusService.interpreter({
        'maintenance': {
          'enabled': true,
          'message': 'Pause',
          'blockedSurfaces': [],
        },
      }, plateforme: 'ios');
      expect(etat.bloquePour('ios'), isTrue);
      expect(etat.bloquePour('web'), isTrue);
    });

    test(
      'une charge absente ou mal formée est traitée comme service normal',
      () {
        for (final charge in <Object?>[
          null,
          '',
          42,
          <String, dynamic>{},
          {'maintenance': null},
          {'maintenance': 'oui'},
        ]) {
          final etat = ServiceStatusService.interpreter(
            charge,
            plateforme: 'android',
          );
          expect(etat.maintenanceActive, isFalse, reason: 'charge : $charge');
        }
      },
    );

    test('un message vide reçoit un texte par défaut, les messages longs sont tronqués', () {
      final vide = ServiceStatusService.interpreter({
        'maintenance': {
          'enabled': true,
          'message': '   ',
          'blockedSurfaces': [],
        },
      }, plateforme: 'android');
      expect(vide.message, contains('momentanément indisponible'));

      final long = ServiceStatusService.interpreter({
        'maintenance': {
          'enabled': true,
          'message': 'x' * 900,
          'blockedSurfaces': [],
        },
      }, plateforme: 'android');
      expect(long.message.length, 400);
    });
  });

  group('MaintenanceGate', () {
    testWidgets(
      'affiche le contenu de l’application quand le serveur ne dit rien',
      (tester) async {
        await tester.pumpWidget(
          _enveloppe(
            MaintenanceGate(
              chargeur: () async => null,
              child: const Scaffold(body: Text('application normale')),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('application normale'), findsOneWidget);
        expect(find.text('Maintenance en cours'), findsNothing);
      },
    );

    testWidgets('affiche le contenu quand la maintenance est inactive', (
      tester,
    ) async {
      await tester.pumpWidget(
        _enveloppe(
          MaintenanceGate(
            chargeur: () async => const EtatService.normal(),
            child: const Scaffold(body: Text('application normale')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('application normale'), findsOneWidget);
    });

    testWidgets('affiche l’écran de maintenance quand le serveur l’exige', (
      tester,
    ) async {
      await tester.pumpWidget(
        _enveloppe(
          MaintenanceGate(
            plateforme: 'android',
            chargeur: () async => const EtatService(
              maintenanceActive: true,
              message: 'Nous revenons dans quelques minutes.',
            ),
            child: const Scaffold(body: Text('application normale')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Maintenance en cours'), findsOneWidget);
      expect(find.text('Nous revenons dans quelques minutes.'), findsOneWidget);
      expect(find.text('application normale'), findsNothing);
      expect(find.text('Réessayer'), findsOneWidget);
    });

    testWidgets('ignore une maintenance visant une autre plateforme', (
      tester,
    ) async {
      await tester.pumpWidget(
        _enveloppe(
          MaintenanceGate(
            plateforme: 'web',
            chargeur: () async => const EtatService(
              maintenanceActive: true,
              message: 'Mobile seulement',
              plateformesBloquees: ['android', 'ios'],
            ),
            child: const Scaffold(body: Text('application normale')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('application normale'), findsOneWidget);
    });

    testWidgets(
      '« Réessayer » réinterroge le serveur et rouvre l’application',
      (tester) async {
        var appels = 0;
        await tester.pumpWidget(
          _enveloppe(
            MaintenanceGate(
              plateforme: 'android',
              chargeur: () async {
                appels++;
                if (appels == 1) {
                  return const EtatService(
                    maintenanceActive: true,
                    message: 'En cours',
                  );
                }
                return const EtatService.normal();
              },
              child: const Scaffold(body: Text('application normale')),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Maintenance en cours'), findsOneWidget);

        await tester.tap(find.text('Réessayer'));
        await tester.pumpAndSettle();

        expect(appels, 2);
        expect(find.text('application normale'), findsOneWidget);
      },
    );

    testWidgets('une erreur du chargeur ne bloque jamais l’application', (
      tester,
    ) async {
      await tester.pumpWidget(
        _enveloppe(
          MaintenanceGate(
            chargeur: () async => throw Exception('panne réseau'),
            child: const Scaffold(body: Text('application normale')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('application normale'), findsOneWidget);
    });
  });
}
