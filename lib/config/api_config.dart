/// Comment le frontend décide qu'une vérification OTP est exigée.
///
/// Le backend reste la SEULE source de vérité sur l'état de vérification
/// d'un compte : aucun de ces modes ne permet à l'application de déclarer
/// un numéro vérifié d'elle-même.
enum OtpPolicy {
  /// Suit la réponse du serveur : vérification exigée si et seulement si le
  /// backend le demande (`requiresOtp: true` ou `phoneVerified: false`).
  ///
  /// Mode par défaut : il n'impose jamais l'OTP à un compte que le serveur
  /// considère déjà vérifié, et ne bloque donc pas l'inscription si le
  /// backend n'a pas encore été mis à jour.
  followServer,

  /// Exige la vérification après chaque création de compte (inscription
  /// classique ou premier compte Google), même si le serveur a renvoyé un
  /// jeton. Le jeton renvoyé est alors traité comme un jeton D'ATTENTE :
  /// il n'ouvre aucune session et n'est jamais stocké comme jeton d'accès.
  ///
  /// ⚠️ À n'activer qu'APRÈS montage de `routes/otp.js` côté serveur,
  /// sinon l'inscription devient impossible (l'envoi de code échoue).
  alwaysAfterSignup,

  /// N'exige jamais la vérification (secours / incident serveur).
  disabled,
}

/// ApiConfig — Configuration centralisée du backend OmniSMS
///
/// Backend : https://omnisms-backend.onrender.com (Render free tier)
/// Render free tier : spin-down après inactivité → wakeup jusqu'à 50s
class ApiConfig {
  // ── URLs du backend ───────────────────────────────────────────
  static const String baseUrl = 'https://omnisms-backend.onrender.com';
  // Socket.IO uses https:// (not wss://) — the library handles the upgrade
  static const String wsUrl = 'https://omnisms-backend.onrender.com';

  // ── Endpoints API ─────────────────────────────────────────────
  static const String contactsEndpoint = '/api/contacts';
  static const String messagesEndpoint = '/api/messages';
  // Conversations list: GET /api/messages
  static const String conversationsEndpoint = '/api/messages';
  // Send message: POST /api/messages/send
  static const String sendMessageEndpoint = '/api/messages/send';
  // Groups: route mounted at /groups (NOT /api/groups)
  static const String groupsEndpoint = '/groups';
  static const String transcriptionEndpoint = '/api/transcription';

  // Paiement LeekPay (routes correctes)
  static const String paymentLeekpayEndpoint = '/api/payment/leekpay';

  static const String paymentStatusEndpoint = '/api/payment/user-status';

  static const String subscriptionEndpoint = '/api/user/status';
  // Auth
  static const String authRegisterEndpoint = '/api/auth/register';
  static const String authLoginEndpoint = '/api/auth/login';
  static const String authMeEndpoint = '/api/auth/me';

  // ── Vérification du numéro de téléphone par OTP ────────────────
  //
  // Contrat RÉEL, relevé dans le backend (`routes/otp.js` +
  // `services/otpService.js`) — aucun champ inventé ici :
  //
  //   POST /api/auth/send-otp    body { phone, userId? }
  //      200 → { success: true,  message, phone, devCode? }
  //      429 → { success: false, code: 'OTP_COOLDOWN', cooldown (secondes) }
  //      400 → { success: false, code: 'VALIDATION_ERROR' | 'OTP_SEND_FAILED' }
  //
  //   POST /api/auth/verify-otp  body { phone, code, userId? }
  //      200 → { success: true, token, phoneVerified: true, user }
  //      400 → { code: 'OTP_INVALID',    triesRemaining }
  //      410 → { code: 'OTP_EXPIRED' }
  //      429 → { code: 'OTP_MAX_TRIES' }
  //      404 → { code: 'OTP_NOT_FOUND' }
  //
  // ⚠️ ÉTAT RÉEL DU BACKEND (vérifié le 21/10/2026) : `routes/otp.js`
  // n'est monté NULLE PART (`server.js` : « OTP routes supprimées —
  // inscription directe sans OTP ») et `POST /api/auth/register` crée
  // l'utilisateur avec `phoneVerified: true` en dur.
  // Tant que le backend n'a pas évolué, ces deux endpoints répondent donc
  // 404 : le frontend ÉCHOUE FERMÉ (message « service indisponible ») et ne
  // valide jamais un numéro de sa propre initiative.
  static const String authSendOtpEndpoint = '/api/auth/send-otp';
  static const String authVerifyOtpEndpoint = '/api/auth/verify-otp';

