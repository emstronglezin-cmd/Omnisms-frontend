import 'package:flutter/material.dart';

import '../services/service_status_service.dart';

/// Écran d'information affiché quand le serveur déclare une maintenance.
///
/// Le texte vient du serveur (`GET /api/status`, champ `maintenance.message`) :
/// l'application n'invente aucun contenu et n'affiche aucune durée qui ne lui
/// aurait pas été communiquée.
class MaintenanceScreen extends StatelessWidget {
  const MaintenanceScreen({
    super.key,
    required this.etat,
    this.onReessayer,
    this.enVerification = false,
  });

  final EtatService etat;

  /// Relance la vérification auprès du serveur.
  final Future<void> Function()? onReessayer;

  /// Vrai pendant une nouvelle vérification : le bouton se désactive.
  final bool enVerification;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fin = etat.fin;

    return Scaffold(
      backgroundColor: const Color(0xFF070B16),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFFFB020).withValues(alpha: 0.14),
                    ),
                    child: const Icon(
                      Icons.build_circle_outlined,
                      size: 46,
                      color: Color(0xFFFFB020),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Maintenance en cours',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    etat.message,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: const Color(0xFFEAF0FF),
                      height: 1.5,
                    ),
                  ),
                  if (fin != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Retour prévu : ${_formaterDate(fin)}',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF9AA8C7),
                      ),
                    ),
                  ],
                  const SizedBox(height: 26),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: enVerification ? null : onReessayer,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: const Color(0xFF4F8CFF),
                        foregroundColor: Colors.white,
                      ),
                      child: Text(
                        enVerification ? 'Vérification…' : 'Réessayer',
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Vos messages restent enregistrés sur nos serveurs et seront '
                    'disponibles dès la réouverture.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF9AA8C7),
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formaterDate(DateTime date) {
    const jours = [
      'lundi',
      'mardi',
      'mercredi',
      'jeudi',
      'vendredi',
      'samedi',
      'dimanche',
    ];
    final heure = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '${jours[date.weekday - 1]} ${date.day}/${date.month} à ${heure}h$minute';
  }
}
