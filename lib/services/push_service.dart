import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb, debugPrint, visibleForTesting;
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'auth_service.dart';
import 'notification_service.dart';

/// États possibles du service de notifications push.
///
/// Ils sont volontairement explicites : l'application doit pouvoir dire
/// POURQUOI le push ne fonctionne pas, jamais se contenter d'échouer en
/// silence ni laisser croire qu'il est actif.
enum EtatPush {
  /// L'initialisation n'a pas encore été tentée.
  nonTente,

  /// Firebase n'a pas pu être initialisé : fichier de configuration absent
  /// (`google-services.json` sur Android, `GoogleService-Info.plist` sur iOS).
  configurationAbsente,

  /// Firebase est configuré, mais l'utilisateur a refusé la permission.
  permissionRefusee,

  /// Jeton d'appareil obtenu. Le push fonctionne côté application.
  ///
  /// L'enregistrement côté serveur est suivi séparément, sans ajouter d'état :
  /// voir [PushService.jetonEnregistre] et [PushService.enAttenteServeur].
  jetonObtenu,

  /// Une erreur inattendue est survenue ; [PushService.message] la décrit.
  erreur,
}

/// Notifications push — FCM sur Android, FCM via APNs sur iOS.
///
/// Le service distingue toujours ce qu'il sait de ce qu'il suppose :
///
///  * le code client est complet (permission, jeton, réception, ouverture) ;
///  * **Firebase est câblé conditionnellement** : sur Android le greffon
///    `google-services` n'est appliqué que si `android/app/google-services.json`
///    déclare le paquet de l'application, et `GoogleService-Info.plist` est
///    absent sur iOS. Tant que la configuration n'existe pas, l'initialisation
///    échoue et l'état passe à [EtatPush.configurationAbsente] : l'application
///    continue de fonctionner, sans push, et le dit ;
///  * **le jeton est transmis au serveur** sur `POST /api/me/push-token`
///    ([ApiConfig.pushTokenEndpoint]) avec `{ fcmToken, platform }`, puis à
///    chaque `onTokenRefresh`. La route exige le JWT de session : sans
///    utilisateur connecté le jeton est conservé et renvoyé à la connexion
///    suivante ([PushService.enAttenteDeConnexion]). Un échec réseau est
///    retenté avec un délai progressif, sans jamais bloquer le démarrage.
///
/// Les cinq états de [EtatPush] sont inchangés : l'enregistrement côté serveur
/// est une information distincte, pas un état supplémentaire, pour ne rien
/// casser de ce qui les affiche.
///
/// Rien n'est simulé : aucun jeton n'est fabriqué, aucune notification
/// locale ne se fait passer pour une notification distante, et un jeton non
/// confirmé par le serveur n'est jamais présenté comme actif.
class PushService {
  /// Constructeur sans argument, réservé aux tests : il permet de simuler le
  /// service (révocation à la déconnexion) sans initialiser Firebase.
  @visibleForTesting
  PushService() : this._interne();

  PushService._interne({http.Client? client, AuthService? authService}) {
    // Affectation dans le corps : Dart n'autorise pas `this._client` comme
    // paramètre nommé, le champ étant privé.
    _client = client;
    _authService = authService;
  }

  static final PushService instance = PushService._interne();

  /// Client HTTP et service d'authentification injectables : réservés aux
  /// tests, qui simulent le serveur sans aucun appel réseau réel.
  late final http.Client? _client;

  /// Service d'authentification, créé seulement au premier appel réseau.
  ///
  /// Il n'est PAS instancié dans le constructeur : `AuthService` référence
  /// `PushService.instance` pour révoquer le jeton à la déconnexion, et créer
  /// les deux services l'un depuis l'autre au démarrage bouclerait à l'infini.
  /// La création paresseuse casse ce cycle sans rien changer au comportement.
  late final AuthService? _authService;

