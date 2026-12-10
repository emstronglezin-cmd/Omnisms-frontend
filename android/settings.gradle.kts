pluginManagement {
    val flutterSdkPath =
        run {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.1.0"
    id("com.android.application") version "8.11.1" apply false
    id("org.jetbrains.kotlin.android") version "2.2.20" apply false
    // Greffon Firebase : placé sur le classpath, mais appliqué de façon
    // CONDITIONNELLE dans android/app/build.gradle.kts. Il échoue brutalement
    // (« No matching client found for package name ») quand
    // android/app/google-services.json ne déclare pas de client pour
    // l'applicationId : voir le commentaire de ce fichier.
    id("com.google.gms.google-services") version "4.4.2" apply false
}

include(":app")
