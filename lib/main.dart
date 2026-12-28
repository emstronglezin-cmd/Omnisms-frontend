import 'dart:async' show unawaited;
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter/material.dart';

import 'widgets/common/app_error_widget.dart';
import 'widgets/common/maintenance_gate.dart';

import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

// Providers
import 'providers/auth_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/contacts_provider_v2.dart';
import 'providers/contacts_provider.dart'; // needed for ContactsProvider in some screens
import 'providers/messaging_provider.dart';
import 'providers/groups_provider.dart';

// Notifications
// Sélecteur photo système Android : actif sur mobile, neutre sur le web.
import 'services/photo_picker_natif_stub.dart'
    if (dart.library.io) 'services/photo_picker_natif.dart';

import 'services/notification_navigation.dart';
import 'services/notification_service.dart';
import 'services/push_service.dart';
import 'services/presence_service.dart';
import 'widgets/common/presence_cycle_de_vie.dart';

// Screens — use canonical paths only
import 'services/backend_health_service.dart';
import 'screens/splash_screen.dart';
import 'widgets/common/liquid_glass.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/contacts/contacts_screen_v2.dart';
import 'screens/groups/groups_screen.dart';
import 'screens/legal/privacy_policy_screen.dart';
import 'screens/legal/terms_of_service_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'screens/settings/statistics_screen.dart';
import 'screens/subscription_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ── Gestion globale des erreurs ──────────────────────────────────────────
  // Avant cette correction, AUCUN gestionnaire n'était installé : toute
  // exception de build ou d'exécution affichait l'écran rouge de Flutter,
  // avec l'exception brute et parfois une pile d'appels (cf. vidéo de test).
  // On journalise tout (rien n'est supprimé ni masqué) et on affiche une vue
  // propre à la place.
  _installErrorHandlers();

  if (!kIsWeb) {
    try {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    } catch (e) {
      debugPrint('Orientation error: $e');
    }
  }

  // Sélecteur photo système (Android 13+ / Photo Picker) : donne accès à la
  // galerie sans permission sur les appareils récents, ce qui fiabilise la
  // sélection de la photo de profil. Appel sans effet sur iOS et sur le web.
  try {
    await activerSelecteurPhotoSysteme();
  } catch (e) {
    debugPrint('Photo picker error: $e');
  }

  // Initialiser le service de notifications
  await NotificationService.instance.initialize();

  // Notifications à distance (FCM / APNs). L'appel est volontairement non
  // bloquant et sans `await` : Firebase est câblé conditionnellement (le
  // greffon google-services n'est appliqué sur Android que si
  // android/app/google-services.json déclare le paquet de l'application, et
  // GoogleService-Info.plist est absent sur iOS). Sans configuration,
  // l'application doit démarrer normalement, sans push. L'état exact est
  // exposé par PushService.instance et affiché dans les réglages ; le jeton,
  // lui, est transmis au serveur dès qu'une session est ouverte (voir
  // AuthProvider._ouvrirSession).
  if (!kIsWeb) {
    unawaited(PushService.instance.initialiser());
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => ContactsProviderV2()),
        ChangeNotifierProvider(
          create: (_) => ContactsProvider(),
        ), // for old screens
        ChangeNotifierProvider(create: (_) => MessagingProvider()),
        ChangeNotifierProvider(create: (_) => GroupsProvider()),
        // Présence des destinataires (source : le backend, via Socket.IO).
        ChangeNotifierProvider(create: (_) => PresenceService()),
      ],
      child: const PresenceCycleDeVie(child: OmniSMSApp()),
    ),
  );
}

/// Installe les gestionnaires d'erreurs globaux.
///
/// Aucun journal utile n'est supprimé : les exceptions restent intégralement
/// tracées dans la console (`debugPrint`) et, en debug, via
/// `FlutterError.presentError`. Seul l'affichage change : plus jamais de
/// texte technique dans l'interface.
void _installErrorHandlers() {
  // 1) Erreurs du framework (build, layout, paint, gestes).
  FlutterError.onError = (details) {
    // Dump complet conservé pour le développement.
    FlutterError.presentError(details);
    debugPrint('[OmniSMS][UI] ${details.exception}');
  };

  // 2) Erreurs asynchrones non capturées (Future, isolate).
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('[OmniSMS][async] $error');
    debugPrint('[OmniSMS][async][stack] $stack');
    // true = erreur traitée : on ne propage pas le crash à l'écran rouge.
    return true;
  };

  // 3) Remplacement de l'écran rouge par une vue claire et sans trace.
  ErrorWidget.builder = buildErrorWidget;
}