  /// Constructeur réservé aux tests : il permet de vérifier les libellés
  /// d'état sans initialiser Firebase, donc sans effet de bord.
  @visibleForTesting
  PushService.pourTest({
    EtatPush etat = EtatPush.nonTente,
    String? jeton,
    String? message,
    bool enAttenteServeur = false,
    bool enAttenteDeConnexion = false,
    bool jetonEnregistre = false,
    http.Client? client,
    AuthService? authService,
  })  : _etat = etat,
        _jeton = jeton,
        _message = message,
        _enAttenteDeConnexion = enAttenteDeConnexion,
        _jetonEnregistre = jetonEnregistre,
        // Un jeton obtenu et confirmé par le serveur n'est plus « en attente ».
        // Sans jeton, l'attente n'a pas d'objet non plus.
        _enAttenteServeurBrut =
            enAttenteServeur && jeton != null && !jetonEnregistre {
    _client = client;
    _authService = authService;
  }

  EtatPush _etat = EtatPush.nonTente;
  String? _jeton;
  String? _message;
  bool _enAttenteServeurBrut = false;

  /// Jeton accepté par le serveur (réponse 2xx de `POST /api/me/push-token`).
  bool _jetonEnregistre = false;

  /// Jeton obtenu mais aucune session ouverte : la route `/api/me/...` exige
  /// le JWT, l'enregistrement est donc reporté à la connexion.
  bool _enAttenteDeConnexion = false;

  /// Vrai après un échec réseau ou serveur : l'enregistrement sera retenté,
  /// avec un délai progressif, au prochain déclencheur (connexion, retour au
  /// premier plan, nouveau jeton).
  bool _aRetenter = false;
  int _tentatives = 0;
  DateTime? _prochaineTentative;

  /// Vrai pendant l'envoi HTTP : évite deux requêtes concurrentes pour le même
  /// jeton (démarrage à froid, connexion et rafraîchissement simultanés).
  bool _envoiEnCours = false;
  StreamSubscription<String>? _souscriptionJeton;
  StreamSubscription<RemoteMessage>? _souscriptionMessage;
  StreamSubscription<RemoteMessage>? _souscriptionOuverture;

  /// État courant du service.
  EtatPush get etat => _etat;

  /// Jeton d'appareil fourni par FCM, ou `null` s'il n'a pas pu être obtenu.
  String? get jeton => _jeton;

  /// Explication lisible de l'état courant, destinée à l'utilisateur ou aux
  /// journaux. Toujours renseignée quand l'état n'est pas [EtatPush.jetonObtenu].
  String? get message => _message;

  /// Vrai si l'application dispose d'un jeton que le serveur n'a pas (encore)
  /// confirmé.
  ///
  /// Couvre les trois causes réelles, distinguées par [attenteServeurPrecise] :
  /// aucune route configurée, aucune session ouverte, ou envoi refusé / perdu.
  /// Un jeton confirmé passe ce drapeau à faux : l'application ne présente
  /// jamais comme actif un push que le serveur ne connaît pas.
  bool get enAttenteServeur =>
      _jeton != null && !_jetonEnregistre || _enAttenteServeurBrut;

  /// Vrai si le jeton est enregistré côté serveur (réponse 2xx).
  bool get jetonEnregistre => _jetonEnregistre;

  /// Vrai si le jeton attend une session ouverte pour être transmis.
  bool get enAttenteDeConnexion => _enAttenteDeConnexion;

  /// Cause exacte de l'attente serveur, ou `null` si rien n'attend.
  String? get attenteServeurPrecise {
    if (!enAttenteServeur) return null;
    if (!ApiConfig.hasPushTokenEndpoint) {
      return 'aucune route d\'enregistrement configurée';
    }
    if (_enAttenteDeConnexion) return 'aucune session ouverte';
    return 'envoi non confirmé par le serveur';
  }

  /// Vrai si le push est opérationnel côté application.
  ///
  /// Ne dit rien de l'enregistrement serveur : voir [jetonEnregistre]. Les
  /// écrans qui veulent un push réellement utilisable testent les deux, comme
  /// le fait l'encart d'état des réglages de notifications.
  bool get operationnel => _etat == EtatPush.jetonObtenu;

