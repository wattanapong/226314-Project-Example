plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// บท 7: ใช้ Firebase เมื่อมีไฟล์ android/app/google-services.json เท่านั้น
// (ไฟล์นี้ไม่อยู่ใน git – ดาวน์โหลดจาก Firebase Console หรือรัน flutterfire configure)
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

android {
    namespace = "th.ac.up.cpe.loyaltyshop"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // บท 7: flutter_local_notifications ต้องเปิด core library desugaring
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // applicationId = ตัวตนของแอปบน Google Play (ห้ามซ้ำ, เปลี่ยนไม่ได้หลังอัปโหลด)
        applicationId = "th.ac.up.cpe.loyaltyshop"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // Ch8 จะเปลี่ยนเป็น upload key
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
