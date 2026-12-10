import 'dart:async';
import 'dart:convert';
import 'dart:io' as io;

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:omnisms/config/api_config.dart';
import 'package:omnisms/models/models.dart';
import 'package:omnisms/services/auth_service.dart';
import 'package:omnisms/services/push_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _read(String path) => io.File(path).readAsStringSync();

/// Faux service d'authentification : fournit (ou non) le JWT de session, sans
/// jamais toucher au réseau ni aux préférences réelles.
class _FauxAuthService extends AuthService {
  _FauxAuthService({this.jeton});

  final String? jeton;

  @override
  Future<String?> getToken() async => jeton;

  @override
  Future<bool> isLoggedIn() async => jeton != null;

  @override
  Future<UserModel?> getCurrentUser() async => null;

  @override
  Future<String?> getUserId() async => null;
}

/// JWT fourni par une fonction : permet de simuler une connexion qui survient
/// après l'obtention du jeton FCM.
class _FauxAuthServiceVariable extends AuthService {
  _FauxAuthServiceVariable(this.lecteur);

  final String? Function() lecteur;

  @override
  Future<String?> getToken() async => lecteur();

  @override
  Future<bool> isLoggedIn() async => lecteur() != null;

  @override
  Future<UserModel?> getCurrentUser() async => null;

  @override
  Future<String?> getUserId() async => null;
}

/// Une requête reçue par le faux serveur.
class _Requete {
  _Requete(this.method, this.url, this.headers, this.body);

  final String method;
  final String url;
  final Map<String, String> headers;
  final String body;

  Map<String, dynamic> get json => jsonDecode(body) as Map<String, dynamic>;
}

/// Faux serveur : enregistre les requêtes et renvoie le statut choisi.
class _FauxServeur {
  _FauxServeur({this.statut = 200, this.corps = '{"ok":true}', this.erreur});

  final int statut;
  final String corps;

  /// Si non nul, le client lève cette exception au lieu de répondre (panne
  /// réseau, backend froid qui dépasse le délai).
  final Object? erreur;

  final List<_Requete> requetes = <_Requete>[];

  MockClient get client => MockClient((http.Request requete) async {
        requetes.add(_Requete(
          requete.method,
          requete.url.toString(),
          requete.headers,
          requete.body,
        ));
        if (erreur != null) throw erreur!;
        return http.Response(corps, statut,
            headers: <String, String>{'content-type': 'application/json'});
      });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('Service push — états', () {
    test('au repos, aucun jeton n’est inventé', () {
      final push = PushService.pourTest();
      expect(push.etat, EtatPush.nonTente);
      expect(push.jeton, isNull);
      expect(push.operationnel, isFalse);
      expect(push.enAttenteServeur, isFalse);
      expect(push.jetonEnregistre, isFalse);
    });

    test('chaque état produit un libellé explicite', () {
      expect(
        PushService.pourTest(etat: EtatPush.nonTente).resume(),
        contains('non initialisées'),
      );
      expect(
        PushService.pourTest(etat: EtatPush.configurationAbsente).resume(),
        contains('Firebase non configuré'),
      );
      expect(
        PushService.pourTest(etat: EtatPush.permissionRefusee).resume(),
        contains('Permission refusée'),
      );
      expect(
        PushService.pourTest(etat: EtatPush.erreur, message: 'Panne réseau')
            .resume(),
        contains('Panne réseau'),
      );
    });

    test('un jeton non confirmé par le serveur n\'est jamais présenté comme actif',
        () {
      final push = PushService.pourTest(
        etat: EtatPush.jetonObtenu,
        jeton: 'un-jeton',
        enAttenteServeur: true,
      );
      expect(push.operationnel, isTrue,
          reason: 'le jeton existe bien côté application');
      expect(push.enAttenteServeur, isTrue);
      expect(push.jetonEnregistre, isFalse);
      expect(push.resume(), isNot(contains('actives')));
      expect(push.attenteServeurPrecise, isNotNull);
      // Le libellé « aucune route configurée » reste un filet : si le backend
      // retire la route, l'application le dit au lieu de faire croire à un
      // enregistrement.
      expect(
        _read('lib/services/push_service.dart'),
        contains('en attente d’un endpoint serveur'),
      );
    });

    test('un jeton enregistré côté serveur annonce le push actif', () {
      final push = PushService.pourTest(
        etat: EtatPush.jetonObtenu,
        jeton: 'un-jeton',
        jetonEnregistre: true,
      );
      expect(push.resume(), contains('actives'));
      expect(push.enAttenteServeur, isFalse);
      expect(push.jetonEnregistre, isTrue);
    });

    test('un jeton en attente de connexion le dit explicitement', () {
      final push = PushService.pourTest(
        etat: EtatPush.jetonObtenu,
        jeton: 'un-jeton',
        enAttenteDeConnexion: true,
      );
      expect(push.enAttenteServeur, isTrue);
      expect(push.enAttenteDeConnexion, isTrue);
      expect(push.resume(), contains('dès votre connexion'));
    });

    test('les cinq états historiques sont inchangés', () {
      // Aucun état ajouté : les écrans qui affichent ces cinq cas (réglages de
      // notifications) ne sont pas cassés par l'enregistrement serveur.
      expect(EtatPush.values, <EtatPush>[
        EtatPush.nonTente,
        EtatPush.configurationAbsente,
        EtatPush.permissionRefusee,
        EtatPush.jetonObtenu,
        EtatPush.erreur,
      ]);
    });
  });