class OmniSMSApp extends StatelessWidget {
  const OmniSMSApp({super.key, this.santeBackend});

  /// Sonde de disponibilité du backend, injectable.
  ///
  /// En production elle vaut `null` et l'écran de démarrage crée la sienne.
  /// Les tests l'injectent pour rester hermétiques : sans cela, le test
  /// d'application complète dépendrait de l'état du réseau du poste qui
  /// l'exécute, donc il pourrait échouer sans aucun défaut du code.
  final BackendHealthService? santeBackend;

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        return MaterialApp(
          title: 'OmniSMS',
          debugShowCheckedModeBanner: false,
          // Les thèmes dépendent de la variante visuelle choisie : ils sont
          // donc lus sur l'instance, plus en getters statiques.
          theme: themeProvider.lightTheme,
          darkTheme: themeProvider.darkTheme,
          themeMode: themeProvider.themeMode,
          // Clé de navigation globale : permet d'ouvrir une conversation
          // depuis une notification, même quand c'est ce tap qui a lancé
          // l'application (aucun BuildContext disponible sinon).
          navigatorKey: navigateurGlobalKey,
          // CORRECTION : la bannière de notification est un `Stack`, qui a
          // besoin d'un ancêtre `Directionality` — fourni par MaterialApp.
          // Placée AU-DESSUS de MaterialApp, elle faisait échouer la toute
          // première frame ("No Directionality widget found") : l'app
          // n'affichait qu'un écran d'erreur au démarrage, sur mobile.
          builder: (context, child) {
            // Maintenance : enveloppe TOUTE l'application (tous les écrans, y
            // compris les routes nommées). La vérification se fait en
            // parallèle du démarrage et n'empêche jamais l'affichage : seul un
            // refus explicite du serveur (`GET /api/status`) remplace
            // l'application par l'écran d'information.
            return MaintenanceGate(
              child: InAppNotificationWrapper(
                // Le tap ouvre RÉELLEMENT la conversation visée (avant : un
                // simple debugPrint, l'utilisateur restait sur l'accueil).
                onTap: (conversationId) {
                  NotificationNavigation.instance
                      .ouvrir(conversationId)
                      .catchError((Object e) {
                        debugPrint('[NOTIFICATION] navigation impossible : $e');
                      });
                },
                // Fond aurore posé derrière TOUTE la navigation : chaque écran
                // hérite de la profondeur sans avoir à la demander. En Classique
                // ce décor peint simplement le fond uni d'origine.
                child: OmniFondAurore(child: child ?? const SizedBox.shrink()),
              ),
            );
          },
          // Routes web publiques `/privacy` et `/terms` : quand l'application
          // est ouverte directement sur l'une de ces adresses (partage de
          // lien, moteur de recherche), la page légale s'affiche sans passer
          // par le splash. En Android, les deux pages restent accessibles par
          // les routes nommées '/privacy' et '/terms'.
          home: switch (kIsWeb
              ? Uri.base.path.replaceAll(RegExp(r'/+$'), '')
              : '') {
            '/privacy' => const PrivacyPolicyScreen(),
            '/terms' => const TermsOfServiceScreen(),
            _ => SplashScreen(sante: santeBackend),
          },
          routes: {
            '/login': (_) => const LoginScreen(),
            '/register': (_) => const RegisterScreen(),
            '/dashboard': (_) => const DashboardScreen(),
            '/contacts': (_) => const ContactsScreenV2(),
            '/groups': (_) => const GroupsScreen(),
            '/statistics': (_) => const StatisticsScreen(),
            '/subscription': (_) => const SubscriptionScreen(),
            '/settings': (_) => const SettingsScreen(),
            // Pages publiques : accessibles sans connexion, y compris depuis
            // le navigateur (`/privacy`, `/terms`) et depuis Connexion /
            // Inscription / Paramètres.
            '/privacy': (_) => const PrivacyPolicyScreen(),
            '/terms': (_) => const TermsOfServiceScreen(),
          },
        );
      },
    );
  }
}
