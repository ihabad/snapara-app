# Snapara Android Release Signing & Verification Guide

- **Application ID:** `app.snapara` (`android/app/build.gradle.kts`, preserved across all commercial releases).
- **Android Namespace:** `com.example.snapara_app` (retained intentionally; no functional or Play Store benefit to renaming Kotlin package identifiers, avoiding churn in R8 rules, native JNI bridges, and tests).
- **Zero Debug Fallback:** `buildTypes.release` never falls back to the debug keystore. Without `android/key.properties`, `release` stays unsigned (`Config: none`).

## Generating and Configuring an Upload Keystore (Outside Git)

1. Generate a private upload keystore outside the repository (e.g., inside a secure operator directory or CI secrets vault, never under `snapara_app/` or Git):
   ```powershell
   keytool -genkeypair -v -keystore C:\secure\snapara-upload.jks -storetype PKCS12 -keyalg RSA -keysize 2048 -validity 10000 -alias snapara-upload
   ```
2. Create `android/key.properties` locally (ignored by `.gitignore`) or populate it dynamically in an isolated CI release runner:
   ```properties
   storeFile=C:/secure/snapara-upload.jks
   storePassword=<operator-supplied>
   keyAlias=snapara-upload
   keyPassword=<operator-supplied>
   ```
3. Register the **Play App Signing** certificate SHA-1 and SHA-256 (plus local upload key fingerprints for internal test tracks) in Firebase Console (`app.snapara`) and Google Cloud Console API key restrictions before building release bundles for distribution.

## Building & Verifying a Commercial Bundle

1. Always build cleanly **without `--no-pub`** so Flutter's release plugin injection strips dev-only plugins (such as `integration_test`) before R8 shrinking (`isMinifyEnabled = true`, `isShrinkResources = true`):
   ```powershell
   flutter build appbundle --release
   ```
2. Verify signing and absence of debug signatures or dev plugins before uploading to Play Console:
   ```powershell
   cd android; .\gradlew :app:signingReport
   apksigner verify --print-certs ..\build\app\outputs\flutter-apk\app-release.apk
   ```
3. Validate release-mode runtime execution on a physical Android device or supported emulator (`flutter run --release`): SQLCipher `v6`, libsodium (`JNA`), `BiometricPrompt`, Camera2, Photo Picker, PDF/MP4 Studio exports, and `.snaparabak` restore round-trip.
