import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:omnisms/main.dart';
import 'package:omnisms/providers/auth_provider.dart';
import 'package:omnisms/providers/contacts_provider.dart';
import 'package:omnisms/providers/contacts_provider_v2.dart';
import 'package:omnisms/providers/groups_provider.dart';
import 'package:omnisms/providers/messaging_provider.dart';
import 'package:omnisms/providers/theme_provider.dart';
import 'package:omnisms/screens/auth/login_screen.dart';
import 'package:omnisms/services/backend_health_service.dart';

/// Sonde de disponibilité simulée : ce test ne dépend jamais de l'état du
/// réseau du poste qui l'exécute, donc il ne peut pas échouer sans un défaut
/// réel du code.
class _SanteSimulee extends BackendHealthService {
  _SanteSimulee(this.resultat);

  final SanteBackend resultat;

  int appels = 0;

  @override
  Future<SanteBackend> sonder({int tentative = 1}) async {
    appels++;
    return resultat;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('OmniSMSApp smoke test', (WidgetTester tester) async {
    // Les providers lisent SharedPreferences au démarrage (jeton, userId,
    // réglages) : sans valeurs simulées le premier frame lève une exception.
    SharedPreferences.setMockInitialValues(<String, Object>{});

    final sante = _SanteSimulee(
      const SanteBackend(EtatBackend.prete, details: 'HTTP 200'),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => ContactsProviderV2()),
          ChangeNotifierProvider(create: (_) => ContactsProvider()),
          ChangeNotifierProvider(create: (_) => MessagingProvider()),
          ChangeNotifierProvider(create: (_) => GroupsProvider()),
        ],
        child: OmniSMSApp(santeBackend: sante),
      ),
    );

    // Le splash et les providers démarrent des minuteries (Future.delayed,
    // polling) : on avance l'horloge simulée pour qu'elles se consomment.
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 10));

    expect(find.byType(OmniSMSApp), findsOneWidget);
    // Le démarrage aboutit bien : backend annoncé prêt, l'écran de connexion est
    // atteint et une seule sonde a été émise.
    expect(sante.appels, 1);
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('un backend injoignable n’empêche pas d’entrer dans l’application',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});

    final sante = _SanteSimulee(
      const SanteBackend(EtatBackend.injoignable, details: 'délai dépassé'),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => ContactsProviderV2()),
          ChangeNotifierProvider(create: (_) => ContactsProvider()),
          ChangeNotifierProvider(create: (_) => MessagingProvider()),
          ChangeNotifierProvider(create: (_) => GroupsProvider()),
        ],
        child: OmniSMSApp(santeBackend: sante),
      ),
    );

    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 10));

    // La sonde est un état affiché, pas une condition d'entrée : l'écran de
    // démarrage propose de continuer et n'est jamais un cul-de-sac.
    expect(sante.appels, greaterThanOrEqualTo(1));
    expect(find.text('Continuer quand même'), findsOneWidget);

    await tester.tap(find.text('Continuer quand même'));
    // Premier pump : le geste est traité et la navigation démarre ; les suivants
    // déroulent la transition, comme dans le test dédié au démarrage.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
