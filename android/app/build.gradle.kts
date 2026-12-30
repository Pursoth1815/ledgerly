plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.pursoth.loopd"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.pursoth.loopd"
        // Android 15 is the minimum (CLAUDE.md, ADR 0017).
        minSdk = 35
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Three builds from one code base (ADR 0017). They differ only in
    // configuration, manifests and flavour source sets; personal-only code
    // (SMS, from Phase 3) goes in src/personal.
    flavorDimensions += "distribution"
    productFlavors {
        create("personal") {
            dimension = "distribution"
        }
        create("store") {
            dimension = "distribution"
            // Sits beside the personal build on one phone (ADR 0017).
            applicationId = "com.pursoth.loopd.store"
        }
        // Loopd Tester, for friends' phones. Android refuses a flavour name
        // that starts with "test".
        create("loopdtester") {
            dimension = "distribution"
            applicationId = "com.pursoth.loopd.tester"
        }
    }

    // The tester build reads SMS like the personal build, and has the store
    // build's stand-in for mail.
    sourceSets {
        getByName("personal") { kotlin.srcDir("src/sms/kotlin") }
        getByName("loopdtester") { kotlin.srcDirs("src/sms/kotlin", "src/store/kotlin") }
    }

    buildTypes {
        // Phase 0B spike lab (src/profile). Debuggable apps run Kotlin code
        // slower, which would skew the benchmarks, so the profile build is not
        // debuggable. Flutter still builds Dart in profile mode: it picks the
        // mode from the build type's name.
        getByName("profile") {
            isDebuggable = false
        }
        release {
            // Debug keys, so that CI can build it. tool/signing.sh signs the
            // one for the phone again with Loopd's own key (ADR 0017).
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

// The spike lab (profile) has no tester half.
androidComponents {
    beforeVariants(selector().withFlavor("distribution" to "loopdtester").withBuildType("profile")) { it.enable = false }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    // Keystore key wrapping now; streaming file encryption from Phase 5 (ADR 0009).
    // Pinned after checking Maven Central on 2026-11-16.
    implementation("com.google.crypto.tink:tink-android:1.24.0")
    // Argon2id for the backup passphrase (ADR 0009), used by backup since
    // Phase 2, part 6. 1.87 is taken once it is two weeks old.
    implementation("org.bouncycastle:bcprov-jdk18on:1.86")

    // Background jobs (ADR 0013). Pinned after checking Google's Maven on
    // 2026-11-17: 2.12.0, released 23 Sep 2026.
    implementation("androidx.work:work-runtime:2.12.0")

    testImplementation("junit:junit:4.13.2")
    // Android's org.json is only a stub in JVM unit tests; the backup
    // manifest tests need the real thing.
    testImplementation("org.json:json:20240303")
}

flutter {
    source = "../.."
}
