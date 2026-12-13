plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services") apply false
}

import java.util.Properties

val localFirebase = providers.environmentVariable("SNAPARA_LOCAL_FIREBASE").orNull == "true"
val stagingFirebase = providers.environmentVariable("SNAPARA_STAGING_FIREBASE").orNull == "true"
val localStorage = providers.environmentVariable("SNAPARA_LOCAL_STORAGE").orNull == "true"
val isolatedFixture = providers.environmentVariable("SNAPARA_ISOLATED_STORAGE_FIXTURE").orNull == "true"
val nativeMedia = providers.environmentVariable("SNAPARA_NATIVE_MEDIA").orNull == "true"
require(!(localFirebase && stagingFirebase)) { "Cannot enable local and staging flavors simultaneously." }
require(!localStorage || localFirebase) { "The storage probe requires the local Android flavor." }
require(!isolatedFixture || localStorage) { "The isolated fixture requires the local storage probe." }
require(!nativeMedia || (localStorage && !isolatedFixture)) { "Native media requires the emulator storage flavor." }

if (stagingFirebase) {
    val stagingGoogleServices = file("src/staging/google-services.json")
    require(stagingGoogleServices.isFile) {
        "Staging build requires android/app/src/staging/google-services.json from your dedicated staging Firebase project."
    }
    val projectIdMatch = Regex("\"project_id\"\\s*:\\s*\"([^\"]+)\"").find(
        stagingGoogleServices.readText(Charsets.UTF_8),
    )
    val stagingProjectId = projectIdMatch?.groupValues?.get(1)
    require(!stagingProjectId.isNullOrBlank() && stagingProjectId != "snapara-app-6c224" && stagingProjectId != "demo-snapara-phase2a") {
        "android/app/src/staging/google-services.json must target a dedicated staging Firebase project (not snapara-app-6c224 or demo-snapara-phase2a)."
    }
}

if (!isolatedFixture) {
    apply(plugin = "com.google.gms.google-services")
}

android {
    namespace = "com.example.snapara_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "app.snapara"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
    }

    if (localFirebase) {
        flavorDimensions += "backend"
        productFlavors {
            create("local") {
                dimension = "backend"
                applicationIdSuffix = if (isolatedFixture) ".local.physicalprobe" else ".local"
                manifestPlaceholders["snaparaLocalApplication"] = if (localStorage) {
                    "com.example.snapara_app.storage.StorageApplication"
                } else {
                    "android.app.Application"
                }
            }
        }
    } else if (stagingFirebase) {
        flavorDimensions += "backend"
        productFlavors {
            create("staging") {
                dimension = "backend"
                applicationIdSuffix = ".staging"
            }
        }
    }

    if (localStorage) {
        sourceSets.getByName("local").java.srcDir("src/localStorage/kotlin")
    }
    if (isolatedFixture) {
        sourceSets.maybeCreate("localDebug").manifest.srcFile("src/isolatedStorageFixture/AndroidManifest.xml")
    }
    if (nativeMedia) {
        sourceSets.maybeCreate("localDebug").manifest.srcFile("src/nativeMedia/AndroidManifest.xml")
    }

    val keystorePropertiesFile = rootProject.file("key.properties")
    val releaseSigningConfigured = keystorePropertiesFile.isFile
    if (releaseSigningConfigured) {
        signingConfigs {
            create("release") {
                val props = Properties()
                keystorePropertiesFile.inputStream().use { props.load(it) }
                storeFile = rootProject.file(
                    requireNotNull(props.getProperty("storeFile")) {
                        "key.properties must define storeFile"
                    },
                )
                storePassword = requireNotNull(props.getProperty("storePassword")) {
                    "key.properties must define storePassword"
                }
                keyAlias = requireNotNull(props.getProperty("keyAlias")) {
                    "key.properties must define keyAlias"
                }
                keyPassword = requireNotNull(props.getProperty("keyPassword")) {
                    "key.properties must define keyPassword"
                }
            }
        }
    }

    buildTypes {
        release {
            // Release builds require explicit signing via android/key.properties; never fall back to debug keys.
            if (releaseSigningConfigured) {
                signingConfig = signingConfigs.getByName("release")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

if (localFirebase) {
    androidComponents {
        beforeVariants { variant ->
            variant.enable = variant.buildType == "debug"
        }
    }
}

dependencies {
    implementation("androidx.biometric:biometric:1.1.0")
    implementation("net.zetetic:sqlcipher-android:4.21.0")
    implementation("androidx.sqlite:sqlite:2.7.0")
    implementation("com.goterl:lazysodium-android:5.2.0") {
        exclude(group = "net.java.dev.jna", module = "jna")
    }
    implementation("net.java.dev.jna:jna:5.19.1@aar")
    testImplementation("junit:junit:4.12")
    androidTestImplementation("junit:junit:4.12")
    androidTestImplementation("androidx.test:runner:1.3.0")
}

val verifyReleaseNoDevPlugins = tasks.register("verifyReleaseNoDevPlugins") {
    group = "verification"
    description = "Fail fast if dev_dependency plugins (such as integration_test) remain in GeneratedPluginRegistrant for release."
    doLast {
        val registrant = file("src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java")
        if (registrant.isFile) {
            val content = registrant.readText(Charsets.UTF_8)
            if (content.contains("dev.flutter.plugins.integration_test.IntegrationTestPlugin")) {
                throw org.gradle.api.GradleException(
                    "GeneratedPluginRegistrant.java contains dev-only IntegrationTestPlugin. " +
                        "Run 'flutter build apk --release' or 'flutter build appbundle --release' without '--no-pub' so Flutter strips dev dependencies.",
                )
            }
        }
    }
}

tasks.matching { it.name.startsWith("compileRelease") }.configureEach {
    dependsOn(verifyReleaseNoDevPlugins)
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
