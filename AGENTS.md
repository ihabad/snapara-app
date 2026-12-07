# Snapara project instructions

## Product and design authority

- Follow the founder's explicit decisions and phase instructions. The native Flutter master governs functionality, business rules, security, and privacy. The Snapara V5 Apple Dark Full Atlas governs UI and UX. V4 is superseded.
- Check the [master requirements](docs/product/README.md) and [V5 reference](docs/design/README.md) before implementing a feature. Record the reviewed source and section. If a source is missing or conflicting, document the gap and advance only the work supported by the accepted requirements.
- Preserve Today, Progress, Capture, Lifestyle, and Reports in that order. Require verified authentication before any product feature or private route. Keep demo or test data isolated and clearly identified.

## Flutter conventions

- Extend the existing feature-first app under `lib/features/`. Keep app composition and GoRouter in `lib/app/` and reusable theme and widget code in `lib/core/`.
- Keep ChangeNotifier state feature-owned. Inject typed repository interfaces into controllers. Keep platform and Firebase SDKs behind their respective service or repository boundary. Dispose state and subscriptions and preserve working Firebase bootstrap and client configuration.
- Reuse semantic V5 theme roles and shared components. Support screen readers, meaningful labels, adequate tap targets and contrast, large text, reduced motion where appropriate, and accessible manual alternatives. Use directional layout primitives.
- Keep user-visible strings in ARB files and preserve English, Spanish, Thai, Indonesian, and Vietnamese. Use locale-aware values and formatting. Verify material and app localization delegates for every supported locale.

## Privacy and integrity

- Private journey, photograph, lifestyle, health, audio, landmark, and derived records stay in app-private local storage. Keep them out of Firebase, telemetry, logs, crash payloads, remote inference, and automatic backups. Only explicit, user-controlled exports or encrypted backups may leave the device.
- Preserve original media bytes. Put alignment, edits, redactions, crops, thumbnails, and exports in separate derivatives. Delete originals only for a confirmed user deletion operation.
- Follow the [proposed account boundary](docs/firebase-account-boundary.md) once approved. Keep language and appearance preferences local. Account status and verified entitlements require trusted server writes. Keep secrets, signing material, and credentials out of code and Git.
- Never present a prototype, mock, missing integration, or hardcoded success state as working production functionality. Report observed behavior and identify unverified behavior.

## Verification and change control

- Run `flutter analyze`, `flutter test`, and an Android debug build for a phase checkpoint. Launch the latest build on a working emulator or device when available. Record outputs, device, failures, and scope that remains unverified. Verify native privacy and security features on supported devices before claiming them.
- Review new packages for Flutter and Dart compatibility, native support, maintenance, license, security, and data flows. Prefer existing dependencies and keep `pubspec.lock` reproducible. Document the reason for updates.
- Verify Git is rooted at `snapara_app` before Git operations. Scope work to that repository. Review candidate files for credentials, private files, and generated outputs before staging. Avoid resets, deletion of existing work, deployment, and remote writes without explicit authorization.
- Stop at the requested phase acceptance checkpoint. Update the [progress record](docs/implementation-progress.md) with evidence, remaining risks, and unresolved founder decisions. An approved proposal or mock does not count as implemented or tested.
