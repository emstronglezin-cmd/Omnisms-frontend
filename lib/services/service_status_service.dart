import 'dart:convert';

import 'package:flutter/foundation.dart'
    show debugPrint, kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:http/http.dart' as http;

import '../config/api_config.dart';

/// État de service renvoyé par la route publique `GET /api/status`.
///
/// Cette route ne transporte aucun secret : elle dit seulement si le service
/// est en maintenance et, le cas échéant, le message à afficher.
class EtatService {
  const EtatService({
    required this.maintenanceActive,
    this.message = '',
    this.fin,
    this.plateformesBloquees = const <String>[],
  });

  /// État neutre : aucune maintenance, l'application s'ouvre normalement.
  const EtatService.normal()
    : maintenanceActive = false,
      message = '',
      fin = null,
      plateformesBloquees = const <String>[];

  final bool maintenanceActive;

  /// Message affiché à l'utilisateur, écrit par l'administrateur.
  final String message;

  /// Fin de maintenance annoncée, purement indicative.
  final DateTime? fin;

  /// Plateformes visées (`android`, `ios`, `web`). Liste vide = toutes.
  final List<String> plateformesBloquees;

  /// Cette plateforme doit-elle afficher l'écran d'information ?
  bool bloquePour(String plateforme) {
    if (!maintenanceActive) return false;
    if (plateformesBloquees.isEmpty) return true;
    return plateformesBloquees.contains(plateforme);
  }
}

/// Lecture de l'état de service auprès du backend.
///
/// ## Règle : échec ouvert
///
/// Une erreur réseau, un délai dépassé, une route absente (404) ou une réponse
/// illisible renvoient `null`. L'appelant traite `null` comme « service
/// normal » : une panne de la route d'état ne doit jamais empêcher l'accès à la
/// messagerie. Seule une réponse explicite `maintenance.enabled = true` bloque.
///
/// Ce service ne lève jamais.
class ServiceStatusService {
  ServiceStatusService({http.Client? client, Duration? delai}) {
    _client = client;
    _delai = delai ?? const Duration(seconds: 8);
  }

  late final http.Client? _client;
  late final Duration _delai;

  /// Interprète une charge JSON. Fonction pure : testable sans réseau.
  static EtatService interpreter(
    Object? charge, {
    String plateforme = 'android',
  }) {
    if (charge is! Map<String, dynamic>) return const EtatService.normal();
    final maintenance = charge['maintenance'];
    if (maintenance is! Map<String, dynamic>) return const EtatService.normal();
    if (maintenance['enabled'] != true) return const EtatService.normal();

    final surfaces = <String>[];
    final brutes = maintenance['blockedSurfaces'];
    if (brutes is List) {
      for (final valeur in brutes) {
        if (valeur is String && valeur.isNotEmpty) surfaces.add(valeur);
      }
    }
    if (surfaces.isNotEmpty && !surfaces.contains(plateforme)) {
      return const EtatService.normal();
    }

    final texte = maintenance['message'];
    final message = texte is String && texte.trim().isNotEmpty
        ? texte.trim()
        : 'Le service est momentanément indisponible. Nous revenons très vite.';

    DateTime? fin;
    final finBrute = maintenance['endsAt'];
    if (finBrute is String && finBrute.isNotEmpty) {
      fin = DateTime.tryParse(finBrute)?.toLocal();
    }

    return EtatService(
      maintenanceActive: true,
      message: message.length > 400 ? message.substring(0, 400) : message,
      fin: fin,
      plateformesBloquees: surfaces,
    );
  }

  /// Plateforme courante, pour `blockedSurfaces`.
  static String get plateformeCourante {
    if (kIsWeb) return 'web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'android';
      case TargetPlatform.iOS:
        return 'ios';
      default:
        return 'web';
    }
  }

  /// Charge l'état. Renvoie `null` en cas d'échec (voir la règle d'échec ouvert).
  Future<EtatService?> charger() async {
    final client = _client ?? http.Client();
    try {
      final reponse = await client
          .get(
            Uri.parse('${ApiConfig.baseUrl}${ApiConfig.statusEndpoint}'),
            headers: const {'Accept': 'application/json'},
          )
          .timeout(_delai);

      if (reponse.statusCode < 200 || reponse.statusCode >= 300) {
        debugPrint(
          '[EtatService] HTTP ${reponse.statusCode} : service considéré normal',
        );
        return null;
      }
      final decode = jsonDecode(reponse.body);
      return interpreter(decode, plateforme: plateformeCourante);
    } catch (e) {
      debugPrint(
        '[EtatService] état indisponible ($e) : service considéré normal',
      );
      return null;
    } finally {
      if (_client == null) client.close();
    }
  }
}
