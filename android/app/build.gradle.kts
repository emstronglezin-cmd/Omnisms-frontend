import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    // Sur le classpath uniquement : l'application effective est décidée plus
    // bas, après lecture de google-services.json.
    id("com.google.gms.google-services") apply false
}

// ─── Firebase : application conditionnelle du greffon google-services ───────
// Le greffon fait ÉCHOUER le build (« No matching client found for package
// name ») si android/app/google-services.json ne déclare aucun client pour
// l'applicationId. Ce fichier est généré par la console Firebase : il ne peut
// pas être produit par du code, et un fichier bricolé à la main donnerait un
// identifiant d'application qui ne correspond à aucune inscription Firebase
// (donc un FCM non fonctionnel, sans erreur visible).
//
// Le comportement voulu est donc le suivant, sans aucune intervention sur le
// code :
//   • fichier absent ou enregistré pour un autre paquet → le greffon n'est PAS
//     appliqué, le build reste vert, l'application fonctionne et PushService
//     passe dans l'état assumé `EtatPush.configurationAbsente` (les
//     notifications à distance sont indisponibles, rien n'est simulé) ;
//   • fichier régénéré dans la console Firebase pour « com.omnisms.app » et
//     déposé dans android/app/ → le greffon s'applique tout seul à la
//     compilation suivante, et FCM devient actif.
// L'invariant est gardé par `test/android_configuration_test.dart`.
val firebaseApplicationId = "com.omnisms.app"

fun paquetsDeclaresParGoogleServices(): List<String> {
    val fichier = file("google-services.json")
    if (!fichier.exists()) return emptyList()
    // Lecture de la structure réelle du fichier (client_info.android_client_info
    // .package_name), exactement comme le fait le test Dart de garde.
    @Suppress("UNCHECKED_CAST")
    val racine = groovy.json.JsonSlurper().parseText(fichier.readText()) as? Map<String, Any?>
        ?: return emptyList()
    val clients = racine["client"] as? List<Map<String, Any?>> ?: return emptyList()
    return clients.mapNotNull { client ->
        val info = client["client_info"] as? Map<String, Any?>
        val android = info?.get("android_client_info") as? Map<String, Any?>
        android?.get("package_name") as? String
    }
}

val firebaseConfigure = firebaseApplicationId in paquetsDeclaresParGoogleServices()

if (firebaseConfigure) {
    apply(plugin = "com.google.gms.google-services")
    logger.lifecycle(
        "[OmniSMS] google-services.json déclare un client pour " +
            "\"$firebaseApplicationId\" : greffon Firebase appliqué, FCM actif."
    )
} else {
    logger.warn(
        "[OmniSMS] google-services.json ne déclare aucun client pour " +
            "\"$firebaseApplicationId\" (paquets trouvés : " +
            "${paquetsDeclaresParGoogleServices().ifEmpty { listOf("aucun fichier")}}). " +
            "Greffon Firebase NON appliqué : le build reste vert, mais les " +
            "notifications à distance (FCM) sont inactives. Pour les activer, " +
            "régénérez le fichier dans la console Firebase pour ce paquet et " +
            "déposez-le dans android/app/ : aucune modification de code n'est " +
            "nécessaire."
    )
}

android {
    namespace = "com.omnisms.app"
    // Valeur FIGÉE volontairement à 36 (Android 16) au lieu de suivre
    // `flutter.compileSdkVersion`. Google Play exige une compilation contre
    // l'API 36 pour toute soumission à partir du 31/08/2026 : la valeur ne
    // doit donc dépendre ni du SDK Flutter installé, ni d'une régression
    // silencieuse du gabarit. Flutter 3.47.7 fournit déjà 36 par défaut ;
    // l'écrire ici rend l'exigence explicite et vérifiable par un test.
    // À remonter manuellement (jamais à baisser) quand Play relèvera la cible.
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        // IMPORTANT — identifiant définitif (choix validé par l'éditeur).
        // Il est IMPOSSIBLE de le changer après la première publication sur
        // Google Play : toute modification créerait une fiche distincte.
        // DÉCISION OBLIGATOIRE : identique à l'identifiant iOS.
        // Firebase : voir le bloc conditionnel en haut de ce fichier. Tant que
        // google-services.json annonce l'ancien paquet « omnisms.app », le
        // greffon n'est pas appliqué et le build ne casse pas.
        applicationId = "com.omnisms.app"
        minSdk = flutter.minSdkVersion  // 24 (Android 7.0) — défaut Flutter 3.47
        // Valeur FIGÉE à 36 (Android 16) : Google Play exige que les nouvelles
        // applications et les mises à jour ciblent l'API 36 depuis le
        // 31/08/2026 (les applications existantes doivent cibler 35 ou plus
        // pour rester visibles des nouveaux utilisateurs). Suivre
        // `flutter.targetSdkVersion` donnait déjà 36 avec Flutter 3.47.7, mais
        // la valeur figée garantit que la soumission ne dépend pas du SDK
        // présent sur la machine de build. Ne jamais la baisser.
        targetSdk = 36
        // Version lue depuis pubspec.yaml (3.0.0+3) : une seule source de
        // vérité, plus de désynchronisation Gradle/pubspec.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        
        // NDK abi filters removed to allow split-per-abi builds
        // ndk {
        //     abiFilters += listOf("arm64-v8a")
        // }
    }

    signingConfigs {
        create("release") {
            // SÉCURITÉ : les secrets de signature ne doivent JAMAIS être hardcodés.
            // Ils sont lus depuis android/key.properties (hors dépôt) ou des
            // variables d'environnement CI. Voir README sécurité.
            val keystoreProperties = Properties()
            val keystorePropertiesFile = rootProject.file("key.properties")
            if (keystorePropertiesFile.exists()) {
                keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
            }
            val storeFilePath = keystoreProperties.getProperty("storeFile")
                ?: System.getenv("OMNISMS_KEYSTORE_PATH")
            val storePasswordEnv = keystoreProperties.getProperty("storePassword")
                ?: System.getenv("OMNISMS_STORE_PASSWORD")
            val keyAliasEnv = keystoreProperties.getProperty("keyAlias")
                ?: System.getenv("OMNISMS_KEY_ALIAS")
            val keyPasswordEnv = keystoreProperties.getProperty("keyPassword")
                ?: System.getenv("OMNISMS_KEY_PASSWORD")

            storeFile = storeFilePath?.let { file(it) }
            storePassword = storePasswordEnv
            keyAlias = keyAliasEnv
            keyPassword = keyPasswordEnv
        }
    }

    buildTypes {
        release {
            // Signer seulement si la config keystore est disponible (sinon debug)
            signingConfig = if (signingConfigs.getByName("release").storeFile != null) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

flutter {
    source = "../.."
}