  /// Longueur du code : le backend génère 6 chiffres
  /// (`services/otpService.js`, `OTP_LENGTH = 6`) et accepte 4 à 8.
  static const int otpCodeLength = 6;

  /// Délai minimum entre deux envois (`OTP_COOLDOWN_MS` = 60 s).
  static const int otpResendCooldownSeconds = 60;

  /// Durée de validité d'un code (`OTP_TTL_MS` = 10 minutes).
  static const int otpValiditySeconds = 600;

  /// Politique d'exigence de la vérification OTP côté client.
  ///
  /// Voir [OtpPolicy] pour le détail. La valeur par défaut suit le serveur :
  /// c'est le backend qui reste seul juge de l'état de vérification d'un
  /// compte — jamais l'écran affiché par l'application.
  static const OtpPolicy otpPolicy = OtpPolicy.followServer;

  // ── Profil (mêmes routes que la PWA — public/app.js) ────────
  // GET    /api/me           → profil courant
  // PUT    /api/me/profile   → mise à jour (name, username, phone, email, password)
  // POST   /api/me/avatar    → upload photo (multipart, champ « avatar »)
  // DELETE /api/me           → suppression du compte
  static const String meEndpoint = '/api/me';
  // ── Conformité App Store / confidentialité ──────────────────
  /// URL publique de la politique de confidentialité.
  ///
  /// ⚠️ À RENSEIGNER AVANT TOUTE SOUMISSION APP STORE : Apple exige une
  /// politique de confidentialité accessible depuis l'application (règle
  /// 5.1.1) et depuis App Store Connect.
  ///
  /// Page statique `public/privacy-policy.html`, servie par le projet Vercel
  /// `omnisms-frontend` sur la route `/privacy-policy` (voir `vercel.json`).
  /// Elle n'est en ligne qu'après un déploiement en production.
  static const String privacyPolicyUrl =
      'https://omnisms-frontend-drab.vercel.app/privacy-policy';

  /// Vrai si une politique de confidentialité est publiée.
  static bool get hasPrivacyPolicy =>
      privacyPolicyUrl.startsWith('https://');

  // ── Gestion de l'abonnement hors de l'application ────────────────────────
  /// Site web où l'abonnement Premium se gère.
  ///
  /// Utilisé uniquement par les binaires soumis aux magasins (voir
  /// `kStoreBuild` dans `lib/config/build_flags.dart`) : leurs règles
  /// interdisent d'y vendre un abonnement numérique via un paiement externe.
  /// L'écran affiche alors l'état réel du compte, lu sur le serveur, et un
  /// lien vers ce site. Aucun prix et aucune incitation à l'achat ne sont
  /// affichés dans l'application.
  ///
  /// Valeur vérifiée en ligne à la date de ce changement : le site publié est
  /// bien celui-ci. `omnisms.app` ne résout pas encore (aucun enregistrement
  /// DNS) et n'est donc pas utilisé : l'application ne livre aucun lien mort.
  /// Quand le domaine définitif existera, il suffira de remplacer cette
  /// constante.
  static const String premiumManagementUrl =
      'https://omnisms-frontend-drab.vercel.app/';

  /// Vrai si l'URL de gestion de l'abonnement est renseignée.
  static bool get hasPremiumManagementUrl =>
      premiumManagementUrl.startsWith('https://');

  /// Hôte affiché à l'utilisateur (jamais l'URL complète, plus lisible).
  static String get premiumManagementHost =>
      Uri.parse(premiumManagementUrl).host;

