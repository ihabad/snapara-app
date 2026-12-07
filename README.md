# Snapara

Snapara is a native Flutter project for iOS and Android. The current build contains the developer counter screen and Android Firebase bootstrap. The Phase 1 foundation gives upcoming product features a shared app shell, routing, themes, localization, state management, and a local repository pattern.

## Development

The verified toolchain uses Flutter 3.50.2 stable and Dart 3.14.2. Android builds use SDK 36 and require a Java 25 Gradle daemon. Flutter uses the Android Studio bundled JDK on the current Windows setup.

Run these commands from the project directory.

```sh
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
flutter build apk --debug
```
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

Edit the ARB files under `lib/l10n/` and regenerate localization after string changes. The Android debug entry point uses the existing `app.snapara` registration for Firebase project `snapara-app-6c224`. iOS provisioning and device verification are tracked below.

- [Architecture and decisions](docs/architecture.md)
- [V5 design reference](docs/design/README.md)
- [Master product requirements](docs/product/README.md)
- [Phase 1 work and acceptance checkpoint](docs/implementation-progress.md)
- [Phase 1B acceptance report](docs/phase-1b-acceptance.md)
- [Local Firebase verification](dev/firebase/README.md)
- [Decision register](docs/decision-register.md)
- [Requirements traceability](docs/requirements-traceability.md)
- [Phase 2A acceptance report](docs/phase-2a-acceptance.md)
