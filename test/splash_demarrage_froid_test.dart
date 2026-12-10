import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:omnisms/config/api_config.dart';
import 'package:omnisms/providers/auth_provider.dart';
import 'package:omnisms/providers/contacts_provider_v2.dart';
import 'package:omnisms/providers/groups_provider.dart';
import 'package:omnisms/providers/messaging_provider.dart';
import 'package:omnisms/screens/auth/login_screen.dart';
import 'package:omnisms/screens/splash_screen.dart';
import 'package:omnisms/services/backend_health_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_auth_service.dart';

/// Sonde simulée : aucune requête réseau, réponse et délai choisis par le test.
class _FauxServiceSante extends BackendHealthService {
  _FauxServiceSante(this.resultats, {this.delai = Duration.zero});

  /// Réponses successives ; la dernière est répétée si le test en demande plus.
  final List<SanteBackend> resultats;

  /// Latence simulée (serveur qui sort de veille).
  final Duration delai;

  int appels = 0;

  @override
  Future<SanteBackend> sonder({int tentative = 1}) async {
    final index = appels < resultats.length ? appels : resultats.length - 1;
    appels++;
    if (delai > Duration.zero) await Future<void>.delayed(delai);
    return resultats[index];
  }
}

const SanteBackend _pret = SanteBackend(EtatBackend.prete, details: 'HTTP 200');
const SanteBackend _froid =
    SanteBackend(EtatBackend.injoignable, details: 'délai dépassé');

/// L'écran de connexion exige ces fournisseurs (AuthProvider, MessagingProvider)
/// et leurs écrans enfants les autres : mêmes simulations que les tests OTP, pour
/// qu'aucun appel réseau réel ne parte.
Widget _app(BackendHealthService sante) => MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(authService: FakeAuthService()),
        ),
        ChangeNotifierProvider<MessagingProvider>(
            create: (_) => MessagingProvider()),
        ChangeNotifierProvider<ContactsProviderV2>(
            create: (_) => ContactsProviderV2()),
        ChangeNotifierProvider<GroupsProvider>(create: (_) => GroupsProvider()),
      ],
      child: MaterialApp(home: SplashScreen(sante: sante)),
    );

/// Texte visible, pour vérifier ce que l'utilisateur lit réellement.
String _texteAffiche(WidgetTester tester) {
  final buffer = StringBuffer();
  for (final element in tester.widgetList<Text>(find.byType(Text))) {
    buffer.writeln(element.data ?? element.textSpan?.toPlainText());
  }
  return buffer.toString();
}

