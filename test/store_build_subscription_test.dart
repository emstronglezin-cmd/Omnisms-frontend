import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omnisms/config/api_config.dart';
import 'package:omnisms/config/build_flags.dart';
import 'package:omnisms/models/models.dart';
import 'package:omnisms/providers/auth_provider.dart';
import 'package:omnisms/screens/subscription_screen.dart';
import 'package:omnisms/services/payment_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_auth_service.dart';

/// Simule le canal de méthode du lanceur d'URL.
///
/// Aucun navigateur réel n'est ouvert depuis un test, et le résultat (succès ou
/// échec) est choisi par le test. Renvoie la liste des URLs dont l'ouverture a
/// été demandée, pour vérifier la destination réelle du lien.
Future<List<String>> _simulerLanceurUrl(
  WidgetTester tester, {
  bool reussite = true,
}) async {
  final urls = <String>[];
  const canal = MethodChannel('plugins.flutter.io/url_launcher');
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    canal,
    (MethodCall appel) async {
      if (appel.method == 'launch' || appel.method == 'launchUrl') {
        final args = appel.arguments;
        if (args is Map && args['url'] is String) {
          urls.add(args['url'] as String);
        }
        return reussite;
      }
      // `supportsMode` et les autres appels : comportement par défaut.
      return true;
    },
  );
  addTearDown(() => tester.binding.defaultBinaryMessenger
      .setMockMethodCallHandler(canal, null));
  return urls;
}

/// Service de paiement simulé : aucun appel réseau, aucune création de
/// paiement possible depuis un test.
class _FauxPaymentService extends PaymentService {
  Map<String, dynamic> statutPremium = <String, dynamic>{
    'success': true,
    'premium': false,
    'isSubscribed': false,
  };

  /// Nombre d'appels à `initiateLeekPayPayment` (création d'un paiement).
  int paiementsInities = 0;

  /// Nombre d'appels à `getUserPremiumStatus` (lecture du statut).
  int lecturesStatut = 0;

  @override
  Future<Map<String, dynamic>> initiateLeekPayPayment({
    required String userId,
    double amount = 2000,
    String currency = 'XOF',
    String? phone,
    String? email,
    String? name,
  }) async {
    paiementsInities++;
    return <String, dynamic>{
      'success': true,
      'checkoutUrl': 'https://exemple-invalide.test/checkout',
    };
  }

  @override
  Future<Map<String, dynamic>> getUserPremiumStatus(String userId) async {
    lecturesStatut++;
    return statutPremium;
  }
}

/// Faux service d'authentification avec une session ouverte : `_currentUser`
/// n'est publié que si `isLoggedIn()` est vrai, comme dans l'application.
class _FakeAuthAvecSession extends FakeAuthService {
  _FakeAuthAvecSession(this.utilisateur);

  final UserModel utilisateur;

  @override
  Future<bool> isLoggedIn() async => true;

  /// `getToken()` reste à `null` (hérité) : aucune session Socket.IO réelle
  /// n'est ouverte depuis un test.
  @override
  Future<UserModel?> getCurrentUser() async => utilisateur;
}

UserModel _utilisateur({bool premium = false, bool abonne = false}) =>
    UserModel(
      id: 'uid-1',
      name: 'Awa',
      premium: premium,
      isSubscribed: abonne,
    );

AuthProvider _auth({
  FakeAuthService? service,
  PaymentService? paiements,
}) =>
    AuthProvider(
      authService: service ?? FakeAuthService(),
      paymentService: paiements,
    );

Widget _ecran(AuthProvider auth, PaymentService paiements) =>
    ChangeNotifierProvider<AuthProvider>.value(
      value: auth,
      child: MaterialApp(home: SubscriptionScreen(paymentService: paiements)),
    );

