import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:url_launcher_platform_interface/link.dart';
// ignore: depend_on_referenced_packages
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import 'package:omnisms/config/api_config.dart';
import 'package:omnisms/providers/auth_provider.dart';
import 'package:omnisms/providers/messaging_provider.dart';
import 'package:omnisms/screens/messaging/messages_list_page.dart';
import 'package:omnisms/screens/organizations/organizations_screen.dart';
import 'package:omnisms/screens/settings/settings_screen.dart';
import 'package:omnisms/screens/subscription_screen.dart';
import 'package:omnisms/services/presence_service.dart';

import 'helpers/fake_auth_service.dart';

class _Messagerie extends MessagingProvider {
  @override
  Future<void> loadConversations() async {}
}

class _Presence implements PresenceSource {
  @override
  RealtimeStatus get status => RealtimeStatus.disconnected;
  @override
  Stream<RealtimeStatus> get statusStream => const Stream.empty();
  @override
  Stream<PresenceInfo> get presenceStream => const Stream.empty();
  @override
  Future<PresenceInfo> checkPresence(String uid,
          {Duration timeout = const Duration(seconds: 6)}) async =>
      PresenceInfo.unknown(uid);
}

class _Navigateur extends UrlLauncherPlatform {
  final ouvertures = <(String, PreferredLaunchMode)>[];

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    ouvertures.add((url, options.mode));
    return true;
  }
}

void _telephone(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Widget _parametres() => ChangeNotifierProvider<AuthProvider>(
      create: (_) => AuthProvider(authService: FakeAuthService()),
      child: const MaterialApp(home: SettingsScreen()),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('accueil : le bouton ouvre l’écran Organisation existant',
      (tester) async {
    _telephone(tester);
    final presence = PresenceService(realtime: _Presence());
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<MessagingProvider>(
              create: (_) => _Messagerie()),
          ChangeNotifierProvider<PresenceService>.value(value: presence),
        ],
        child: const MaterialApp(home: MessagesListPage()),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    final bouton = find.byKey(const Key('accueil-organisations'));
    expect(bouton, findsOneWidget);
    await tester.tap(bouton);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(OrganizationsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('profil / paramètres : plus aucun accès Organisation',
      (tester) async {
    _telephone(tester);
    await tester.pumpWidget(_parametres());
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.business_outlined), findsNothing);
    expect(find.textContaining('rganisation'), findsNothing);
  });

  testWidgets('profil / paramètres : Abonnement ouvre SubscriptionScreen',
      (tester) async {
    _telephone(tester);
    await tester.pumpWidget(_parametres());
    await tester.pumpAndSettle();
    // Les tests tournent sur la VM : la configuration est celle des magasins.
    await tester.tap(find.widgetWithText(ListTile, 'Abonnement'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(SubscriptionScreen), findsOneWidget);
  });

  testWidgets('politique de confidentialité : navigateur externe',
      (tester) async {
    _telephone(tester);
    final navigateur = _Navigateur();
    UrlLauncherPlatform.instance = navigateur;
    await tester.pumpWidget(_parametres());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Politique de confidentialité'));
    await tester.pumpAndSettle();
    expect(navigateur.ouvertures, [
      (ApiConfig.privacyPolicyUrl, PreferredLaunchMode.externalApplication),
    ]);
    expect(ApiConfig.privacyPolicyUrl, endsWith('/privacy-policy'));
  });
}
