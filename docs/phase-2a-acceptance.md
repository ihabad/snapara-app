# Phase 2A acceptance report

The approved local Phase 2A foundation passed its acceptance checks. It extends the existing Snapara app with isolated Firebase verification and an Android development sign-in flow. Product routes, live provider setup, backend provisioning, and private storage implementation are outside the verified boundary. The [decision register](decision-register.md) and [traceability matrix](requirements-traceability.md) track those requirements and gates.

## Implementation completed

- Verified the two [V5](design/README.md) and [native master](product/README.md) copies against the Downloads originals and their previously recorded SHA-256 digests. The V5 file has 179 prototype state definitions. Its visual authority and the native master’s five destinations and verified entry requirements are recorded.
- Added a loopback-only Auth and Firestore harness for `demo-snapara-phase2a`. The rules allow exact-path reads of an authorized owner’s allowlisted active account and entitlement. Client mutations, lists, unrelated paths, private records and malformed privileged documents are denied in the exercised cases.
- Added an opt-in, debug-only Android variant using `app.snapara.local`. Its Flutter entry point checks the local flavor and demo Firebase project before connecting to Auth. Android packages the emulator host as its sole cleartext exception for this variant. The original `app.snapara` bootstrap and Firebase client file were preserved.
- Added the Firebase authentication repository, ChangeNotifier session gate, GoRouter protected preview, and localized development controls for registration, verification, sign-in, logout, and reset. The preview contains no product or private data. The controller discards verification results superseded by a different session.
- Finalized the [native storage ADR](adr/0001-private-native-storage.md) covering SQLCipher, authenticated media, protected keys, account partitions, original-media integrity, backup, recovery, deletion, and platform validation. Encryption, migrations, and backup recovery remain unimplemented.

## Files created and modified

| Area | Paths |
| --- | --- |
| Android isolation | `android/app/build.gradle.kts`, `android/app/src/local/AndroidManifest.xml`, `android/app/src/local/google-services.json`, `android/app/src/local/res/xml/snapara_local_network.xml` |
| Flutter auth and routing | `lib/main_emulator.dart`, `lib/app/app_router.dart`, `lib/app/snapara_app.dart`, `lib/features/authentication/data/authentication_repository.dart`, `lib/features/authentication/data/firebase_authentication_repository.dart`, `lib/features/authentication/presentation/authentication_controller.dart`, `lib/features/authentication/presentation/local_authentication_page.dart` |
| Localization and dependencies | `lib/l10n/app_en.arb`, `app_es.arb`, `app_th.arb`, `app_id.arb`, and `app_vi.arb`, plus `pubspec.yaml` and `pubspec.lock` for the Flutter SDK’s `integration_test` dev dependency |
| Automated verification | `test/authentication_gate_test.dart`, `integration_test/local_authentication_test.dart`, `dev/firebase/firebase.json`, `dev/firebase/firestore.rules`, `dev/firebase/account-boundary.test.mjs`, `dev/firebase/README.md` |
| Verified references | `docs/design/Snapara_V5_Apple_Dark_Full_Atlas.html`, `docs/product/Snapara_Final_Flutter_Master_Prompt_V1.txt`, and each directory’s `README.md` |
| Architecture and acceptance | `README.md`, `docs/architecture.md`, `docs/firebase-account-boundary.md`, `docs/adr/0001-private-native-storage.md`, `docs/decision-register.md`, `docs/requirements-traceability.md`, `docs/implementation-progress.md`, and this report |

Git resolves to the dedicated app repository on `main`. The initial commit is still pending. The index is empty, so the review used project-scoped status, a file inventory, and direct inspection. The review found 166 proposed paths, screened 130 text files, and found zero unexpected credential or generated artifact paths. No files were staged or committed.

## Verification

| Check | Observed result |
| --- | --- |
| Toolchain | Flutter Doctor passed with Flutter 3.50.2, Dart 3.14.2, Android SDK Build Tools 36.0.0 and Android Studio Java 25. Node 24.16.0 and Firebase CLI 15.38.1 ran the emulators. Existing FlutterFire, GoRouter and Material UI versions remained resolved. |
| Format and `flutter analyze --no-pub` | Passed. Final analyzer exit 0 with zero issues. |
| `flutter test --no-pub --reporter expanded` | All 11 passed. This includes signed-out and unverified deep links, rejection of an old check succeeding after an account switch, verification service failure, sign-out, five locales, and the existing counter. |
| Loopback Firebase suite | 11 reported passed and zero failed, including the enclosing Node test. It covered Auth registration, verification, password reset, profile and entitlement isolation, synthetic Google and Apple claims, trusted fixture grant/revocation, and unauthorized read and write denials. |
| Default Android debug build | Passed. The APK is `app.snapara` and packages `snapara-app-6c224` without the local network policy. |
| Local Android debug build | Passed. The APK is `app.snapara.local` and packages `demo-snapara-phase2a`. Gradle exposes the local debug assemble task and omits a local release task. Both APKs keep Android backup disabled. |
| Android SDK integration flow | Passed on Pixel 9 `emulator-5554`, API 37. One end-to-end test installed and launched the latest local APK, registered, resent and applied email verification, signed out, signed back in, reset the password, rejected the old password, accepted the new one, and confirmed that switching to a second unverified UID kept the verified preview closed. Exit 0. |
| iOS | Not built or run. Windows cannot validate Xcode, Apple entitlements, native Keychain behavior, or an iOS Firebase registration. |

Earlier runs exposed one analyzer lint, a missing Gradle local task, and integration harness failures around disabled controls, email normalization during code lookup, and duplicate controls during route animation. The fixes were verified by the final clean analyzer run and passing Android integration run.

## Security verification and remaining decisions

- Firebase operations in the suites used synthetic accounts and local endpoints. No production settings, rules, user data, provider configuration, or published builds were changed.
- The Account rules tests establish client isolation, including denial of cross-user profiles and entitlements, signed-out and anonymous reads, stale unverified tokens, blocked account states, and private data paths. Synthetic identity-provider claims verify rule behavior. They do not establish live Google or Apple sign-in, email delivery, verified link handling in production, or Firebase IAM access.
- Required next decisions are staging ownership and real OAuth configuration, username normalization and account metadata, bounded offline session access, recovery and deletion expectations, bulk export policy, and authoritative store expiry/grace/refund behavior. Live store transactions, trusted-writer validation, revocation, and deployed rules remain unexecuted.
- Native at-rest encryption, recovery, account partitioning, and backup exclusions still require implementation and supported physical-device verification. The packaged Android backup opt-out is an observed manifest setting. iOS backup exclusions and Android vendor device transfer are unverified. Production Android signing and Apple provisioning remain release gates.

## Checkpoint decision

Accept Phase 2A for the isolated engineering scope. Phase 2B remains closed. Authorize a limited staging verification slice once the test project and real provider access are approved. Keep user-facing authentication and storage rollout gated by the staging, trusted-writer, and native-device checks above.
