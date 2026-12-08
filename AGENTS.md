# Snapara project instructions

## Product and design authority

- Follow the founder's explicit decisions and phase instructions. The native Flutter master governs functionality, business rules, security, and privacy. The Snapara V5 Apple Dark Full Atlas governs UI and UX. V4 is superseded.
- Follow the [Snapara Premium UI Standard](docs/design/SNAPARA_PREMIUM_UI_STANDARD.md) for every new or modified UI. Trace the work to the [V5 conformance matrix](docs/design/SNAPARA_V5_CONFORMANCE.md), reuse shared components, and review rendered evidence before claiming visual acceptance.
- Check the [master requirements](docs/product/README.md) and [V5 reference](docs/design/README.md) before implementing a feature. Record the reviewed source and section. If a source is missing or conflicting, document the gap and advance only the work supported by the accepted requirements.
- Preserve Today, Progress, Capture, Lifestyle, and Reports in that order. Require verified authentication before any product feature or private route. Keep demo or test data isolated and clearly identified.

## Enterprise engineering governance

- Apply the [enterprise governance source hierarchy](docs/governance/README.md), [Flutter Enterprise Engineering Playbook](docs/governance/sources/Flutter_Enterprise_Engineering_Playbook.pdf) and [mandatory founder requirements](docs/governance/sources/MANDATORY_ENGINEERING_REQUIREMENTS.md). Keep private data encrypted and on device under the native master. Apply generic cloud or growth controls only to approved surfaces.
- Before implementing a feature, identify the applicable [enterprise traceability requirements](docs/governance/REQUIREMENTS_TRACEABILITY.md), feature and design references, dependencies, subsystem owner and founder decisions. Review [architecture](docs/architecture.md), [system design](docs/governance/SYSTEM_DESIGN.md), [roadmap](docs/governance/DEVELOPMENT_ROADMAP.md) and [ADR 0001](docs/adr/0001-private-native-storage.md). Record security/privacy, concurrency, data integrity, failure and recovery, budgets, acceptance criteria and tests.
- Follow the [security policy](docs/governance/SECURITY.md), [security architecture](docs/governance/SECURITY_ARCHITECTURE.md), [threat model](docs/governance/THREAT_MODEL.md), [risk register](docs/governance/RISK_REGISTER.md) and [API security](docs/governance/API_SECURITY.md) and [control checklist](docs/governance/SECURITY_CHECKLIST.md). Update threat and risk evidence for boundary changes. Use only authorized environments and scopes.
- Apply [database design](docs/governance/DATABASE_DESIGN.md) and [privacy inventory](docs/governance/DATA_PRIVACY.md) before handling personal records. Review [test strategy](docs/governance/TESTING_STRATEGY.md), [performance targets](docs/governance/PERFORMANCE_BUDGET.md), [scaling triggers](docs/governance/SCALING_STRATEGY.md) and [cost constraints](docs/governance/INFRASTRUCTURE_COSTS.md). Authorize any staging spend, paid tool, technology replacement, production configuration or repository remote separately.
- After implementing, run applicable analysis, regression, device, security/privacy and resource checks. Record exact evidence, failures and untested scope in [development status](docs/implementation-progress.md), traceability and the phase report. Consult [incident response](docs/governance/INCIDENT_RESPONSE.md) and [release gates](docs/governance/RELEASE_CHECKLIST.md). Keep high and critical release blockers open until their mitigation is verified.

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
