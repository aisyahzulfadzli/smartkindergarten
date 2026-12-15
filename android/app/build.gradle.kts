plugins {
    id("com.android.application")
    id("com.google.gms.google-services") // Firebase pemandu
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.smart_kindergarten"
    
    // Bump compileSdk to satisfy AAR metadata requirements from dependencies
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

defaultConfig {
        // 🛠️ DIBAIKI: Dikembalikan ke ID asal anda
        applicationId = "com.example.smart_kindergarten"
        
        // 🛠️ DIBAIKI: Nombor tegar 21 dimasukkan secara terus di sini
        minSdk = flutter.minSdkVersion 
        
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }
    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")


        isMinifyEnabled = false
        isShrinkResources = false
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    implementation("org.tensorflow:tensorflow-lite:2.14.0")
    implementation("org.tensorflow:tensorflow-lite-gpu:2.14.0")
}
