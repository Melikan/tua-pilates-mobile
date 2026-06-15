// android/app/build.gradle.kts - GÜNCELLENMİŞ VE TAM HALİ

import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

fun localProperties(fileName: String = "local.properties"): Properties {
    val properties = Properties()
    val localPropertiesFile = rootProject.file(fileName)
    if (localPropertiesFile.exists()) {
        FileInputStream(localPropertiesFile).use { properties.load(it) }
    }
    return properties
}

val flutterVersionCode: String = localProperties().getProperty("flutter.versionCode") ?: "1"
val flutterVersionName: String = localProperties().getProperty("flutter.versionName") ?: "1.0"

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
// key.properties dosyasının var olup olmadığını kontrol et
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.tuapilatesstudio.tua_pilates_mobil"
    // Flutter 3.19+ için önerilen compileSdk versiyonu 34'tür.
    compileSdk = 34 

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_1_8
        targetCompatibility = JavaVersion.VERSION_1_8
    }

    kotlinOptions {
        jvmTarget = "1.8"
    }

    sourceSets {
        getByName("main") {
            java.srcDirs("src/main/kotlin")
        }
    }

    defaultConfig {
        applicationId = "com.tuapilatesstudio.app"
        // Flutter 3.19+ için önerilen minSdk versiyonu 21'dir.
        minSdk = 21
        targetSdk = 35
        versionCode = flutterVersionCode.toInt()
        versionName = flutterVersionName
    }

    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        getByName("release") {
            // --- EKSİK OLAN PROGUARD AYARLARI BURAYA EKLENDİ ---
            isMinifyEnabled = true
            isShrinkResources = true // Kaynakları da sıkıştırarak APK boyutunu küçültür
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro" // Bu dosyayı kullanacağını belirtiyoruz
            )
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    // Firebase için gerekli olan standart bağımlılık
    implementation(platform("com.google.firebase:firebase-bom:32.7.2"))
}