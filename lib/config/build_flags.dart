import 'package:flutter/foundation.dart' show kIsWeb;

/// Drapeaux de compilation d'OmniSMS.
///
/// ## `kStoreBuild` : binaires soumis aux magasins d'applications
///
/// Google Play (règles « Google Play Payments », sections 2 et 4) et l'App
/// Store (App Review Guidelines 3.1.1) interdisent de vendre, depuis
/// l'application, un abonnement qui débloque des fonctionnalités numériques au
/// moyen d'un système de paiement externe. Le parcours OmniSMS ouvre la page
/// LeekPay / SaaSPay dans le navigateur : il est donc interdit dans un binaire
/// soumis, et aucune page intermédiaire ne le rendrait conforme.
///
/// Les programmes de facturation alternative de Google Play couvrent l'EEE, le
/// Royaume-Uni, l'Australie, le Brésil, l'Indonésie, le Japon, l'Afrique du
/// Sud, la Corée du Sud et l'Inde ; le marché visé n'en fait pas partie. Côté
/// Apple, le droit « External Link Account » est réservé aux applications de
/// lecture et exclut explicitement les services de personne à personne : une
/// messagerie n'y est pas éligible.
///
/// Le code du parcours de paiement n'est pas supprimé pour autant : la cible
/// web et les builds internes l'utilisent encore. Quand ce drapeau est vrai,
/// l'écran d'abonnement bascule sur une version strictement informative
/// (aucun prix, aucun bouton d'achat, aucune incitation), qui affiche l'état
/// réel du compte lu sur le serveur et renvoie vers le site web.
///
/// ## Valeur effective
///
/// * **Vraie par défaut sur mobile** : c'est la configuration soumise aux
///   magasins, donc le comportement sûr par défaut. Un build de store ne peut
///   pas exposer un parcours d'achat par accident.
/// * **Toujours fausse sur le web** (`kIsWeb`) : cette cible n'est pas soumise
///   aux règles des magasins et conserve le parcours complet. La PWA du
///   répertoire `public/` est un site JavaScript distinct, qui ne dépend pas de
///   ce drapeau et n'est pas modifié.
/// * **Build interne** : `flutter run --dart-define=OMNISMS_STORE_BUILD=false`
///   rétablit le parcours complet sur mobile, pour les tests hors magasin.
const bool kStoreBuild =
    bool.fromEnvironment('OMNISMS_STORE_BUILD', defaultValue: true) && !kIsWeb;

/// Vrai si un parcours de paiement est autorisé dans l'application sur cette
/// cible. Complément exact de [kStoreBuild] : les deux ne peuvent jamais être
/// vrais ensemble.
const bool kPaiementDansAppAutorise = !kStoreBuild;

/// Nom du drapeau de compilation, pour les écrans de diagnostic et les tests.
const String kStoreBuildFlagName = 'OMNISMS_STORE_BUILD';