  // ── Suppression du compte (conformité Google Play / App Store) ──
  // Le backend expose un parcours complet dans `routes/accountDeletion.js`,
  // monté sur /api/account :
  //   POST /api/account/delete      → suppression depuis l'application
  //                                   (jeton requis) : anonymisation des
  //                                   données personnelles, journal d'audit,
  //                                   révocation des jetons et purge
  //                                   définitive après 30 jours.
  //   GET  /api/account/web         → page publique de suppression, utilisable
  //                                   même sans accès à l'application.
  // Ces deux chemins sont exigés par Google Play pour les comptes créés
  // depuis l'application ; ils existent réellement côté serveur.
  static const String accountDeleteEndpoint = '/api/account/delete';
  static const String accountWebEndpoint = '/api/account/web';

  /// URL publique de la page web de suppression de compte.
  static String get accountWebUrl => '$baseUrl$accountWebEndpoint';

  // ── Notifications push ──────────────────────────────────────────────────
  /// Enregistrement du jeton d'appareil d'un utilisateur connecté.
  ///
  /// Contrat serveur :
  ///   POST   /api/me/push-token   { fcmToken, platform: 'android' | 'ios' }
  ///   DELETE /api/me/push-token   (jeton courant, à la déconnexion)
  ///
  /// Les deux verbes portent sur la même route : seule la méthode change.
  ///
  /// La valeur reste nullable à dessein. [PushService] ne transmet rien tant
  /// qu'elle est `null` et le signale explicitement ([PushService.enAttenteServeur])
  /// au lieu de faire croire à un enregistrement : une route retirée ou renommée
  /// côté serveur dégrade donc l'application sans jamais mentir à l'utilisateur.
  // Le type nullable est volontaire : c'est lui qui permet de retirer la route
  // sans supprimer la constante, le service push sachant alors le signaler.
  // ignore: unnecessary_nullable_for_final_variable_declarations
  static const String? pushTokenEndpoint = '/api/me/push-token';

  /// Vrai si une route d'enregistrement du jeton est configurée.
  static bool get hasPushTokenEndpoint =>
      pushTokenEndpoint != null && pushTokenEndpoint!.isNotEmpty;

  /// Délai de la révocation du jeton à la déconnexion : `DELETE` sur la même
  /// route, avec le JWT encore présent.
  ///
  /// Volontairement court, et bien plus court que [requestTimeout] : la
  /// révocation est un effort de bonne volonté qui ne doit jamais retarder la
  /// déconnexion de l'utilisateur. Au-delà de ce délai, le jeton local est
  /// supprimé quand même et le serveur purgera le jeton à l'expiration de la
  /// session.
  static const Duration pushRevokeTimeout = Duration(seconds: 10);

  // ── Passerelle SMS ─────────────────────────────────────────────────────
  // État public du service de passerelle (transport INfiniReach).
  // Route montée côté serveur sur /api/webhooks (sms.gateway.inbound.js).
  static const String gatewayStatusEndpoint =
      '/api/webhooks/sms-gateway/status';

  static const String meProfileEndpoint = '/api/me/profile';
  static const String meAvatarEndpoint = '/api/me/avatar';

  // ── Audio (messages vocaux + transcription) ─────────────────
  // POST /api/audio/upload            → { id, url, duration, durationFormatted }
  // POST /api/audio/transcribe/:msgId → lance la transcription
  // GET  /api/audio/:msgId            → { transcriptionStatus, transcription }
  static const String audioUploadEndpoint = '/api/audio/upload';
  static String audioTranscribeEndpoint(String messageId) =>
      '/api/audio/transcribe/$messageId';
  static String audioMessageEndpoint(String messageId) =>
      '/api/audio/$messageId';

  // ── Contacts ────────────────────────────────────────────────
  static const String contactsSyncEndpoint = '/api/contacts/sync';
  static const String contactsAddEndpoint = '/api/contacts/add';
  static String contactByPhoneEndpoint(String phone) =>
      '/api/contacts/${Uri.encodeComponent(phone)}';
  static String contactCheckEndpoint(String phone) =>
      '/api/contacts/check/${Uri.encodeComponent(phone)}';