  group('Service push : enregistrement du jeton côté serveur', () {
    test('POST /api/me/push-token avec fcmToken, platform et le JWT',
        () async {
      final serveur = _FauxServeur(statut: 200);
      // Jeton fourni par FCM (simulé ici) : le service, lui, n'en fabrique
      // jamais.
      final service = PushService.pourTest(
        etat: EtatPush.jetonObtenu,
        jeton: 'jeton-fcm',
        client: serveur.client,
        authService: _FauxAuthService(jeton: 'jwt-de-session'),
      );

      await service.enregistrerJetonApresConnexion();

      expect(serveur.requetes, hasLength(1));
      final requete = serveur.requetes.single;
      expect(requete.method, 'POST');
      expect(requete.url, '${ApiConfig.baseUrl}/api/me/push-token');
      expect(requete.headers['Authorization'], 'Bearer jwt-de-session');
      expect(requete.headers['Content-Type'], contains('application/json'));
      expect(requete.json['fcmToken'], 'jeton-fcm');
      expect(
        requete.json['platform'],
        anyOf('android', 'ios', 'web', 'inconnue'),
        reason: 'la plateforme réelle de l\'appareil, jamais une valeur fixe',
      );

      expect(service.jetonEnregistre, isTrue);
      expect(service.enAttenteServeur, isFalse);
      expect(service.resume(), contains('enregistré côté serveur'));
    });

    test('sans session ouverte, le jeton est conservé pour la connexion',
        () async {
      final serveur = _FauxServeur();
      final push = PushService.pourTest(
        etat: EtatPush.jetonObtenu,
        jeton: 'jeton-fcm',
        client: serveur.client,
        authService: _FauxAuthService(), // getToken() renvoie null
      );

      await push.enregistrerJetonApresConnexion();

      expect(serveur.requetes, isEmpty,
          reason: 'la route /api/me/... exige le JWT : un appel sans session '
              'ne servirait qu\'à essuyer un 401');
      expect(push.jetonEnregistre, isFalse);
      expect(push.enAttenteDeConnexion, isTrue);
      expect(push.enAttenteServeur, isTrue);
      expect(push.resume(), contains('dès votre connexion'));
    });

    test('la connexion suivante transmet bien le jeton conservé', () async {
      final serveur = _FauxServeur(statut: 200);
      String? jwt;
      final auth = _FauxAuthServiceVariable(() => jwt);
      final push = PushService.pourTest(
        etat: EtatPush.jetonObtenu,
        jeton: 'jeton-fcm',
        client: serveur.client,
        authService: auth,
      );

      await push.enregistrerJetonApresConnexion();
      expect(serveur.requetes, isEmpty);

      // L'utilisateur se connecte : le jeton part aussitôt.
      jwt = 'jwt-apres-connexion';
      await push.enregistrerJetonApresConnexion();

      expect(serveur.requetes, hasLength(1));
      expect(serveur.requetes.single.json['fcmToken'], 'jeton-fcm');
      expect(push.jetonEnregistre, isTrue);
      expect(push.enAttenteDeConnexion, isFalse);
    });

    test('session refusée (401) : retour en attente de connexion', () async {
      final serveur = _FauxServeur(statut: 401, corps: '{"error":"expired"}');
      final push = PushService.pourTest(
        etat: EtatPush.jetonObtenu,
        jeton: 'jeton-fcm',
        client: serveur.client,
        authService: _FauxAuthService(jeton: 'jwt-perime'),
      );

      await push.enregistrerJetonApresConnexion();

      expect(serveur.requetes, hasLength(1));
      expect(push.jetonEnregistre, isFalse);
      expect(push.enAttenteDeConnexion, isTrue);
      expect(push.operationnel, isTrue,
          reason: 'le push fonctionne côté application, l\'écran le distingue '
              'de l\'enregistrement serveur');
    });

    test('réponse serveur en erreur : rien n\'est annoncé comme actif',
        () async {
      final serveur = _FauxServeur(statut: 503, corps: 'Service indisponible');
      final push = PushService.pourTest(
        etat: EtatPush.jetonObtenu,
        jeton: 'jeton-fcm',
        client: serveur.client,
        authService: _FauxAuthService(jeton: 'jwt-de-session'),
      );

      await push.enregistrerJetonApresConnexion();

      expect(push.jetonEnregistre, isFalse);
      expect(push.enAttenteServeur, isTrue);
      expect(push.resume(), contains('pas confirmé'));
      expect(push.resume(), isNot(contains('actives')));
    });

    test('backend froid ou hors ligne : délai dépassé toléré, jamais définitif',
        () async {
      // Render met 10 à 30 secondes à sortir de veille : un timeout ne doit ni
      // lever, ni bloquer le démarrage, ni faire croire à un échec définitif.
      final serveur = _FauxServeur(erreur: TimeoutException('délai dépassé'));
      final push = PushService.pourTest(
        etat: EtatPush.jetonObtenu,
        jeton: 'jeton-fcm',
        client: serveur.client,
        authService: _FauxAuthService(jeton: 'jwt-de-session'),
      );

      await push.enregistrerJetonApresConnexion();

      expect(serveur.requetes, hasLength(1));
      expect(push.jetonEnregistre, isFalse);
      expect(push.enAttenteServeur, isTrue);
      expect(push.operationnel, isTrue,
          reason: 'le push fonctionne côté application, l\'écran distingue les '
              'deux');
      expect(push.resume(), contains('pas confirmé'));
      // Une nouvelle tentative est programmée, pas abandonnée.
      expect(_read('lib/services/push_service.dart'),
          contains('_planifierLaProchaineTentative'));
    });

    test('le délai progressif évite de marteler un backend froid', () async {
      // Garde-fou vérifié dans le code : les rafraîchissements de jeton et les
      // réveils de l'application passent par `_transmettreLeJeton`, qui respecte
      // le délai ; seule une connexion réelle le remet à zéro.
      final source = _read('lib/services/push_service.dart');
      expect(source, contains('if (_aRetenter && prochaine != null'));
      expect(source, contains('onTokenRefresh.listen(_transmettreLeJeton)'));
      expect(source, contains('const delais = <int>[5, 15, 30, 60];'));
    });

    test('une reconnexion relance l\'envoi malgré le délai progressif',
        () async {
      // Le délai existe pour ne pas marteler un backend froid, pas pour faire
      // attendre un utilisateur qui vient de se reconnecter.
      final serveur = _FauxServeur(erreur: TimeoutException('délai dépassé'));
      final push = PushService.pourTest(
        etat: EtatPush.jetonObtenu,
        jeton: 'jeton-fcm',
        client: serveur.client,
        authService: _FauxAuthService(jeton: 'jwt-de-session'),
      );

      await push.enregistrerJetonApresConnexion();
      expect(serveur.requetes, hasLength(1));
      expect(push.jetonEnregistre, isFalse);

      await push.enregistrerJetonApresConnexion();
      expect(serveur.requetes, hasLength(2),
          reason: 'une nouvelle connexion est un déclencheur légitime');
      expect(push.enAttenteServeur, isTrue,
          reason: 'tant que le serveur n\'a pas répondu, rien n\'est annoncé '
              'comme actif');
    });

    test('un jeton déjà enregistré n\'est pas renvoyé', () async {
      final serveur = _FauxServeur(statut: 200);
      final push = PushService.pourTest(
        etat: EtatPush.jetonObtenu,
        jeton: 'jeton-fcm',
        client: serveur.client,
        authService: _FauxAuthService(jeton: 'jwt-de-session'),
      );

      await push.enregistrerJetonApresConnexion();
      await push.enregistrerJetonApresConnexion();
      await push.enregistrerJetonApresConnexion();

      expect(serveur.requetes, hasLength(1),
          reason: 'un seul enregistrement par jeton : ni les réveils de '
              'l\'application ni les connexions répétées ne renvoient le même '
              'jeton en boucle');
      expect(push.jetonEnregistre, isTrue);
    });

    test('sans jeton FCM, aucun appel serveur', () async {
      final serveur = _FauxServeur(statut: 200);
      final push = PushService.pourTest(
        client: serveur.client,
        authService: _FauxAuthService(jeton: 'jwt-de-session'),
      );

      await push.enregistrerJetonApresConnexion();

      expect(serveur.requetes, isEmpty);
      expect(push.etat, EtatPush.nonTente);
    });
  });

