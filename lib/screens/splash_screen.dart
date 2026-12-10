import 'dart:async';

import 'package:flutter/material.dart';
import '../config/api_config.dart';
import '../l10n/repositionnement_strings.dart';
import '../services/backend_health_service.dart';
import '../theme/omni_design.dart';
import '../theme/omni_motion.dart';
import '../utils/app_version.dart';
import 'auth/login_screen.dart';

/// Écran de démarrage OmniSMS V3.
///
/// La logique de navigation reste **volontairement la même** : l'écran va
/// toujours vers [LoginScreen], qui effectue la vérification d'authentification
/// en interne. C'est ce choix qui rend le démarrage robuste : aucun fournisseur
/// n'a besoin d'être prêt au moment de l'affichage.
///
/// ## Ce que l'écran ajoute : la gestion du démarrage à froid du serveur
///
/// Le backend tourne sur Render en offre gratuite. Après une période
/// d'inactivité, le premier appel doit réveiller le conteneur : 10 à 30
/// secondes, pendant lesquelles un écran de connexion affiche une erreur réseau
/// que l'utilisateur ne peut pas comprendre. Cet écran sonde donc l'API
/// ([BackendHealthService]) avec un délai généreux
/// ([ApiConfig.backendProbeTimeout], 35 s) et une relance automatique, ce qui
/// réveille le serveur avant la saisie des identifiants.
///
/// Trois règles, toutes vérifiées par `test/splash_demarrage_froid_test.dart` :
///   * l'état est **toujours affiché** : l'utilisateur sait qu'on attend le
///     serveur, et pourquoi ;
///   * l'écran ne se fige jamais : après les relances, il propose de réessayer
///     et de continuer quand même, car un backend injoignable n'a jamais
///     empêché d'ouvrir l'écran de connexion ;
///   * la sonde ne retarde pas un serveur déjà éveillé : elle tourne en parallèle
///     de la durée minimale d'affichage, et la navigation part dès que les deux
///     sont terminés.
///
/// ## Mise en scène
/// * le logo respire lentement (halo qui pulse) au lieu d'apparaître avec un
///   ressort élastique : un ressort sur un écran de démarrage donne une
///   impression de jouet, pas de produit fini ;
/// * les couleurs viennent du design system ;
/// * la version affichée provient de [AppVersion], gardée par un test qui la
///   compare à `pubspec.yaml` : elle ne peut pas se désynchroniser.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.sante});

  /// Sonde de disponibilité injectable : les tests simulent un serveur froid,
  /// une panne ou une réponse immédiate sans aucun appel réseau.
  final BackendHealthService? sante;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  /// Durée minimale d'affichage : le temps que le logo et le halo s'installent.
  /// La sonde tourne en parallèle, donc cette durée ne s'ajoute jamais au délai
  /// de réveil du serveur.
  static const Duration _dureeMinimale = Duration(milliseconds: 2000);

  /// Nombre total de sondes (1 sonde + 1 relance) avant de passer la main à
  /// l'utilisateur. Deux tentatives de 35 s couvrent la fenêtre de réveil déjà
  /// appliquée aux appels critiques (`ApiConfig.wakeupTimeout`, 70 s).
  static const int _tentativesMaximales = 2;

  /// Délai avant la relance automatique : court, parce qu'un serveur en veille
  /// répond dès qu'il est réveillé.
  static const Duration _delaiEntreTentatives = Duration(seconds: 2);

  late AnimationController _apparition;
  late AnimationController _halo;
  late Animation<double> _courbeApparition;

  late final BackendHealthService _sante =
      widget.sante ?? BackendHealthService();

  /// État affiché : `null` tant que la sonde est en cours.
  SanteBackend? _etatBackend;

  /// Nombre de sondes déjà terminées.
  int _tentative = 0;

  /// Vrai pendant un aller-retour réseau, pour désactiver le bouton « Réessayer »
  /// et ne pas lancer deux sondes en parallèle.
  bool _sondeEnCours = false;

  /// Vrai seulement quand le budget de relances est épuisé.
  ///
  /// Une sonde en échec suivie d'une relance automatique n'est PAS un échec
  /// définitif : afficher « le serveur ne répond pas » puis le voir répondre deux
  /// secondes plus tard serait un mensonge, et les boutons d'action n'ont pas de
  /// sens pendant une relance déjà programmée.
  bool _echecDefinitif = false;

  /// Garde de navigation : la sonde et la durée minimale se terminent dans deux
  /// futures distincts, un seul des deux doit naviguer.
  bool _navigationFaite = false;

  /// Vrai une fois la durée minimale d'affichage écoulée. Suivi par un drapeau
  /// plutôt que par l'état de l'animation : « animations réduites » peut
  /// terminer l'animation plus tôt, et le logo doit rester visible le même temps
  /// dans tous les cas.
  bool _dureeMinimaleEcoulee = false;

  @override
  void initState() {
    super.initState();

    _apparition = AnimationController(
      vsync: this,
      duration: OmniMouvement.expressif,
    )..forward();

    _courbeApparition = CurvedAnimation(
      parent: _apparition,
      curve: OmniMouvement.arrivee,
    );

    // Halo qui respire : une seule animation en boucle sur tout l'écran.
    _halo = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    // « Animations réduites » : on ne lance pas la boucle, qui est la seule
    // animation réellement susceptible d'incommoder.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!OmniMouvement.animationsReduites(context)) {
        _halo.repeat(reverse: true);
      }
    });

    // Les deux se terminent en parallèle : la navigation part dès que le logo a
    // été vu ET que le serveur a répondu (ou qu'il a été relancé en vain).
    unawaited(_afficherLeLogoPendantLaDureeMinimale());
    unawaited(_sonderLeBackend());
  }

  @override
  void dispose() {
    _apparition.dispose();
    _halo.dispose();
    super.dispose();
  }

  Future<void> _afficherLeLogoPendantLaDureeMinimale() async {
    await Future<void>.delayed(_dureeMinimale);
    if (!mounted) return;
    setState(() => _dureeMinimaleEcoulee = true);
    _naviguerSiPret();
  }

  /// Sonde le backend, avec relance automatique puis reprise de la main par
  /// l'utilisateur.
  ///
  /// Ne lève jamais : [BackendHealthService.sonder] traduit toute exception en
  /// état explicite.
  Future<void> _sonderLeBackend() async {
    if (_sondeEnCours || !mounted) return;
    _sondeEnCours = true;

    final resultat = await _sante.sonder(tentative: _tentative + 1);
    _sondeEnCours = false;
    if (!mounted) return;

    if (resultat.prete) {
      setState(() {
        _etatBackend = resultat;
        _tentative++;
        _echecDefinitif = false;
      });
      _naviguerSiPret();
      return;
    }

    // Relance automatique tant que le budget de tentatives n'est pas épuisé :
    // un serveur en veille répond souvent au deuxième appel. Pendant l'attente,
    // l'écran reste en chargement et annonce la relance.
    if (_tentative + 1 < _tentativesMaximales) {
      setState(() {
        _etatBackend = null;
        _tentative++;
        _echecDefinitif = false;
      });
      await Future<void>.delayed(_delaiEntreTentatives);
      if (!mounted) return;
      await _sonderLeBackend();
      return;
    }

    // Budget épuisé : l'écran reste utilisable (boutons « Réessayer » et
    // « Continuer quand même »), il ne se fige pas et n'affiche pas d'erreur
    // bloquante.
    setState(() {
      _etatBackend = resultat;
      _tentative++;
      _echecDefinitif = true;
    });
  }

  /// Navigue si le logo a été affiché assez longtemps ET que la sonde a donné
  /// une réponse (succès ou échec définitif).
  void _naviguerSiPret() {
    if (_navigationFaite || !mounted) return;
    final etat = _etatBackend;
    if (etat == null) return; // sonde encore en cours
    if (!etat.prete) return; // l'utilisateur garde la main
    // Durée minimale pas encore écoulée : le futur dédié rappellera cette
    // méthode.
    if (!_dureeMinimaleEcoulee) return;
    _naviguerVersConnexion();
  }

  Future<void> _naviguerVersConnexion() async {
    if (_navigationFaite || !mounted) return;
    _navigationFaite = true;

    try {
      Navigator.of(context).pushReplacement(
        OmniRoute<void>(
          type: OmniTypeTransition.fondu,
          builder: (_) => const LoginScreen(),
        ),
      );
    } catch (e) {
      debugPrint('[Splash] navigation impossible : $e');
      if (mounted) {
        try {
          Navigator.of(context).pushReplacementNamed('/login');
        } catch (e2) {
          debugPrint('[Splash] navigation de repli impossible : $e2');
          // Dernier recours : l'écran ne doit pas rester bloqué, il rend la main
          // à l'utilisateur.
          setState(() => _navigationFaite = false);
        }
      }
    }
  }

  /// Libellé d'état, toujours vérifiable : il décrit ce que l'application est en
  /// train de faire, jamais un espoir.
  String get _libelleEtat {
    final etat = _etatBackend;
    if (etat == null) {
      return _tentative == 0
          ? 'Connexion au serveur OmniSMS…'
          : 'Nouvelle tentative dans quelques secondes…';
    }
    if (etat.prete) return 'Serveur prêt.';
    return 'Le serveur ne répond pas.';
  }

  @override
  Widget build(BuildContext context) {
    final c = OmniCouleurs.of(context);
    final injoignable = _echecDefinitif;

    return Scaffold(
      backgroundColor: OmniPalette.sombreFond,
      body: Center(
        child: AnimatedBuilder(
          animation: Listenable.merge([_apparition, _halo]),
          builder: (context, _) {
            final apparition = _courbeApparition.value;
            final respiration = _halo.value;

            return Opacity(
              opacity: apparition,
              child: Transform.translate(
                offset: Offset(0, (1 - apparition) * 16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _LogoV3(respiration: respiration, couleurs: c),
                    const SizedBox(height: OmniEspace.xxl),
                    Text(
                      'OmniSMS',
                      style: OmniTypo.display.copyWith(
                        color: OmniPalette.sombreTexte,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: OmniEspace.xs),
                    Text(
                      RepositionnementStrings.promesse(
                        View.of(context).platformDispatcher.locale,
                      ),
                      textAlign: TextAlign.center,
                      style: OmniTypo.secondaire.copyWith(
                        color: OmniPalette.sombreTexteSecondaire,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: OmniEspace.huge),

                    // Indicateur d'activité : visible tant que la sonde tourne,
                    // remplacé par l'état d'échec une fois le budget épuisé.
                    if (!injoignable)
                      SizedBox(
                        width: 36,
                        height: 36,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            OmniPalette.cyan,
                          ),
                        ),
                      )
                    else
                      const Icon(
                        // Même langage visuel que l'état d'erreur du design
                        // system (OmniEtatErreur) : aucune icône inventée.
                        Icons.wifi_off_rounded,
                        size: 36,
                        color: OmniPalette.avertissement,
                      ),
                    const SizedBox(height: OmniEspace.l),

                    // État explicite : l'utilisateur sait qu'on attend le
                    // serveur, et pourquoi.
                    Text(
                      _libelleEtat,
                      textAlign: TextAlign.center,
                      style: OmniTypo.micro.copyWith(
                        color: OmniPalette.sombreTexteSecondaire,
                      ),
                    ),

                    if (!injoignable) ...[
                      const SizedBox(height: OmniEspace.s),
                      Text(
                        _etatBackend == null && _tentative > 0
                            ? 'Le serveur sort de veille : la sonde est '
                                'relancée automatiquement.'
                            : 'Le premier lancement peut prendre jusqu’à '
                                '30 secondes : le serveur sort de veille.',
                        textAlign: TextAlign.center,
                        style: OmniTypo.micro.copyWith(
                          color: OmniPalette.sombreTexteEstompe,
                        ),
                      ),
                    ],

                    // Serveur injoignable après les relances : l'utilisateur
                    // garde la main, l'écran ne se fige pas.
                    if (injoignable) ...[
                      const SizedBox(height: OmniEspace.m),
                      Text(
                        _causeAffichee,
                        textAlign: TextAlign.center,
                        style: OmniTypo.micro.copyWith(
                          color: OmniPalette.sombreTexteEstompe,
                        ),
                      ),
                      const SizedBox(height: OmniEspace.xl),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: OmniEspace.m,
                        runSpacing: OmniEspace.s,
                        children: [
                          OutlinedButton.icon(
                            onPressed:
                                _sondeEnCours ? null : _relancerLaSonde,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: OmniPalette.cyan,
                              side: const BorderSide(color: OmniPalette.cyan),
                            ),
                            icon: const Icon(Icons.refresh, size: 18),
                            label: const Text('Réessayer'),
                          ),
                          TextButton(
                            onPressed: _naviguerVersConnexion,
                            style: TextButton.styleFrom(
                              foregroundColor: OmniPalette.sombreTexteSecondaire,
                            ),
                            child: const Text('Continuer quand même'),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: OmniEspace.xxl),
                    // Version issue de la source unique, vérifiée par un
                    // test contre pubspec.yaml.
                    Text(
                      'Version ${AppVersion.complete}',
                      style: OmniTypo.micro.copyWith(
                        color: OmniPalette.sombreTexteEstompe,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// Cause lisible renvoyée par la sonde. Jamais inventée : si le service n'a
  /// rien à dire, aucun détail n'est affiché.
  String get _causeAffichee {
    final details = _etatBackend?.details;
    if (details == null || details.isEmpty) {
      return 'Vérifiez votre connexion Internet, puis réessayez.';
    }
    return 'Cause : $details. Vérifiez votre connexion Internet, '
        'puis réessayez.';
  }

  /// Relance une sonde après échec, à la demande de l'utilisateur.
  ///
  /// Le budget de tentatives automatiques est rouvert : un bouton « Réessayer »
  /// qui ne relancerait rien serait un mensonge.
  void _relancerLaSonde() {
    if (_sondeEnCours) return;
    setState(() {
      _tentative = 0;
      _etatBackend = null;
      _echecDefinitif = false;
    });
    unawaited(_sonderLeBackend());
  }
}

/// Logo V3 : dégradé de marque + halo qui respire.
///
/// Le halo matérialise l'activité réseau de démarrage sans ajouter de texte
/// ni de deuxième animation : c'est le seul mouvement de l'écran, et il est
/// lent (2,2 s) pour rester apaisant.
class _LogoV3 extends StatelessWidget {
  const _LogoV3({required this.respiration, required this.couleurs});

  /// Valeur 0→1 de la respiration.
  final double respiration;

  final OmniCouleurs couleurs;

  @override
  Widget build(BuildContext context) {
    // Le halo varie de 0,18 à 0,34 d'opacité et de 28 à 44 dp de flou :
    // amplitude faible, perceptible sans attirer l'œil plus que le logo.
    final opacite = 0.18 + respiration * 0.16;
    final flou = 28.0 + respiration * 16;

    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        gradient: couleurs.degradeAurore,
        borderRadius: BorderRadius.circular(OmniRayon.xl),
        boxShadow: [
          BoxShadow(
            color: OmniPalette.cyan.withValues(alpha: opacite),
            blurRadius: flou,
            spreadRadius: 2 + respiration * 3,
          ),
        ],
      ),
      child: const Icon(
        Icons.sms_rounded,
        size: 60,
        color: Colors.white,
      ),
    );
  }
}