  /// Initialise Firebase, demande la permission et récupère le jeton.
  ///
  /// Ne lève jamais : chaque échec est traduit en état explicite. L'application
  /// doit pouvoir démarrer même quand le push est indisponible.
  Future<void> initialiser() async {
    if (kIsWeb) {
      // Le web dispose déjà de son propre cheminement (voir
      // web_notification_service.dart) ; FCM web n'est pas câblé ici.
      _etat = EtatPush.erreur;
      _message = 'Notifications push non câblées sur le web.';
      return;
    }

    // 1. Firebase. Sans fichier de configuration, cette étape échoue —
    //    c'est le cas aujourd'hui, et c'est un état assumé, pas une erreur
    //    à masquer.
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
    } catch (e) {
      _etat = EtatPush.configurationAbsente;
      _message = 'Firebase n’est pas configuré sur cet appareil : '
          'il manque google-services.json (Android) ou '
          'GoogleService-Info.plist (iOS). Les notifications à distance '
          'sont indisponibles ; le reste de l’application fonctionne.';
      debugPrint('[Push] initialisation Firebase impossible : $e');
      return;
    }

    // 2. Permission.
    try {
      final reglages = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );
      if (reglages.authorizationStatus != AuthorizationStatus.authorized &&
          reglages.authorizationStatus != AuthorizationStatus.provisional) {
        _etat = EtatPush.permissionRefusee;
        _message = 'Permission de notification refusée. Vous pouvez '
            'l’accorder dans les réglages du téléphone.';
        return;
      }
    } catch (e) {
      _etat = EtatPush.erreur;
      _message = 'Demande de permission impossible : $e';
      return;
    }

    // 3. Jeton. Sur iOS, le jeton APNs doit exister avant celui de FCM ;
    //    sur simulateur il reste nul — cas prévu, pas d'échec silencieux.
    try {
      final apns = await FirebaseMessaging.instance.getAPNSToken();
      if (apns == null) {
        debugPrint('[Push] jeton APNs indisponible (simulateur ?)');
      }
      _jeton = await FirebaseMessaging.instance.getToken();
    } catch (e) {
      _etat = EtatPush.erreur;
      _message = 'Récupération du jeton impossible : $e';
      return;
    }

    if (_jeton == null) {
      _etat = EtatPush.erreur;
      _message = 'FCM n’a renvoyé aucun jeton d’appareil.';
      return;
    }

    _etat = EtatPush.jetonObtenu;
    _message = null;
    await _transmettreLeJeton(_jeton!);

    // 4. Écouteurs.
    _souscriptionJeton?.cancel();
    _souscriptionJeton =
        FirebaseMessaging.instance.onTokenRefresh.listen(_transmettreLeJeton);

    _souscriptionMessage?.cancel();
    _souscriptionMessage =
        FirebaseMessaging.onMessage.listen(_surMessageAuPremierPlan);

    _souscriptionOuverture?.cancel();
    _souscriptionOuverture =
        FirebaseMessaging.onMessageOpenedApp.listen(_surOuverture);

    // Message reçu alors que l'application était fermée.
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) _surOuverture(initial);
  }

  /// Enregistre le jeton auprès du backend.
  ///
  /// Appelé à chaque connexion réussie (inscription, identifiants, Google,
  /// vérification OTP) et au démarrage quand une session existe déjà. Sans
  /// jeton FCM il ne fait rien : c'est `initialiser()` ou `onTokenRefresh` qui
  /// l'obtient.
  ///
  /// Ne lève jamais : un échec est retenté plus tard, jamais remonté à
  /// l'utilisateur comme une erreur bloquante.
  Future<void> enregistrerJetonApresConnexion() async {
    final jeton = _jeton;
    if (jeton == null || jeton.isEmpty) return;
    // Un jeton déjà accepté par le serveur n'est pas renvoyé à chaque
    // connexion : cela ne ferait que du trafic inutile.
    if (_jetonEnregistre) return;
    // Une connexion est un déclencheur légitime : le délai progressif, qui
    // existe pour ne pas marteler un backend froid depuis les rafraîchissements
    // de jeton, est remis à zéro. Sans cela, un utilisateur qui se reconnecte
    // attendrait jusqu'à une minute avant que son jeton parte.
    _aRetenter = false;
    _prochaineTentative = null;
    await _envoyerLeJeton(jeton);
  }

  /// Transmet le jeton au backend : `POST /api/me/push-token`.
  ///
  /// Trois cas réels, tous traités sans mentir sur le résultat :
  ///
  ///  * **aucune route configurée** ([ApiConfig.pushTokenEndpoint] nul) : le
  ///    jeton reste local et [enAttenteServeur] le signale ;
  ///  * **aucune session ouverte** : la route exige le JWT, l'envoi est reporté
  ///    à la connexion ([enAttenteDeConnexion]) ;
  ///  * **envoi effectué** : seul un 2xx confirme l'enregistrement. Un 401/403
  ///    ramène au cas précédent, toute autre réponse ou exception réseau
  ///    déclenche une nouvelle tentative avec un délai progressif.
  ///
  /// Un backend Render endormi met 10 à 30 secondes à répondre : le délai
  /// appliqué est celui de [ApiConfig.requestTimeout], et l'échec n'est jamais
  /// définitif.
  Future<void> _transmettreLeJeton(String jeton) async {
    if (jeton.isEmpty) return;
    // Un jeton déjà confirmé n'est pas renvoyé à chaque réveil de
    // l'application : un seul enregistrement par jeton, plus un nouvel envoi
    // quand FCM en fournit un différent ou qu'une tentative a échoué.
    if (_jeton == jeton && _jetonEnregistre && !_aRetenter) return;
    await _envoyerLeJeton(jeton);
  }

  Future<void> _envoyerLeJeton(String jeton) async {
    _jeton = jeton;

    // Un envoi est déjà en cours (démarrage à froid : le jeton arrive pendant
    // que la session est vérifiée). On ne double pas la requête.
    if (_envoiEnCours) return;

    const endpoint = ApiConfig.pushTokenEndpoint;
    if (endpoint == null || endpoint.isEmpty) {
      _jetonEnregistre = false;
      _enAttenteDeConnexion = false;
      debugPrint('[Push] jeton obtenu mais aucune route d\'enregistrement '
          'configurée : voir ApiConfig.pushTokenEndpoint');
      return;
    }

    // Respect du délai progressif : un backend froid ne doit pas être martelé.
    final prochaine = _prochaineTentative;
    if (_aRetenter && prochaine != null && DateTime.now().isBefore(prochaine)) {
      return;
    }

    final jwt = await _jetonDeSession();
    if (jwt == null || jwt.isEmpty) {
      // Pas de session : la route /api/me/... renverrait 401. On garde le
      // jeton et on le renverra à la connexion.
      _jetonEnregistre = false;
      _enAttenteDeConnexion = true;
      // L'attente porte sur la session, pas sur un délai : aucune raison de
      // faire attendre l'envoi une fois l'utilisateur connecté.
      _aRetenter = false;
      _prochaineTentative = null;
      debugPrint('[Push] jeton conservé localement : aucune session ouverte, '
          'il sera transmis à la connexion.');
      return;
    }

    _tentatives++;
    _envoiEnCours = true;
    try {
      final client = _client ?? http.Client();
      try {
        final reponse = await client
            .post(
              Uri.parse('${ApiConfig.baseUrl}$endpoint'),
              headers: <String, String>{
                ...ApiConfig.headers,
                'Authorization': 'Bearer $jwt',
              },
              body: jsonEncode(<String, String>{
                'fcmToken': jeton,
                'platform': _plateforme(),
              }),
            )
            .timeout(ApiConfig.requestTimeout);

        if (reponse.statusCode >= 200 && reponse.statusCode < 300) {
          _jetonEnregistre = true;
          _enAttenteDeConnexion = false;
          _aRetenter = false;
          _tentatives = 0;
          _prochaineTentative = null;
          debugPrint('[Push] jeton enregistré côté serveur '
              '(HTTP ${reponse.statusCode}).');
          return;
        }

        if (reponse.statusCode == 401 || reponse.statusCode == 403) {
          // Session refusée : même effet qu'une absence de jeton de session.
          _jetonEnregistre = false;
          _enAttenteDeConnexion = true;
          _aRetenter = true;
          debugPrint('[Push] jeton refusé (HTTP ${reponse.statusCode}) : '
              'session invalide, nouvel envoi à la connexion.');
          return;
        }

        _jetonEnregistre = false;
        _aRetenter = true;
        _planifierLaProchaineTentative();
        debugPrint('[Push] enregistrement du jeton refusé '
            '(HTTP ${reponse.statusCode}).');
      } finally {
        // Un client créé ici est fermé ; celui des tests est laissé intact.
        if (_client == null) client.close();
      }
    } catch (e) {
      _jetonEnregistre = false;
      _aRetenter = true;
      _planifierLaProchaineTentative();
      debugPrint('[Push] enregistrement du jeton impossible : $e');
    } finally {
      _envoiEnCours = false;
    }
  }

  /// Révoque le jeton auprès du serveur : `DELETE /api/me/push-token`.
  ///
  /// À appeler AVANT la suppression du JWT local : la route est authentifiée,
  /// et un jeton encore enregistré après une déconnexion ferait arriver des
  /// notifications poussées sur un appareil qui n'est plus connecté à ce
  /// compte.
  ///
  /// Effort de bonne volonté, conformément au besoin réel :
  ///   * ne lève jamais, quoi que réponde le réseau ;
  ///   * ne bloque pas au-delà de [ApiConfig.pushRevokeTimeout] (10 s), bien
  ///     moins que le délai des appels ordinaires : la déconnexion passe avant
  ///     la propreté du serveur ;
  ///   * n'envoie rien si le serveur n'a jamais confirmé ce jeton (il n'y a
  ///     alors rien à révoquer), ni si l'utilisateur n'est pas connecté ;
  ///   * un échec est journalisé, jamais affiché comme une erreur : le jeton
  ///     local est supprimé dans tous les cas et la session expire côté
  ///     serveur.
  ///
  /// Renvoie `true` seulement si le serveur a confirmé la révocation.
  Future<bool> revoquerJeton() async {
    final jeton = _jeton;
    if (jeton == null || jeton.isEmpty) return false;
    if (!_jetonEnregistre) {
      debugPrint('[Push] aucune révocation à envoyer : le serveur n\'a pas '
          'confirmé ce jeton.');
      return false;
    }

    const endpoint = ApiConfig.pushTokenEndpoint;
    if (endpoint == null || endpoint.isEmpty) return false;

    final jwt = await _jetonDeSession();
    if (jwt == null || jwt.isEmpty) {
      debugPrint('[Push] révocation impossible : plus de session ouverte.');
      // Rien n'est enregistré côté serveur sans session valide : l'état local
      // est remis à plat pour ne pas annoncer un enregistrement qui n'existe
      // plus.
      _jetonEnregistre = false;
      return false;
    }

    try {
      final client = _client ?? http.Client();
      try {
        final reponse = await client
            .delete(
              Uri.parse('${ApiConfig.baseUrl}$endpoint'),
              headers: <String, String>{
                ...ApiConfig.headers,
                'Authorization': 'Bearer $jwt',
              },
              // Le jeton révoqué est nommé explicitement : le serveur peut
              // vérifier qu'il supprime bien celui de cet appareil, et non le
              // dernier enregistré pour ce compte.
              body: jsonEncode(<String, String>{'fcmToken': jeton}),
            )
            .timeout(ApiConfig.pushRevokeTimeout);

        if (reponse.statusCode >= 200 && reponse.statusCode < 300) {
          _jetonEnregistre = false;
          _enAttenteDeConnexion = false;
          _aRetenter = false;
          debugPrint('[Push] jeton révoqué côté serveur '
              '(HTTP ${reponse.statusCode}).');
          return true;
        }

        // 404 : le serveur ne connaît déjà pas ce jeton. Rien à révoquer, donc
        // l'état local est remis à plat au lieu de laisser croire à un jeton
        // enregistré.
        if (reponse.statusCode == 404) {
          _jetonEnregistre = false;
          debugPrint('[Push] jeton déjà absent côté serveur (HTTP 404).');
          return false;
        }

        debugPrint('[Push] révocation du jeton refusée '
            '(HTTP ${reponse.statusCode}).');
        return false;
      } finally {
        if (_client == null) client.close();
      }
    } catch (e) {
      debugPrint('[Push] révocation du jeton impossible : $e');
      return false;
    }
  }

  /// JWT de session, ou `null` si l'utilisateur n'est pas connecté.
  ///
  /// Le service d'authentification est créé ici, au moment de l'appel, et non
  /// au démarrage (voir [_authService]).
  Future<String?> _jetonDeSession() async {
    try {
      final service = _authService ?? AuthService();
      return await service.getToken();
    } catch (e) {
      debugPrint('[Push] jeton de session illisible : $e');
      return null;
    }
  }

  /// `'android'` ou `'ios'`, comme attendu par le backend.
  ///
  /// Toute autre plateforme n'a pas de push natif ici (le web utilise
  /// `web_notification_service.dart`) et ne transmet donc jamais de jeton.
  String _plateforme() {
    if (kIsWeb) return 'web';
    try {
      if (Platform.isIOS) return 'ios';
      if (Platform.isAndroid) return 'android';
    } catch (_) {
      // `Platform` n'existe pas sur toutes les cibles : le cas est prévu.
    }
    return 'inconnue';
  }

  /// Délai progressif : 5 s, 15 s, 30 s, puis 60 s au maximum.
  void _planifierLaProchaineTentative() {
    const delais = <int>[5, 15, 30, 60];
    final index = (_tentatives - 1).clamp(0, delais.length - 1);
    _prochaineTentative = DateTime.now().add(Duration(seconds: delais[index]));
  }

  /// Notification reçue alors que l'application est au premier plan :
  /// FCM ne l'affiche pas, l'application s'en charge.
  void _surMessageAuPremierPlan(RemoteMessage message) {
    final notification = message.notification;
    final donnees = message.data;
    // Un message purement « données » n'a ni titre ni corps : on retombe sur
    // les champs du payload, à défaut sur un libellé générique.
    NotificationService.instance.show(
      messageId: message.messageId ??
          donnees['messageId'] as String? ??
          'fcm-${DateTime.now().microsecondsSinceEpoch}',
      title: notification?.title ??
          donnees['title'] as String? ??
          'Nouveau message',
      body: notification?.body ?? donnees['body'] as String? ?? '',
      conversationId: donnees['conversationId'] as String? ?? '',
    );
  }

  /// L'utilisateur a touché une notification.
  void _surOuverture(RemoteMessage message) {
    final conversationId = message.data['conversationId'] as String?;
    if (conversationId == null) return;
    final rappel = NotificationService.instance.onNotificationTap;
    if (rappel != null) rappel(conversationId);
  }

  void dispose() {
    _souscriptionJeton?.cancel();
    _souscriptionMessage?.cancel();
    _souscriptionOuverture?.cancel();
    _souscriptionJeton = null;
    _souscriptionMessage = null;
    _souscriptionOuverture = null;
  }

  /// Réinitialise l'état — utilisé par les tests.
  void reinitialiserPourTest() {
    _etat = EtatPush.nonTente;
    _jeton = null;
    _message = null;
    _enAttenteServeurBrut = false;
    _jetonEnregistre = false;
    _enAttenteDeConnexion = false;
    _aRetenter = false;
    _tentatives = 0;
    _prochaineTentative = null;
    _envoiEnCours = false;
  }

  /// Résumé lisible, destiné à l'écran de réglages.
  ///
  /// Chaque libellé décrit un état vérifiable, jamais un espoir : un jeton non
  /// confirmé par le serveur n'est pas annoncé comme actif, et la cause exacte
  /// de l'attente est nommée.
  String resume() {
    switch (_etat) {
      case EtatPush.jetonObtenu:
        if (_jetonEnregistre) {
          return 'Jeton enregistré côté serveur : notifications à distance '
              'actives.';
        }
        if (enAttenteServeur) {
          if (!ApiConfig.hasPushTokenEndpoint) {
            return 'Jeton prêt : en attente d’un endpoint serveur pour '
                'l’enregistrer.';
          }
          if (_enAttenteDeConnexion) {
            return 'Jeton prêt : il sera enregistré dès votre connexion.';
          }
          return 'Jeton prêt : l’enregistrement côté serveur n’est pas '
              'confirmé, un nouvel envoi est prévu.';
        }
        return 'Notifications à distance actives.';
      case EtatPush.configurationAbsente:
        return 'Firebase non configuré : notifications à distance '
            'indisponibles.';
      case EtatPush.permissionRefusee:
        return 'Permission refusée dans les réglages du téléphone.';
      case EtatPush.erreur:
        return _message ?? 'Notifications indisponibles.';
      case EtatPush.nonTente:
        return 'Notifications non initialisées.';
    }
  }
}