/// Le backend Render met 10 à 30 secondes à sortir de veille. Ces tests
/// vérifient que ce délai produit un chargement explicite puis un succès, et
/// jamais une erreur brute ni un écran figé.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('Sonde de disponibilité du backend', () {
    test('la sonde vise la route de santé, sans authentification', () {
      // Une sonde qui exigerait le JWT échouerait avant même la connexion, et
      // une route inexistante ferait croire à un serveur en panne.
      expect(ApiConfig.healthEndpoint, '/health');
      final source = _lire('lib/services/backend_health_service.dart');
      expect(source, contains('ApiConfig.healthEndpoint'));
      expect(source, isNot(contains('Authorization')));
    });

    test('serveur éveillé : état prêt, avec le code HTTP réel', () async {
      final sante = BackendHealthService(
        client: MockClient((http.Request requete) async {
          expect(requete.url.toString(),
              '${ApiConfig.baseUrl}${ApiConfig.healthEndpoint}');
          expect(requete.method, 'GET');
          return http.Response('{"version":"4.3.0","sms":true}', 200,
              headers: <String, String>{'content-type': 'application/json'});
        }),
      );

      final resultat = await sante.sonder();

      expect(resultat.prete, isTrue);
      expect(resultat.details, 'HTTP 200');
    });

    test('réponse qui n\'est pas l\'API : jamais annoncée comme prête',
        () async {
      // Portail captif, mandataire ou page d'hébergeur : un 200 en HTML ferait
      // échouer la connexion juste après, sans explication.
      final sante = BackendHealthService(
        client: MockClient((http.Request requete) async => http.Response(
            '<html><body>Portail wifi</body></html>', 200,
            headers: <String, String>{'content-type': 'text/html'})),
      );

      final resultat = await sante.sonder();

      expect(resultat.prete, isFalse);
      expect(resultat.details, contains('non reconnue'));
    });

    test('erreur serveur (503) : état injoignable, cause réelle', () async {
      final sante = BackendHealthService(
        client: MockClient(
            (http.Request requete) async => http.Response('indisponible', 503)),
      );

      final resultat = await sante.sonder();

      expect(resultat.prete, isFalse);
      expect(resultat.details, 'HTTP 503');
    });

    test('serveur froid (délai dépassé) : ne lève jamais', () async {
      final sante = BackendHealthService(
        client: MockClient((http.Request requete) async {
          throw TimeoutException('délai dépassé');
        }),
      );

      final resultat = await sante.sonder();

      expect(resultat.prete, isFalse);
      expect(resultat.details, 'délai dépassé');
    });

    test('réseau coupé : cause lisible, pas d\'exception technique', () async {
      final sante = BackendHealthService(
        client: MockClient((http.Request requete) async {
          throw http.ClientException("Failed host lookup");
        }),
      );

      final resultat = await sante.sonder();

      expect(resultat.prete, isFalse);
      expect(resultat.details, 'serveur injoignable');
    });

    test('la relance s\'arrête dès la première réponse exploitable', () async {
      var appels = 0;
      final sante = BackendHealthService(
        client: MockClient((http.Request requete) async {
          appels++;
          if (appels == 1) throw TimeoutException('délai dépassé');
          return http.Response('{"version":"4.3.0"}', 200);
        }),
      );

      final resultat = await sante.sonderAvecRelances(
        tentatives: 3,
        delaiEntreTentatives: Duration.zero,
      );

      expect(resultat.prete, isTrue);
      expect(appels, 2, reason: 'inutile de sonder un serveur qui a répondu');
    });

    test('toutes les relances en échec : le dernier état est renvoyé',
        () async {
      var appels = 0;
      final sante = BackendHealthService(
        client: MockClient((http.Request requete) async {
          appels++;
          throw TimeoutException('délai dépassé');
        }),
      );

      final resultat = await sante.sonderAvecRelances(
        tentatives: 2,
        delaiEntreTentatives: Duration.zero,
      );

      expect(resultat.prete, isFalse);
      expect(appels, 2);
    });

    test('le délai de sonde couvre le réveil sans immobiliser le démarrage',
        () {
      // Render : 10 à 30 secondes de réveil. La sonde doit laisser cette marge,
      // sans atteindre le délai des appels ordinaires.
      expect(ApiConfig.backendProbeTimeout.inSeconds, 35);
      expect(ApiConfig.backendProbeTimeout.inSeconds, greaterThanOrEqualTo(30));
      expect(ApiConfig.backendProbeTimeout, lessThan(ApiConfig.requestTimeout));
      // Deux tentatives couvrent la fenêtre déjà appliquée aux appels critiques.
      expect(ApiConfig.backendProbeTimeout * 2, ApiConfig.wakeupTimeout);
    });
  });

  group('Écran de démarrage face à un serveur froid', () {
    testWidgets('chargement explicite, puis écran de connexion',
        (tester) async {
      // Premier appel lent (serveur en veille), second immédiat : le critère
      // attendu est « loader clair puis succès ».
      final sante = _FauxServiceSante(
        <SanteBackend>[_froid, _pret],
        delai: const Duration(milliseconds: 400),
      );
      await tester.pumpWidget(_app(sante));

      // L'état est affiché immédiatement : l'utilisateur sait ce qu'on attend.
      expect(_texteAffiche(tester), contains('Connexion au serveur OmniSMS'));
      expect(
        _texteAffiche(tester),
        contains('peut prendre jusqu’à 30 secondes'),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);

      // Première sonde en échec, puis relance automatique.
      await tester.pump(const Duration(milliseconds: 500));
      expect(sante.appels, 1);
      expect(_texteAffiche(tester), contains('Nouvelle tentative'));

      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(seconds: 2));
      expect(sante.appels, 2);

      // Succès : navigation vers l'écran de connexion, sans erreur affichée.
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(SplashScreen), findsNothing);
    });

    testWidgets('serveur déjà éveillé : navigation dès la durée minimale',
        (tester) async {
      final sante = _FauxServiceSante(<SanteBackend>[_pret]);
      await tester.pumpWidget(_app(sante));
      await tester.pump();

      // La sonde a répondu avant la durée minimale d'affichage : on ne navigue
      // pas tout de suite, le logo reste visible le temps prévu.
      expect(sante.appels, 1);
      expect(find.byType(LoginScreen), findsNothing);

      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('serveur injoignable : ni écran figé, ni erreur bloquante',
        (tester) async {
      final sante = _FauxServiceSante(<SanteBackend>[_froid]);
      await tester.pumpWidget(_app(sante));

      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 1));

      // Les deux tentatives ont eu lieu, puis l'écran rend la main.
      expect(sante.appels, 2);
      expect(find.byType(LoginScreen), findsNothing);
      final texte = _texteAffiche(tester);
      expect(texte, contains('Le serveur ne répond pas'));
      expect(texte, contains('délai dépassé'),
          reason: 'la cause réelle est affichée, jamais inventée');
      expect(find.text('Réessayer'), findsOneWidget);
      expect(find.text('Continuer quand même'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('« Réessayer » relance vraiment une sonde', (tester) async {
      final sante = _FauxServiceSante(<SanteBackend>[_froid]);
      await tester.pumpWidget(_app(sante));
      await tester.pump(const Duration(seconds: 5));
      expect(sante.appels, 2);

      await tester.tap(find.text('Réessayer'));
      await tester.pump();

      // Une nouvelle sonde part immédiatement : le bouton ne fait pas semblant.
      expect(sante.appels, 3);
      final apresTap = _texteAffiche(tester);
      expect(
        apresTap.contains('Connexion au serveur OmniSMS') ||
            apresTap.contains('Nouvelle tentative'),
        isTrue,
        reason: 'l\'écran doit repasser en attente, jamais rester figé : $apresTap',
      );

      await tester.pump(const Duration(seconds: 5));
      expect(sante.appels, greaterThan(3),
          reason: 'le budget de relances est rouvert par le bouton');
      // La sonde simulée échoue toujours : l'écran rend de nouveau la main.
      expect(find.text('Réessayer'), findsOneWidget);
      expect(find.text('Continuer quand même'), findsOneWidget);
    });

    testWidgets('« Continuer quand même » ouvre l\'écran de connexion',
        (tester) async {
      // Un backend injoignable n'a jamais empêché d'ouvrir l'écran de connexion :
      // l'utilisateur doit pouvoir entrer dans l'application.
      final sante = _FauxServiceSante(<SanteBackend>[_froid]);
      await tester.pumpWidget(_app(sante));
      await tester.pump(const Duration(seconds: 5));

      await tester.tap(find.text('Continuer quand même'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('la version reste affichée pendant l\'attente', (tester) async {
      final sante = _FauxServiceSante(<SanteBackend>[_froid]);
      await tester.pumpWidget(_app(sante));
      await tester.pump(const Duration(seconds: 5));

      // Garde contre un écran qui perdrait ses repères en cas d'échec.
      expect(_texteAffiche(tester), contains('Version 3.0.0'));
      expect(_texteAffiche(tester), contains('OmniSMS'));
    });
  });

  group('Appels critiques face au réveil du serveur', () {
    test('les délais existants couvrent déjà un démarrage à froid', () {
      // Vérifié dans le code : connexion, inscription, Google et OTP utilisent
      // `wakeupTimeout` (70 s), pas le délai ordinaire. Changer ces valeurs ici
      // casserait la tolérance au réveil.
      final auth = _lire('lib/services/auth_service.dart');
      final otp = _lire('lib/services/otp_service.dart');
      expect('.timeout(ApiConfig.wakeupTimeout)'.allMatches(auth).length,
          greaterThanOrEqualTo(4));
      expect('.timeout(ApiConfig.wakeupTimeout)'.allMatches(otp).length,
          greaterThanOrEqualTo(2));
      expect(ApiConfig.wakeupTimeout.inSeconds, 70);
      expect(ApiConfig.wakeupTimeout, greaterThan(ApiConfig.requestTimeout));
    });

    test('un écran de connexion explique l\'attente au lieu de figer', () {
      // `_isWakingUp` affiche une indication après 5 secondes d'attente, sur les
      // trois écrans d'entrée : connexion, inscription et profil.
      for (final fichier in <String>[
        'lib/screens/auth/login_screen.dart',
        'lib/screens/auth/register_screen.dart',
      ]) {
        final source = _lire(fichier);
        expect(source, contains('_isWakingUp'), reason: fichier);
        expect(source, contains('Duration(seconds: 5)'), reason: fichier);
      }
    });
  });
}

String _lire(String chemin) => File(chemin).readAsStringSync();