/// Contrat de conformité des binaires soumis aux magasins d'applications.
///
/// Google Play (règles « Google Play Payments », sections 2 et 4) et l'App
/// Store (App Review Guidelines 3.1.1) interdisent de vendre, depuis
/// l'application, un abonnement qui débloque des fonctionnalités numériques au
/// moyen d'un paiement externe. Ces tests vérifient le drapeau `kStoreBuild`,
/// l'écran informatif qui remplace le parcours d'achat, et que l'état Premium
/// reste lu sur le serveur dans les deux modes.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('drapeau kStoreBuild', () {
    test('vrai par défaut hors web : aucun achat par accident', () {
      // Les tests s'exécutent sur la cible hôte (`kIsWeb` faux) : on vérifie
      // donc le comportement d'un build mobile, celui qui est soumis aux
      // magasins.
      expect(kStoreBuild, isTrue,
          reason: 'un binaire soumis aux magasins ne doit jamais exposer un '
              'parcours d\'achat par défaut');
      expect(kPaiementDansAppAutorise, isFalse);
    });

    test('piloté par --dart-define, sans jamais forcer la cible web', () {
      // La cible web conserve le parcours complet : elle n'est soumise à
      // aucune règle de magasin. Un `--dart-define` ne peut pas la basculer en
      // mode store, ce qui protège `flutter build web` et `flutter run -d
      // chrome`.
      final source = _lireSource('lib/config/build_flags.dart');
      expect(
        source,
        contains(
          "bool.fromEnvironment('OMNISMS_STORE_BUILD', defaultValue: true)",
        ),
      );
      expect(source, contains('!kIsWeb'));
      expect(source, contains('const bool kStoreBuild'));
    });

    test('le parcours de paiement reste dans le dépôt pour la cible web', () {
      // Supprimer le code casserait la PWA et les builds internes : le drapeau
      // masque l'accès, il ne retire pas l'implémentation.
      final ecran = _lireSource('lib/screens/subscription_screen.dart');
      expect(ecran, contains('initiateLeekPayPayment'));
      expect(ecran, contains('pollPayment'));
      expect(
        _lireSource('lib/services/payment_service.dart'),
        contains('initiateLeekPayPayment'),
      );
      // La PWA (site JavaScript distinct) n'est pas touchée par ce drapeau.
      expect(_lireSource('public/app.js'), contains('handleSubscription'));
    });
  });

  group('écran informatif du build store', () {
    testWidgets('aucun prix, aucune offre, aucun bouton d\'achat',
        (tester) async {
      final paiements = _FauxPaymentService();
      await tester.pumpWidget(_ecran(_auth(paiements: paiements), paiements));
      await tester.pump();

      final texte = _texteAffiche(tester);
      final minuscules = texte.toLowerCase();

      // Ni montant, ni devise, ni vocabulaire d'offre ou d'achat.
      expect(texte, isNot(contains('2000')));
      expect(texte, isNot(contains('2 000')));
      expect(texte, isNot(contains('FCFA')));
      expect(texte, isNot(contains('XOF')));
      for (final mot in <String>[
        's\'abonner',
        'formules et avantages',
        'profitez',
        'offert',
        'par mois',
        'acheter',
      ]) {
        expect(minuscules, isNot(contains(mot)), reason: 'mention interdite');
      }

      // Aucun moyen de paiement cité, aucune URL de caisse affichée.
      expect(texte, isNot(contains('LeekPay')));
      expect(texte, isNot(contains('SaaSPay')));
      expect(texte, isNot(contains('checkout')));
      expect(
        find.widgetWithText(ElevatedButton, 'S\'abonner maintenant'),
        findsNothing,
      );
      expect(find.text('S\'abonner maintenant'), findsNothing);

      // Aucun paiement créé pendant l'affichage de l'écran.
      expect(paiements.paiementsInities, 0);
    });

    testWidgets('renvoie vers le site web de gestion, sans lien mort',
        (tester) async {
      final paiements = _FauxPaymentService();
      await tester.pumpWidget(_ecran(_auth(paiements: paiements), paiements));
      await tester.pump();

      expect(find.text('Ouvrir le site OmniSMS'), findsOneWidget);
      expect(
        find.text('Adresse : ${ApiConfig.premiumManagementHost}'),
        findsOneWidget,
      );
      expect(
        find.text('Aucun achat n\'est effectué dans l\'application.'),
        findsOneWidget,
      );

      // L'URL affichée existe vraiment : un domaine qui ne résout pas serait un
      // contenu mort dans le binaire soumis.
      expect(ApiConfig.hasPremiumManagementUrl, isTrue);
      expect(ApiConfig.premiumManagementUrl, startsWith('https://'));
      expect(
        ApiConfig.premiumManagementHost,
        'omnisms-frontend-drab.vercel.app',
      );
    });

    testWidgets('le bouton ouvre le site web dans le navigateur système',
        (tester) async {
      // Le lien ouvre le navigateur externe : jamais une caisse de paiement,
      // jamais une webview d'achat intégrée à l'application.
      final urls = await _simulerLanceurUrl(tester);

      final paiements = _FauxPaymentService();
      await tester.pumpWidget(_ecran(_auth(paiements: paiements), paiements));
      await tester.pump();

      await tester.tap(find.text('Ouvrir le site OmniSMS'));
      await tester.pump();

      expect(urls, <String>[ApiConfig.premiumManagementUrl]);
      // Ouverture réussie : aucun message d'erreur affiché.
      expect(_texteAffiche(tester), isNot(contains("ne s'est pas ouvert")));
      expect(paiements.paiementsInities, 0);
    });

    testWidgets("ouverture impossible : adresse rappelée, jamais silencieux",
        (tester) async {
      final urls = await _simulerLanceurUrl(tester, reussite: false);

      final paiements = _FauxPaymentService();
      await tester.pumpWidget(_ecran(_auth(paiements: paiements), paiements));
      await tester.pump();

      await tester.tap(find.text('Ouvrir le site OmniSMS'));
      await tester.pump();

      final texte = _texteAffiche(tester);
      expect(
        texte,
        contains(ApiConfig.premiumManagementHost),
        reason: "l'utilisateur doit pouvoir saisir l'adresse lui-même",
      );
      expect(texte, contains('navigateur'));
      expect(texte, contains("ne s'est pas ouvert"));
      // Le lien visait bien le site de gestion, pas une page de paiement.
      expect(urls, <String>[ApiConfig.premiumManagementUrl]);
      expect(paiements.paiementsInities, 0);
    });

    testWidgets('une route profonde ne mène à aucun achat', (tester) async {
      // `/subscription` reste déclarée dans `lib/main.dart` : un binaire soumis
      // ne doit jamais aboutir sur un écran introuvable, mais cet écran ne doit
      // rien vendre non plus.
      final paiements = _FauxPaymentService();
      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: _auth(paiements: paiements),
          child: MaterialApp(
            initialRoute: '/',
            routes: <String, WidgetBuilder>{
              // Même déclaration que `lib/main.dart`.
              '/': (_) => const Scaffold(body: SizedBox.shrink()),
              '/subscription': (_) =>
                  SubscriptionScreen(paymentService: paiements),
            },
          ),
        ),
      );
      await tester.pump();

      tester.state<NavigatorState>(find.byType(Navigator))
          .pushNamed('/subscription');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(SubscriptionScreen), findsOneWidget);
      expect(find.text('Ouvrir le site OmniSMS'), findsOneWidget);
      expect(find.text('S\'abonner maintenant'), findsNothing);
      expect(paiements.paiementsInities, 0);
      expect(_lireSource('lib/main.dart'),
          contains("'/subscription': (_) => const SubscriptionScreen()"));
    });

    test('le garde-fou d\'achat est présent dans le code', () {
      // La méthode d'achat se termine dès que le drapeau est vrai : même si
      // l'interface change, aucun chemin ne peut rouvrir un paiement dans un
      // binaire soumis.
      final source = _lireSource('lib/screens/subscription_screen.dart');
      final index = source.indexOf('Future<void> _handleSubscribePressed()');
      expect(index, greaterThan(-1));
      final corps = source.substring(index, index + 400);
      expect(corps, contains('if (kStoreBuild) {'));
      expect(corps, contains('return;'));
      // L'écran informatif est bien ce que `build` affiche en mode store.
      expect(source, contains('if (kStoreBuild) return _ecranGestionSurLeWeb'));
    });
  });

  group('état Premium lu sur le serveur', () {
    testWidgets('l\'écran lit le statut et le publie globalement',
        (tester) async {
      final paiements = _FauxPaymentService()
        ..statutPremium = <String, dynamic>{
          'success': true,
          'premium': true,
          'isSubscribed': true,
        };
      final auth = _auth(
        service: _FakeAuthAvecSession(_utilisateur()),
        paiements: paiements,
      );
      await tester.pumpWidget(_ecran(auth, paiements));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(paiements.lecturesStatut, greaterThanOrEqualTo(1));
      expect(find.text('Premium actif sur ce compte'), findsOneWidget);
      // Le badge des Paramètres et tout écran qui dépend de Premium voient la
      // même valeur que cet écran, sans second appel réseau.
      expect(auth.currentUser?.isPremium, isTrue);
      expect(auth.currentUser?.premium, isTrue);
      expect(auth.currentUser?.isSubscribed, isTrue);
      expect(paiements.paiementsInities, 0);
    });

    testWidgets('compte non abonné : aucun accès Premium affiché',
        (tester) async {
      final paiements = _FauxPaymentService();
      final auth = _auth(
        service: _FakeAuthAvecSession(_utilisateur()),
        paiements: paiements,
      );
      await tester.pumpWidget(_ecran(auth, paiements));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Premium actif sur ce compte'), findsNothing);
      expect(
        find.text(
          'Votre abonnement Premium se gère sur le site web OmniSMS.',
        ),
        findsOneWidget,
      );
      expect(auth.currentUser?.isPremium, isFalse);
    });

    testWidgets('le retour du navigateur relit le statut (observateur actif)',
        (tester) async {
      // Garde contre une régression réelle : si l'écran oublie
      // `WidgetsBinding.instance.addObserver(this)`, `didChangeAppLifecycleState`
      // n'est jamais appelé et le statut Premium n'est plus revérifié au retour
      // du navigateur. Ici le compte devient Premium pendant l'absence :
      // l'écran doit le voir.
      final paiements = _FauxPaymentService();
      final auth = _auth(
        service: _FakeAuthAvecSession(_utilisateur()),
        paiements: paiements,
      );
      await tester.pumpWidget(_ecran(auth, paiements));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final lecturesAvant = paiements.lecturesStatut;
      expect(lecturesAvant, greaterThanOrEqualTo(1));
      expect(auth.currentUser?.isPremium, isFalse);

      // L'utilisateur revient dans l'application, abonné entre-temps.
      paiements.statutPremium = <String, dynamic>{
        'success': true,
        'premium': true,
        'isSubscribed': true,
      };
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(paiements.lecturesStatut, greaterThan(lecturesAvant),
          reason: 'le statut doit être relu au retour dans l\'application');
      expect(auth.currentUser?.isPremium, isTrue);
      expect(find.text('Premium actif sur ce compte'), findsOneWidget);
      expect(paiements.paiementsInities, 0);
    });

    test('un statut illisible ne dégrade jamais l\'état connu', () async {
      final paiements = _FauxPaymentService()
        ..statutPremium = <String, dynamic>{'success': false};
      final auth = _auth(paiements: paiements);

      // Aucun utilisateur publié : la méthode s'arrête sans appel réseau et
      // sans exception.
      await auth.rafraichirStatutPremium();
      expect(paiements.lecturesStatut, 0);

      auth.appliquerStatutPremium(premium: true, abonne: false);
      expect(auth.currentUser, isNull,
          reason: 'rien à publier sans utilisateur connecté');
    });

    testWidgets(r'appliquerStatutPremium ne notifie que sur un vrai changement',
        (tester) async {
      final auth = _auth(
        service: _FakeAuthAvecSession(_utilisateur()),
        paiements: _FauxPaymentService(),
      );
      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: auth,
          child: const MaterialApp(home: SizedBox.shrink()),
        ),
      );
      // Laisse `_checkLoginStatus` publier l'utilisateur.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(auth.currentUser, isNotNull);

      var notifications = 0;
      auth.addListener(() => notifications++);

      auth.appliquerStatutPremium(premium: false, abonne: false);
      expect(notifications, 0,
          reason: 'état inchangé : pas de reconstruction d\'écran inutile');

      auth.appliquerStatutPremium(premium: true, abonne: false);
      expect(notifications, 1);
      expect(auth.currentUser?.isPremium, isTrue);

      // `isSubscribed` seul suffit (règle du modèle : isSubscribed || premium).
      auth.appliquerStatutPremium(premium: false, abonne: true);
      expect(auth.currentUser?.isPremium, isTrue);
      expect(notifications, 2);
    });
  });

  group('entrées vers l\'écran Premium', () {
    test('les intitulés n\'annoncent aucune offre à acheter', () {
      final tableauDeBord = _lireSource('lib/screens/dashboard_screen.dart');
      final parametres =
          _lireSource('lib/screens/settings/settings_screen.dart');

      // Deux entrées du tableau de bord (accès rapide et liste mobile) et une
      // entrée des Paramètres, toutes conditionnées par le drapeau.
      expect(
        'kStoreBuild'.allMatches(tableauDeBord).length,
        greaterThanOrEqualTo(3),
      );
      expect(tableauDeBord, contains("kStoreBuild ? 'Premium' : 'Abonnement'"));
      expect(tableauDeBord, contains("'Statut de votre compte'"));
      expect(tableauDeBord, contains("'Formules et avantages'"));

      expect(parametres, contains('kStoreBuild'));
      expect(parametres, contains("'Statut de votre compte'"));
      expect(parametres, contains("'Gérer votre abonnement'"));
    });

    test('le site de gestion est configuré dans ApiConfig', () {
      // Aucune URL codée en dur dans un écran : la configuration existante reste
      // la seule source.
      final config = _lireSource('lib/config/api_config.dart');
      expect(config, contains('premiumManagementUrl'));
      expect(config, contains('https://omnisms-frontend-drab.vercel.app/'));
      expect(
        config,
        contains('static String get premiumManagementHost'),
      );
    });
  });
}

/// Texte visible à l'écran, pour les assertions « aucune mention de ».
String _texteAffiche(WidgetTester tester) {
  final buffer = StringBuffer();
  for (final element in tester.widgetList<Text>(find.byType(Text))) {
    buffer.writeln(element.data ?? element.textSpan?.toPlainText());
  }
  return buffer.toString();
}

/// Lit un fichier du dépôt depuis la racine du projet (racine des tests).
String _lireSource(String cheminRelatif) =>
    File(cheminRelatif).readAsStringSync();
