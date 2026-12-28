import 'package:flutter/material.dart';

import '../../services/service_status_service.dart';
import '../../screens/maintenance_screen.dart';

/// Enveloppe l'application entière et affiche l'écran de maintenance quand le
/// serveur le demande.
///
/// ## Choix de conception
///
/// * **La vérification ne bloque jamais le démarrage.** L'écran habituel est
///   affiché tout de suite ; la vérification se fait en parallèle. Si elle
///   échoue (réseau absent, route pas encore déployée, 404), rien ne change.
///   Seule une réponse explicite `maintenance.enabled = true` remplace
///   l'application par l'écran d'information.
/// * **Aucune minuterie périodique** : la vérification a lieu au démarrage et
///   au retour de l'application au premier plan (événement de cycle de vie).
///   Cela évite d'interroger le serveur en boucle depuis un téléphone en
///   veille, et d'épuiser la batterie pour un état qui change rarement.
/// * **Le bouton « Réessayer »** repose la question au serveur ; si le service
///   est revenu, l'application s'affiche immédiatement, sans redémarrage.
class MaintenanceGate extends StatefulWidget {
  const MaintenanceGate({
    super.key,
    required this.child,
    this.chargeur,
    this.plateforme,
  });

  /// Contenu normal de l'application.
  final Widget child;

  /// Chargeur injectable : les tests simulent une réponse serveur sans réseau.
  final Future<EtatService?> Function()? chargeur;

  /// Plateforme évaluée pour `blockedSurfaces` (défaut : plateforme courante).
  final String? plateforme;

  @override
  State<MaintenanceGate> createState() => _MaintenanceGateState();
}

class _MaintenanceGateState extends State<MaintenanceGate>
    with WidgetsBindingObserver {
  EtatService? _etat;
  bool _verification = false;

  String get _plateforme =>
      widget.plateforme ?? ServiceStatusService.plateformeCourante;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _verifier();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Retour au premier plan : la maintenance a pu commencer entre-temps.
    if (state == AppLifecycleState.resumed) _verifier();
  }

  Future<void> _verifier() async {
    if (_verification) return;
    if (mounted) setState(() => _verification = true);
    try {
      final chargeur = widget.chargeur ?? ServiceStatusService().charger;
      final etat = await chargeur();
      if (!mounted) return;
      setState(() => _etat = etat);
    } catch (_) {
      // Le chargeur ne lève pas ; cette garde couvre une implémentation injectée.
      if (mounted) setState(() => _etat = null);
    } finally {
      if (mounted) setState(() => _verification = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final etat = _etat;
    if (etat != null && etat.bloquePour(_plateforme)) {
      return MaintenanceScreen(
        etat: etat,
        enVerification: _verification,
        onReessayer: _verifier,
      );
    }
    return widget.child;
  }
}
