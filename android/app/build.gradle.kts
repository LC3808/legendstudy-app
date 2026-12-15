import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Local upload-key material is never committed. No debug-key release fallback.
val uploadPropertiesFile = rootProject.file("key.properties")
val uploadProperties = Properties().apply {
    if (uploadPropertiesFile.exists()) uploadPropertiesFile.inputStream().use { load(it) }
}

// Android Analytics reads named resources before Flutter initializes Firebase.
val firebaseDefines = providers.gradleProperty("dart-defines").orNull.orEmpty()
    .split(',')
    .map { String(Base64.getDecoder().decode(it), Charsets.UTF_8) }
    .filter { it.startsWith("FIREBASE_") || it.startsWith("ANALYTICS_ENABLED=") }
    .associate { it.substringBefore('=') to it.substringAfter('=') }

android {
    namespace = "com.legendstudy.app"
    compileSdk = flutter.compileSdkVersion
    // Required by the Supabase transitive native plugins.
    ndkVersion = "28.2.13676358"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        // Owner-approved production identity; signing and store setup are separate.
        applicationId = "com.legendstudy.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        if (firebaseDefines["ANALYTICS_ENABLED"] == "true") {
            val appId = firebaseDefines.getValue("FIREBASE_APP_ID")
            require(appId.contains(":android:")) { "Expected Android Firebase app ID" }
            resValue("string", "google_app_id", appId)
            resValue("string", "google_api_key", firebaseDefines.getValue("FIREBASE_API_KEY"))
            resValue("string", "gcm_defaultSenderId", firebaseDefines.getValue("FIREBASE_MESSAGING_SENDER_ID"))
            resValue("string", "project_id", firebaseDefines.getValue("FIREBASE_PROJECT_ID"))
        }
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (uploadPropertiesFile.exists()) {
            create("release") {
                fun required(name: String): String = requireNotNull(uploadProperties.getProperty(name)) {
                    "Missing upload signing property: $name"
                }
                storeFile = rootProject.file(required("storeFile"))
                storePassword = required("storePassword")
                keyAlias = required("keyAlias")
                keyPassword = required("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            if (uploadPropertiesFile.exists()) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }
}

flutter {
    source = "../.."
}

// JVM tests cover owned activation lease decisions; OS DND still needs a device.
dependencies {
    testImplementation("junit:junit:4.12")
    implementation("com.google.mlkit:text-recognition-korean:16.0.1")
}
