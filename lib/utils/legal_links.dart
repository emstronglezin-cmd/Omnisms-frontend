import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/api_config.dart';

/// Ouvre la politique de confidentialité publiée sur le web, dans le
/// navigateur externe du téléphone.
///
/// En cas d'échec (aucun navigateur, plateforme indisponible), l'adresse est
/// affichée pour que l'utilisateur puisse la saisir lui-même.
Future<void> ouvrirPolitiqueConfidentialite(BuildContext context) async {
  final messager = ScaffoldMessenger.of(context);
  var ouvert = false;
  try {
    ouvert = await launchUrl(
      Uri.parse(ApiConfig.privacyPolicyUrl),
      mode: LaunchMode.externalApplication,
    );
  } catch (e) {
    debugPrint('[Légal] ouverture du navigateur impossible : $e');
  }
  if (!ouvert) {
    messager.showSnackBar(
      const SnackBar(
        content: Text(
          'Impossible d’ouvrir le navigateur. Adresse : '
          '${ApiConfig.privacyPolicyUrl}',
        ),
      ),
    );
  }
}
