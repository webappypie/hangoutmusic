import java.util.Properties

plugins {
    id("com.android.application")
    id("com.google.gms.google-services")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.webappypie.hangoutmusic"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.webappypie.hangoutmusic"
        minSdk = 26
        targetSdk = 36
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Production signing. android/key.properties (git-ignored) holds only two
    // paths: storeFile (the .jks) and credentialsFile (keyAlias/keyPassword/
    // storePassword). Secrets never live in this repository.
    val keyProperties = Properties().apply {
        val f = rootProject.file("key.properties")
        if (f.exists()) f.inputStream().use { load(it) }
    }
    val signingCredentials = Properties().apply {
        keyProperties.getProperty("credentialsFile")?.let { path ->
            val f = file(path)
            if (f.exists()) f.inputStream().use { load(it) }
        }
    }
    val hasReleaseKey = keyProperties.getProperty("storeFile") != null &&
        signingCredentials.getProperty("storePassword") != null

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                storeFile = file(keyProperties.getProperty("storeFile"))
                storePassword = signingCredentials.getProperty("storePassword")?.trim()
                keyAlias = signingCredentials.getProperty("keyAlias")?.trim()
                keyPassword = signingCredentials.getProperty("keyPassword")?.trim()
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseKey) {
                signingConfigs.getByName("release")
            } else {
                logger.warn("Hangout: android/key.properties not found — release build is DEBUG-signed and cannot be uploaded to Play.")
                signingConfigs.getByName("debug")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    val media3Version = "1.11.1"
    implementation("androidx.media3:media3-exoplayer:$media3Version")
    implementation("androidx.media3:media3-session:$media3Version")
    implementation("androidx.media3:media3-common:$media3Version")
    // Many stations publish HLS (.m3u8) streams.
    implementation("androidx.media3:media3-exoplayer-hls:$media3Version")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.9.0")

    // Unity LevelPlay mediation adapters — only the networks enabled for this
    // app in LevelPlay/WAPCentral (demandNetworks: unityAds, meta). The
    // LevelPlay SDK itself comes from the unity_levelplay_mediation plugin.
    implementation("com.unity3d.ads-mediation:unityads-adapter:5.17.0")
    implementation("com.unity3d.ads-mediation:facebook-adapter:5.8.0")
    implementation("com.google.android.gms:play-services-ads-identifier:18.2.0")
    implementation("com.google.android.gms:play-services-appset:16.1.0")
}
