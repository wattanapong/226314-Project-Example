import java.io.FileInputStream
import java.util.Properties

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

// บท 8: อ่านค่า upload key จาก android/key.properties (ห้าม commit – ดู key.properties.example)
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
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
        release {
            // มี key.properties → เซ็นด้วย upload key (อัปโหลด Google Play ได้)
            // ไม่มี → ใช้ debug key ให้ flutter run --release ทดสอบบนเครื่องได้
            signingConfig =
                if (keystorePropertiesFile.exists()) signingConfigs.getByName("release")
                else signingConfigs.getByName("debug")
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
