import 'dart:convert' show jsonDecode;
import 'dart:io' as io;

import 'package:flutter_test/flutter_test.dart';
import 'package:omnisms/services/notification_service.dart';

/// Configuration Android — exigences de publication et cohérence réseau.
///
/// Ces tests lisent les fichiers de configuration (même approche que
/// `ios_configuration_test.dart`) : ils vérifient ce qui ne peut pas être
/// validé par un test d'exécution depuis cet environnement (pas d'appareil,
/// pas d'émulateur).
const root = '.';

String _read(String path) {
  final file = io.File('$root/$path');
  if (!file.existsSync()) throw TestFailure('Fichier absent : $path');
  return file.readAsStringSync();
}

void main() {
  group('Identité de l’application', () {
    test('l’identifiant n’est plus le gabarit Flutter', () {
      final gradle = _read('android/app/build.gradle.kts');
      expect(gradle, isNot(contains('com.example.')));
      expect(gradle, contains('applicationId = "com.omnisms.app"'));
      expect(gradle, contains('namespace = "com.omnisms.app"'));
    });

    // ── Firebase : invariant vérifié dans les deux sens ────────────────────
    // Le greffon google-services ne peut PAS être appliqué à l'aveugle : il
    // fait échouer le build (« No matching client found for package name »)
    // tant que google-services.json n'a pas été régénéré dans la console
    // Firebase pour « com.omnisms.app ». Ce fichier ne peut pas être produit
    // par du code. Le build reste donc vert sans lui, et ces deux tests
    // garantissent que l'état réel reste cohérent, avant comme après.
    test('le greffon google-services est appliqué conditionnellement, jamais à l’aveugle',
        () {
      final gradle = _read('android/app/build.gradle.kts');
      final settings = _read('android/settings.gradle.kts');

      // Le greffon est bien disponible sur le classpath…
      expect(settings, contains('com.google.gms.google-services'));
      expect(settings, contains('apply false'));
      // …mais il n'est jamais appliqué sans condition dans le bloc `plugins`.
      expect(gradle, contains('id("com.google.gms.google-services") apply false'));
      expect(
        RegExp(r'^\s*id\("com\.google\.gms\.google-services"\)\s*$',
                multiLine: true)
            .hasMatch(gradle),
        isFalse,
        reason: 'une application inconditionnelle casse le build tant que '
            'google-services.json n’est pas régénéré pour com.omnisms.app',
      );
      // L'application effective passe par la lecture du fichier de configuration.
      expect(gradle, contains('val firebaseConfigure'));
      expect(gradle, contains('apply(plugin = "com.google.gms.google-services")'));
      expect(gradle, contains('google-services.json'));
    });

    test('l’état Firebase est cohérent entre google-services.json et le code', () {
      final gradle = _read('android/app/build.gradle.kts');
      final id = RegExp(r'applicationId\s*=\s*"([^"]+)"').firstMatch(gradle)!.group(1)!;
      final services = _read('android/app/google-services.json');
      final json = jsonDecode(services) as Map<String, dynamic>;
      // Le paquet est imbriqué dans client_info.android_client_info.
      final clients = (json['client'] as List)
          .map((c) => (c as Map)['client_info'] as Map)
          .where((info) => info['android_client_info'] != null)
          .map((info) => (info['android_client_info'] as Map)['package_name'])
          .whereType<String>()
          .toList();

      if (clients.contains(id)) {
        // Fichier régénéré : FCM doit être réellement câblé côté Dart, sinon
        // le greffon seul ne suffit pas à faire arriver des notifications.
        final config = _read('lib/config/api_config.dart');
        expect(
          RegExp(r'static const String\? pushTokenEndpoint = null;')
              .hasMatch(config),
          isFalse,
          reason: 'Firebase est configuré : l’endpoint d’enregistrement du '
              'jeton doit être renseigné (PushService transmet le jeton).',
        );
      } else {
        // Fichier encore enregistré pour un autre paquet : le greffon n'est
        // pas appliqué, et le code Dart doit le dire au lieu de faire croire
        // que le push fonctionne.
        final push = _read('lib/services/push_service.dart');
        expect(push, contains('configurationAbsente'));
        expect(push, contains('google-services.json'));
        expect(clients, isNot(contains(id)),
            reason: 'paquets déclarés par google-services.json : $clients');
      }
    });

    test('les deux plateformes appartiennent bien au domaine OmniSMS', () {
      final gradle = _read('android/app/build.gradle.kts');
      final pbxproj = _read('ios/Runner.xcodeproj/project.pbxproj');
      final androidId =
          RegExp(r'applicationId\s*=\s*"([^"]+)"').firstMatch(gradle)!.group(1)!;
      final iosId = RegExp(r'PRODUCT_BUNDLE_IDENTIFIER = ([^;]+);')
          .firstMatch(pbxproj)!
          .group(1)!
          .trim();
      // Les identifiants peuvent différer d'une plateforme à l'autre ; ils
      // doivent simplement sortir du domaine du projet et ne plus être ceux
      // du gabarit.
      expect(androidId, endsWith('omnisms.app'));
      expect(iosId, endsWith('omnisms.app'));
      expect(androidId, isNot(contains('com.example')));
      expect(iosId, isNot(contains('com.example')));
    });

    test('le nom affiché est OmniSMS', () {
      final manifest = _read('android/app/src/main/AndroidManifest.xml');
      expect(manifest, contains('android:label="OmniSMS"'));
      expect(manifest, isNot(contains('omni_smsnew')));
    });

    test('le package Kotlin suit l’identifiant', () {
      final activity =
          _read('android/app/src/main/kotlin/com/omnisms/app/MainActivity.kt');
      expect(activity, contains('package com.omnisms.app'));
    });

    test('assetlinks.json annonce le même package', () {
      final links = _read('android/assetlinks.json');
      expect(links, contains('"package_name": "com.omnisms.app"'));
      // Les empreintes doivent être remplacées avant déploiement : ce test
      // DOIT échouer tant que c'est le cas (elles sont volontairement
      // laissées visibles).
      expect(links, contains('REMPLACER_PAR_L_EMPREINTE'),
          reason: 'Empreintes SHA-256 à renseigner puis à déployer.');
    });
  });

  group('Cible Android (exigence Google Play)', () {
    test('compileSdk et targetSdk sont figés à 36 (Android 16)', () {
      final gradle = _read('android/app/build.gradle.kts');
      // Exigence Google Play : API 36 pour toute nouvelle application et toute
      // mise à jour depuis le 31/08/2026. Les valeurs sont écrites en dur pour
      // ne pas dépendre du SDK Flutter présent sur la machine de build.
      expect(RegExp(r'compileSdk\s*=\s*36\b').hasMatch(gradle), isTrue,
          reason: 'compileSdk doit valoir 36');
      expect(RegExp(r'targetSdk\s*=\s*36\b').hasMatch(gradle), isTrue,
          reason: 'targetSdk doit valoir 36');
      // Aucune valeur inférieure, ni côté compilation ni côté cible.
      expect(RegExp(r'(compileSdk|targetSdk)\s*=\s*(\d|1\d|2\d|3[0-5])\b')
          .hasMatch(gradle), isFalse);
      // Une valeur héritée du gabarit rendrait l'exigence invisible.
      expect(gradle, isNot(contains('targetSdk = flutter.targetSdkVersion')));
      expect(gradle, isNot(contains('compileSdk = flutter.compileSdkVersion')));
    });

    test('minSdk reste inchangé (aucune régression de compatibilité)', () {
      final gradle = _read('android/app/build.gradle.kts');
      expect(gradle, contains('minSdk = flutter.minSdkVersion'));
      expect(RegExp(r'minSdk\s*=\s*\d+').hasMatch(gradle), isFalse,
          reason: 'minSdk suit le défaut Flutter (24) : aucune valeur figée');
    });

    test('la version provient de pubspec.yaml, plus de valeurs figées', () {
      final gradle = _read('android/app/build.gradle.kts');
      expect(gradle, contains('versionCode = flutter.versionCode'));
      expect(gradle, contains('versionName = flutter.versionName'));
      expect(RegExp(r'versionCode\s*=\s*\d+').hasMatch(gradle), isFalse);
    });
  });

  group('Réseau — production uniquement', () {
    test('aucune URL locale dans le code Dart', () {
      final hits = <String>[];
      for (final entity in io.Directory('$root/lib')
          .listSync(recursive: true)
          .whereType<io.File>()) {
        if (!entity.path.endsWith('.dart')) continue;
        final text = entity.readAsStringSync();
        if (RegExp(r'10\.0\.2\.2|127\.0\.0\.1|localhost|192\.168\.')
            .hasMatch(text)) {
          hits.add(entity.path);
        }
      }
      expect(hits, isEmpty, reason: 'URLs locales trouvées : $hits');
    });

    test('le trafic en clair est désactivé', () {
      final manifest = _read('android/app/src/main/AndroidManifest.xml');
      expect(manifest, contains('android:usesCleartextTraffic="false"'));
    });

    test('l’API pointe vers la production', () {
      final config = _read('lib/config/api_config.dart');
      expect(config, contains("baseUrl = 'https://omnisms-backend.onrender.com'"));
    });
  });

  group('Signature — aucun secret dans le dépôt', () {
    test('les secrets de signature viennent de key.properties ou de l’environnement',
        () {
      final gradle = _read('android/app/build.gradle.kts');
      expect(gradle, contains('key.properties'));
      expect(gradle, contains('System.getenv("OMNISMS_STORE_PASSWORD")'));
      // Aucun mot de passe écrit en clair.
      expect(RegExp(r'(storePassword|keyPassword)\s*=\s*"[^"]+"')
          .hasMatch(gradle), isFalse);
    });

    test('le fichier key.properties n’est pas versionné', () {
      expect(io.File('$root/android/key.properties').existsSync(), isFalse);
    });
  });

  group('Deep links — retour Google OAuth', () {
    test('le schéma omnisms://auth est déclaré', () {
      final manifest = _read('android/app/src/main/AndroidManifest.xml');
      expect(manifest, contains('android:scheme="omnisms"'));
      expect(manifest, contains('android:host="auth"'));
    });

    test('le deep linking natif Flutter est désactivé (app_links)', () {
      final manifest = _read('android/app/src/main/AndroidManifest.xml');
      expect(manifest, contains('flutter_deeplinking_enabled'));
      expect(manifest, contains('android:value="false"'));
    });
  });

  group('Permissions — cohérence avec le code', () {
    test('aucune permission SMS native (la passerelle est côté serveur)', () {
      final manifest = _read('android/app/src/main/AndroidManifest.xml');
      for (final permission in const [
        'SEND_SMS',
        'RECEIVE_SMS',
        'READ_SMS',
        'RECEIVE_MMS',
      ]) {
        expect(manifest, isNot(contains('android.permission.$permission')),
            reason: 'permission $permission inutile : SMS via le backend');
      }
    });

    test('les permissions déclarées sont bien utilisées', () {
      final manifest = _read('android/app/src/main/AndroidManifest.xml');
      expect(manifest, contains('android.permission.INTERNET'));
      expect(manifest, contains('android.permission.RECORD_AUDIO'));
      expect(manifest, contains('android.permission.READ_CONTACTS'));
      expect(manifest, contains('android.permission.POST_NOTIFICATIONS'));
    });

    // ── Comportement à l'exécution sur Android 16 (API 36) ─────────────────
    // Aucun émulateur n'est disponible dans cet environnement : ces tests
    // vérifient donc le contrat de code qui conditionne le comportement réel.
    // Sur Android 16, READ_CONTACTS et RECORD_AUDIO restent des permissions
    // dangereuses demandées à l'exécution ; ce qui change, c'est l'exigence de
    // ne jamais les demander au démarrage et de traiter le refus définitif
    // (renvoi vers les réglages) au lieu de réessayer en boucle.
    test('READ_CONTACTS : demande à l’usage, refus définitif traité', () {
      final natif = _read('lib/services/native_contacts_service.dart');
      // Demande réelle via le greffon, jamais un `return true` de complaisance.
      expect(natif, contains('FlutterContacts.permissions.request'));
      expect(natif, contains('PermissionType.read'));
      expect(natif, contains('permanentlyDenied'));
      // Sortie de secours : ouvrir les réglages système.
      expect(natif, contains('FlutterContacts.permissions.openSettings'));

      final provider = _read('lib/providers/contacts_provider_v2.dart');
      expect(provider, contains('requestPermission'));
      expect(provider, contains('openSystemSettings'));
      // L'accès partiel (`limited`) est accepté, comme sur Android 14+.
      expect(provider, contains('PermissionStatusExtended.limited'));
    });

    test('RECORD_AUDIO : demande au démarrage effectif de l’enregistrement', () {
      final widget = _read('lib/widgets/audio/voice_recorder_widget.dart');
      // Le contrôle réel est fait par le greffon `record`, au moment où
      // l'utilisateur déclenche l'enregistrement (pas au démarrage de l'app).
      expect(widget, contains('hasPermission()'));
      // Un refus affiche un message et n'essaie pas d'enregistrer quand même.
      expect(widget, contains('Permission microphone refusée'));
      // Aucun reliquat de permission simulée : la méthode morte qui renvoyait
      // `true` « pour ne pas bloquer le développement » a été supprimée.
      expect(widget, isNot(contains('_checkPermission')));
      expect(widget, isNot(contains('Sera remplacé par l\'appel réel')));
    });

    test('READ_MEDIA_IMAGES : accès partiel et refus définitif traités', () {
      final profil = _read('lib/screens/auth/profile_screen.dart');
      expect(profil, contains('Permission.photos.request()'));
      expect(profil, contains('isLimited'));
      expect(profil, contains('isPermanentlyDenied'));
      expect(profil, contains('openAppSettings()'));
    });

    test('POST_NOTIFICATIONS : jamais demandée au démarrage sur iOS', () {
      // Sur Android 13+, la demande au démarrage est autorisée et non bloquante ;
      // sur iOS elle gaspille l'unique présentation système. Le choix est
      // porté par une fonction pure, testée sans greffon ni appareil.
      expect(
        shouldRequestNotificationPermissionAtStartup(
            isAndroid: true, isWeb: false),
        isTrue,
      );
      expect(
        shouldRequestNotificationPermissionAtStartup(
            isAndroid: false, isWeb: false),
        isFalse,
      );
      expect(
        shouldRequestNotificationPermissionAtStartup(
            isAndroid: true, isWeb: true),
        isFalse,
      );
    });
  });

  group('Suppression de compte — parcours conformes', () {
    test('l’application appelle le endpoint conforme (audit + purge 30 jours)',
        () {
      final service = _read('lib/services/auth_service.dart');
      // L'appel passe par la configuration centralisée (aucune URL en dur).
      expect(service, contains('ApiConfig.accountDeleteEndpoint'));
      final config = _read('lib/config/api_config.dart');
      expect(config, contains("accountDeleteEndpoint = '/api/account/delete'"));
    });

    test('un repli existe si le serveur ne connaît pas encore la route', () {
      final service = _read('lib/services/auth_service.dart');
      expect(service, contains('response.statusCode == 404'));
      expect(service, contains('DELETE /api/me'));
    });

    test('la page web publique est exposée (exigence Google Play)', () {
      final config = _read('lib/config/api_config.dart');
      expect(config, contains("accountWebEndpoint = '/api/account/web'"));
      expect(config, contains('accountWebUrl'));
    });

    test('les paramètres proposent le parcours web', () {
      final settings = _read('lib/screens/settings/settings_screen.dart');
      expect(settings, contains('Supprimer mon compte depuis le web'));
      expect(settings, contains('ApiConfig.accountWebUrl'));
    });
  });
}
