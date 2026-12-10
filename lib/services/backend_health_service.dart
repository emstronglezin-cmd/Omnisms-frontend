import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:http/http.dart' as http;

import '../config/api_config.dart';

/// État du backend, tel que l'application peut le constater.
///
/// Deux valeurs seulement, parce que ce sont les deux seules situations que le
/// client peut distinguer honnêtement : soit le serveur a répondu quelque chose
/// de reconnaissable, soit il n'a pas répondu dans le délai imparti.
enum EtatBackend {
  /// Le serveur a répondu : il est éveillé et joignable.
  prete,

  /// Aucune réponse exploitable dans le délai : serveur en veille (Render met 10
  /// à 30 secondes à sortir de veille), hors ligne, ou appareil sans réseau.
  injoignable,
}

/// Résultat d'une sonde, avec la cause exacte en clair.
class SanteBackend {
  const SanteBackend(this.etat, {this.details});

  final EtatBackend etat;

  /// Cause lisible (code HTTP, exception) : destinée aux journaux et à
  /// l'affichage, jamais inventée.
  final String? details;

  bool get prete => etat == EtatBackend.prete;
}

/// Sonde de disponibilité du backend OmniSMS.
///
/// ## Pourquoi ce service existe
///
/// Le backend tourne sur Render en offre gratuite : après une période
/// d'inactivité, le premier appel doit réveiller le conteneur, ce qui prend 10 à
/// 30 secondes. Sans sonde, cet attente se transforme en erreur visible sur le
/// premier écran venu, ou en interface figée qui ne dit rien.
///
/// La sonde sert à deux choses :
///   * **réveiller le serveur** pendant l'écran de démarrage, donc avant que
///     l'utilisateur ait saisi ses identifiants ;
///   * **dire la vérité** sur l'état du réseau, au lieu de laisser l'écran de
///     connexion échouer sans explication.
///
/// ## Ce qu'elle n'est pas
///
/// Ce n'est pas une vérification d'authentification ni une condition d'entrée
/// dans l'application : un backend injoignable n'empêche jamais d'ouvrir
/// l'écran de connexion (voir l'écran de démarrage, qui propose toujours de
/// continuer). La sonde ne lève jamais.
class BackendHealthService {
  BackendHealthService({http.Client? client}) {
    // Affectation dans le corps : Dart n'autorise pas `this._client` comme
    // paramètre nommé, le champ étant privé.
    _client = client;
  }

  /// Client injectable : les tests simulent un serveur froid, une panne ou une
  /// réponse inattendue sans aucun appel réseau.
  late final http.Client? _client;

  /// Sonde l'API et renvoie son état. Ne lève jamais.
  ///
  /// [tentative] sert uniquement aux journaux : elle permet de distinguer une
  /// première sonde d'une relance.
  Future<SanteBackend> sonder({int tentative = 1}) async {
    final client = _client ?? http.Client();
    try {
      final reponse = await client
          .get(
            Uri.parse('${ApiConfig.baseUrl}${ApiConfig.healthEndpoint}'),
            headers: ApiConfig.headers,
          )
          .timeout(ApiConfig.backendProbeTimeout);

      if (reponse.statusCode >= 200 && reponse.statusCode < 300) {
        // Un 200 qui n'est pas du JSON n'est pas notre backend : portail
        // captif, mandataire, page d'erreur d'hébergeur. Annoncer « prêt » dans
        // ce cas ferait échouer la connexion juste après, sans explication.
        if (_estDuJson(reponse.body)) {
          return SanteBackend(EtatBackend.prete,
              details: 'HTTP ${reponse.statusCode}');
        }
        debugPrint('[Backend] réponse non JSON (HTTP ${reponse.statusCode}) : '
            'le serveur joint n\'est pas l\'API OmniSMS.');
        return SanteBackend(EtatBackend.injoignable,
            details: 'réponse non reconnue (HTTP ${reponse.statusCode})');
      }

      debugPrint('[Backend] sonde $tentative : HTTP ${reponse.statusCode}');
      return SanteBackend(EtatBackend.injoignable,
          details: 'HTTP ${reponse.statusCode}');
    } catch (e) {
      debugPrint('[Backend] sonde $tentative impossible : $e');
      return SanteBackend(EtatBackend.injoignable,
          details: _causeLisible(e));
    } finally {
      // Un client créé ici est fermé ; celui des tests est laissé intact.
      if (_client == null) client.close();
    }
  }

  /// Sonde avec relances automatiques.
  ///
  /// [tentatives] est le nombre total d'essais (1 = aucune relance). Le délai
  /// entre deux essais est court : un serveur en veille répond dès qu'il est
  /// réveillé, il ne sert à rien d'attendre longtemps entre deux sondes.
  ///
  /// S'arrête dès la première réponse exploitable.
  Future<SanteBackend> sonderAvecRelances({
    int tentatives = 2,
    Duration delaiEntreTentatives = const Duration(seconds: 2),
  }) async {
    var derniere = const SanteBackend(EtatBackend.injoignable,
        details: 'sonde non exécutée');
    for (var i = 1; i <= tentatives; i++) {
      derniere = await sonder(tentative: i);
      if (derniere.prete) return derniere;
      if (i < tentatives) await Future<void>.delayed(delaiEntreTentatives);
    }
    return derniere;
  }

  /// Le corps est-il du JSON ? Test volontairement tolérant : un corps vide est
  /// accepté (certaines routes répondent 204), tout le reste doit se décoder.
  bool _estDuJson(String corps) {
    final net = corps.trim();
    if (net.isEmpty) return true;
    try {
      jsonDecode(net);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Traduit une exception en cause lisible, sans jamais exposer de détail
  /// technique inutile à l'utilisateur.
  String _causeLisible(Object e) {
    final texte = e.toString();
    if (texte.contains('TimeoutException')) return 'délai dépassé';
    if (texte.contains('SocketException') ||
        texte.contains('Failed host lookup')) {
      return 'serveur injoignable';
    }
    if (texte.contains('XMLHttpRequest') || texte.contains('CORS')) {
      return 'requête bloquée';
    }
    if (texte.contains('ClientException')) return 'connexion interrompue';
    return 'erreur réseau';
  }
}

