import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.nivanta.nivanta_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        val customAppId = project.findProperty("appId") as String? ?: "com.nivanta.nivanta_app"
        val customAppName = project.findProperty("appName") as String? ?: "Nivanta PG"
        val customVersionCode = (project.findProperty("versionCode") as String?)?.toIntOrNull() ?: flutter.versionCode
        val customVersionName = project.findProperty("versionName") as String? ?: flutter.versionName
        applicationId = customAppId
        manifestPlaceholders["appName"] = customAppName
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = customVersionCode
        versionName = customVersionName
    }

    sourceSets {
        val customIconRes = project.findProperty("iconResDir") as String?
        if (!customIconRes.isNullOrBlank()) {
            // Release buildType sourceSet cleanly overrides main launcher icons without duplicate-resource collisions.
            getByName("release") {
                res.srcDirs(customIconRes)
            }
            getByName("debug") {
                res.srcDirs(customIconRes)
            }
        }
    }

    signingConfigs {
        if (keystorePropertiesFile.exists()) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            // Use release keystore when android/key.properties is present; fall back to debug for local pilot builds.
            signingConfig = if (keystorePropertiesFile.exists()) {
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