  // ── Paiement (fallback polling quand le webhook tarde) ───────
  static String paymentPollEndpoint(String checkoutId) =>
      '/api/payment/poll/${Uri.encodeComponent(checkoutId)}';

  // ── Google Auth (contrat backend : docs/GOOGLE_AUTH_FLUTTER.md) ──
  // 1. GET  /api/auth/google                  → ouverture dans le navigateur système
  //    (redirige vers Google, puis vers le deep link Flutter avec un code à usage unique)
  static const String authGoogleStartEndpoint = '/api/auth/google';
  // 2. POST /api/auth/google/exchange         → { code } → { token, user }
  static const String authGoogleExchangeEndpoint = '/api/auth/google/exchange';
  // 3. POST /api/auth/google/contacts/authorize (Bearer requis)
  //    → { authorizationUrl, redirectUri, scope }
  static const String googleContactsAuthorizeEndpoint =
      '/api/auth/google/contacts/authorize';
  // 4. POST /api/contacts/google/import (Bearer requis) → compteurs d'import
  static const String googleContactsImportEndpoint =
      '/api/contacts/google/import';

  // ── Deep links Flutter (définis par le backend) ───────────────
  // Schéma enregistré dans AndroidManifest.xml / Info.plist.
  static const String googleDeepLinkScheme = 'omnisms';
  static const String googleLoginCallbackPath = '/auth/google/callback';
  static const String googleContactsCallbackPath =
      '/auth/google/contacts/callback';

  // ── Hôtes HTTPS autorisés à porter un retour OAuth ───────────
  //
  // Le backend choisit la cible du retour après consentement Google :
  //   • variante « app » (défaut, sans `?target=web`)
  //       → GOOGLE_FLUTTER_REDIRECT_URI
  //   • variante « web » (`?target=web`)
  //       → GOOGLE_FLUTTER_REDIRECT_URI_WEB
  //
  // En production, GOOGLE_FLUTTER_REDIRECT_URI pointe aujourd'hui vers la
  // PWA Vercel (`https://omnisms-frontend-drab.vercel.app/`) : le retour
  // atterrit donc dans le navigateur, pas dans l'APK. L'APK revendique ces
  // hôtes via Android App Links (AndroidManifest, autoVerify) pour récupérer
  // le code au lieu d'ouvrir la PWA.
  //
  // Ces hôtes servent UNIQUEMENT à reconnaître un callback, et seulement
  // pendant un flux Google ouvert par l'application : aucun autre lien
  // (même porteur d'un paramètre `code`) n'est détourné.
  // Hôtes HTTPS autorisés à porter un retour OAuth.
  //
  // ⚠️ Constat de production (23/10/2026) : `GET /api/auth/google` (endpoint
  // utilisé par l'APK, sans `?target=web`) renvoie aujourd'hui
  //   redirect_uri = https://omnisms-backend.onrender.com/api/auth/google/callback
  // c'est-à-dire le callback WEB : la variable GOOGLE_FLUTTER_REDIRECT_URI
  // n'est pas renseignée côté serveur. Le navigateur reste donc sur le
  // domaine du backend et l'APK ne reçoit jamais le code.
  // L'hôte du backend est ajouté par mesure défensive : si le serveur y
  // renvoyait un code, le lien serait reconnu. La correction réelle est côté
  // serveur (GOOGLE_FLUTTER_REDIRECT_URI=omnisms://auth/google/callback).
  //
  // Deux hôtes ont été RETIRÉS de cette liste : `omnisms.vercel.app` (aucun
  // déploiement Vercel, HTTP 404 DEPLOYMENT_NOT_FOUND) et `omnisms.onrender.com`
  // (HTTP 404). Un hôte qui n'existe pas ne peut porter aucun retour OAuth : le
  // garder dans une liste d'autorisation, c'est entretenir une configuration qui
  // ne correspond à rien de réel, et revendiquer un domaine mort dans le
  // manifeste Android fait échouer la vérification des App Links.
  static const List<String> googleCallbackHosts = <String>[
    'omnisms-frontend-drab.vercel.app',
    // Hôte réel de l'API : voir le commentaire ci-dessus.
    'omnisms-backend.onrender.com',
  ];

