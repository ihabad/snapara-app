# Phase 1B acceptance report

**Checkpoint: Evidence complete for foundation hardening.** The account boundary, rules, and native storage are proposals. The app launched with its existing development counter, Firebase bootstrap, GoRouter, ChangeNotifier, repository interface, and five supported locales.

## Files and scope

| Change | Files |
| --- | --- |
| Created | [AGENTS.md](../AGENTS.md), [Firebase account proposal](firebase-account-boundary.md), [ADR 0001 for private native storage](adr/0001-private-native-storage.md), and this report |
| Updated | [README.md](../README.md), [implementation progress](implementation-progress.md), [V5 reference index](design/README.md), and [product requirements index](product/README.md) |
| Initialized | Dedicated local `.git` metadata in the app directory. Parent Git HEAD, configuration, and any index matched the pre-init check. |

The application code, dependencies, and Firebase files were preserved. Phase 1B adds no product screens, sign-in flows, Firebase accounts, deployed rules, or private storage code.

## Dedicated Git and initial commit proposal

- Root is `C:/Users/ihaba/AndroidStudioProjects/snapara_app`. Branch `main` has zero commits, zero staged or tracked paths, and zero remotes.
- Proposed initial commit covers the Flutter app shell, theme and counter feature, ARB sources and localization configuration, widget tests, native and web scaffolding, platform launcher assets, SDK metadata, dependency declarations and lockfile, ignore rules, and the project docs above.
- Keep the Android Firebase client file in the candidate set. It contains the expected mobile client configuration for `app.snapara` in `snapara-app-6c224`. Its client identifiers and Firebase API key are distinct from service-account credentials, which remain excluded.
- Generated files, local SDK properties, IDE state, packaged binaries, signing assets, backups, and untracked secrets are outside the commit proposal. The original vendor and founder reference copies remain in Downloads. Review the proposed contents before staging and committing.

| Proposed contents | Files |
| --- | ---: |
| Root instructions, readme, Flutter and Git configuration, and lockfile | 8 |
| Dart code and ARB sources | 14 |
| Widget tests | 1 |
| Architecture, references, and acceptance docs | 7 |
| Platform templates and assets for Android, iOS, Linux, macOS, web, and Windows | 117 |
| **Total** | **147** |

The candidate review inspected 111 text files for secret markers and checked 36 platform image assets by path and file signature. It found zero unexpected paths and zero credential-pattern findings outside the expected Firebase mobile client configuration. All 21 ignore probes and 8 visibility probes passed. User-level excludes produced the same candidate set. The candidate review is a point-in-time check and should be repeated when files are added.

## Reference verification and discrepancies

- V5 was verified at `C:/Users/ihaba/Downloads/Snapara_V5_Apple_Dark_Full_Atlas.html` with 179 prototype states. Its in-project copy under `docs/design/` is pending. V5 governs visual implementation. V4 is superseded.
- The native master was verified at `C:/Users/ihaba/Downloads/Snapara_Final_Flutter_Master_Prompt_V1.txt`. Its in-project copy under `docs/product/` is pending. §§2 and 7 govern privacy and data placement. §§11 and 49 govern verified entry and the five destinations. The reference indexes record the file hashes.
- The master references an earlier 151-screen inventory. The V5 prototype contains 179 states. Map requirements to native features in later phases and verify the actual behaviors.
- The master’s earlier ZIP export wording and later encrypted backup policy need a decision on whether a separate bulk ZIP export is supported. User-controlled encrypted restore is the recovery design. The master’s broader Phase 1 includes implementation of auth and local encryption. The founder explicitly scoped this checkpoint to readiness and proposals.

## Engineering verification

| Check | Observed result |
| --- | --- |
| `flutter analyze --no-pub` | Exit 0, zero issues. |
| `flutter test --no-pub --reporter expanded` | Exit 0, eight widget tests passed for the counter, five locales, V5 dark mode, and large text. |
| `flutter build apk --debug --no-pub` | Exit 0. Built `build/app/outputs/flutter-apk/app-debug.apk`. Package `app.snapara`, min SDK 24, compile and target SDK 36. |
| Latest Android launch | Installed successfully on `emulator-5554`, Pixel 9 AVD, Android API 37. `am start -W` returned `Status: ok` for `app.snapara/com.example.snapara_app.MainActivity`. Android reported the activity resumed. |
| Firebase startup | The launched process logged `Firebase project: snapara-app-6c224`, stayed running through the smoke check, and had no detected fatal startup error. The Firebase configuration and `lib/main.dart` matched their pre-build hashes. |
| Firestore, encryption, and iOS | Proposed rules and native privacy tests await implementation. No rules or provider tests were run. iOS build and runtime verification need a provisioned Apple app and Xcode. |

## Decisions and risks

- The Firebase proposal keeps identity and email in Auth, limits profile fields and server-controlled metadata, and reserves entitlement changes for trusted services. It excludes `photoUrl`, device preferences, and all private records from Firestore. Production provider enablement, deployed rules, IAM, and the real Apple and Google token claims need verification in an approved environment.
- The storage ADR selects SQLCipher, authenticated encrypted media, platform-protected keys, UID isolation, recoverable writes, and user-controlled encrypted backup. Validate bindings and licenses, key invalidation, backup/restore format, nonportable device keys, Android device transfer, iOS exclusions, codec temporary files, migrations, and deletion on supported devices before collecting private data.
- Confirm the account schema and server trust model, username normalization, Apple provider verification fallback if needed, offline session limits, recovery and deletion policy, and any separately disclosed bulk ZIP export. Place the authoritative reference copies in the project for future screen work. Production Android signing and iOS Firebase provisioning remain release gates.

**Phase 2A readiness:** The foundation can support verified-authentication implementation once the account proposal and non-production provider/Console verification are approved. Full authentication, private storage, and V5 feature screens have not started at this checkpoint.

## Enterprise governance addendum · 2026-12-08

The [enterprise governance addendum](governance/README.md) extends this historical Phase 1B foundation with the supplied playbook, full requirements register, security and risk models, roadmap and release gates. The founder approved the enterprise documentation baseline for its local scope. Subsequent accepted checkpoints carry forward with their original scope.