  group('Service push — honnêteté du contrat', () {
    test('la route d’enregistrement est celle du backend', () {
      final config = _read('lib/config/api_config.dart');
      expect(config, contains('pushTokenEndpoint'));
      // La constante reste nullable : une route retirée côté serveur dégrade
      // l'application sans jamais faire croire à un enregistrement.
      expect(
        RegExp(r"static const String\? pushTokenEndpoint = '/api/me/push-token';")
            .hasMatch(config),
        isTrue,
      );
      expect(config, contains('hasPushTokenEndpoint'));
    });

    test('le corps envoyé correspond au contrat du serveur', () {
      final source = _read('lib/services/push_service.dart');
      expect(source, contains("'fcmToken': jeton"));
      expect(source, contains("'platform': _plateforme()"));
      expect(source, contains('jsonEncode'));
      // Aucune clé de prestataire ni aucun secret dans le corps.
      expect(source, isNot(contains('serverKey')));
      expect(source, isNot(contains('api_key')));
    });

    test('le rafraîchissement du jeton repasse par la même transmission', () {
      final source = _read('lib/services/push_service.dart');
      expect(source, contains('FirebaseMessaging.instance.onTokenRefresh'));
      expect(
        source,
        contains('onTokenRefresh.listen(_transmettreLeJeton)'),
        reason: 'un nouveau jeton doit être renvoyé au serveur, sinon les '
            'notifications partent vers un jeton mort',
      );
    });

    test('le service ne fabrique jamais de jeton', () {
      final source = _read('lib/services/push_service.dart');
      // Le seul jeton accepté provient de FirebaseMessaging.
      expect(source, contains('FirebaseMessaging.instance.getToken()'));
      expect(RegExp(r"_jeton\s*=\s*'").hasMatch(source), isFalse);
    });

    test('l’échec d’initialisation est explicitement invoqué, jamais masqué',
        () {
      final source = _read('lib/services/push_service.dart');
      expect(source, contains('configurationAbsente'));
      expect(source.toLowerCase(), contains('ne lève jamais'));
    });

    test('le jeton est transmis après chaque connexion réussie', () {
      final source = _read('lib/providers/auth_provider.dart');
      // Une seule méthode ouvre la session (temps réel + jeton push) et elle
      // est appelée aux quatre fins de connexion et au démarrage à froid.
      expect(source, contains('_ouvrirSession()'));
      expect(
        '_ouvrirSession()'.allMatches(source).length,
        greaterThanOrEqualTo(5),
        reason: 'démarrage à froid, inscription, identifiants, Google, OTP',
      );
      expect(source, contains('PushService.instance.enregistrerJetonApresConnexion'));
    });
  });
}