  /// `true` si [host] est autorisé à porter un retour OAuth Google.
  static bool isGoogleCallbackHost(String? host) {
    if (host == null || host.isEmpty) return false;
    final normalized = host.toLowerCase().split(':').first;
    return googleCallbackHosts
        .any((allowed) => allowed.toLowerCase() == normalized);
  }

  // ── Headers par défaut ────────────────────────────────────────
  static Map<String, String> get headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  static Map<String, String> get defaultHeaders => headers;

  // ── Groupes (routes montées à /groups, pas /api/groups) ──────
  static String groupMembersEndpoint(String groupId) => '/groups/$groupId/members';
  static String groupMessagesEndpoint(String groupId) => '/groups/$groupId/messages';
  static String groupAdminEndpoint(String groupId) => '/groups/$groupId/admin';
  static String groupAvatarEndpoint(String groupId) => '/groups/$groupId/avatar';

  // ── Résolution d'URL média ────────────────────────────────────
  /// Le backend renvoie parfois des chemins relatifs (/uploads/audio/…).
  /// Dans ce cas on les préfixe avec l'URL du backend, exactement comme
  /// le fait la PWA (public/app.js — renderAudioMessage / uploadVoiceMessage).
  static String resolveMediaUrl(String? url) {
    if (url == null || url.isEmpty) return '';
    if (url.startsWith('data:') ||
        url.startsWith('http://') ||
        url.startsWith('https://')) {
      return url;
    }
    if (url.startsWith('/') && !url.startsWith('//')) {
      return '$baseUrl$url';
    }
    return url;
  }

  // ── Timeouts ──────────────────────────────────────────────────
  // Render free tier peut prendre jusqu'à 50s pour se réveiller
  static const Duration requestTimeout = Duration(seconds: 60);
  static const Duration connectionTimeout = Duration(seconds: 60);
  // Premier appel après inactivité (wakeup)
  static const Duration wakeupTimeout = Duration(seconds: 70);

  /// Route de santé du backend, sans authentification.
  ///
  /// Vérifiée en ligne à la date de ce changement : `GET {baseUrl}/health`
  /// répond 200 avec un corps JSON (`status`, `uptime`, `checks`). La racine
  /// répond aussi, mais `/health` est la route prévue pour cet usage et ne
  /// dépend d'aucun jeton.
  static const String healthEndpoint = '/health';

  /// État public du service (maintenance, annonce en cours).
  ///
  /// Contrat : `GET /api/status` → `{ maintenance: { enabled, message,
  /// startsAt, endsAt, blockedSurfaces }, announcement: {...}, minVersions }`.
  /// Voir `docs/PROMPT_BACKEND_ADMIN_MAINTENANCE.md`.
  ///
  /// ⚠️ Tant que le backend n'expose pas cette route, elle répond 404 : le
  /// client traite TOUTE erreur comme « service normal » (échec ouvert) et
  /// l'application s'ouvre normalement. Aucune livraison du frontend n'est
  /// nécessaire le jour où la route apparaît.
  static const String statusEndpoint = '/api/status';

  /// Délai d'une sonde de disponibilité du backend (écran de démarrage).
  ///
  /// Render, en offre gratuite, met 10 à 30 secondes à réveiller un conteneur
  /// endormi. Une sonde doit donc laisser ce temps-là, sans pour autant
  /// immobiliser le démarrage pendant une minute : 35 secondes, soit la fenêtre
  /// de réveil annoncée plus la marge de négociation TLS.
  ///
  /// Une sonde en échec est relancée (voir `BackendHealthService.sonderAvecRelances`) :
  /// deux tentatives couvrent 70 secondes, exactement la fenêtre de
  /// [wakeupTimeout] déjà appliquée aux appels critiques.
  static const Duration backendProbeTimeout = Duration(seconds: 35);
}
