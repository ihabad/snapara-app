# Snapara privacy and physical-device checkpoint

**2026-12-08 · Founder review.** Phase 2D was accepted for the documented synthetic Android emulator scope and committed locally as `f4341f1bcb0fb6698668defaf81aa109653ca856`. Exactly 23 previously reviewed files entered that commit. The candidate scan found zero high-confidence credential signatures and zero excluded artifact or signing paths. The project has no remote. This checkpoint records D-05.1–D-05.6 and D-06 as approved policies and leaves the new work in the working tree for review. [Approved policies](approved-policies.md) · [Decision register](../decision-register.md)

## Device availability

| Platform | Observation and boundary |
| --- | --- |
| Android phone | The founder confirmed a phone is available. Standard ADB repeatedly showed only `emulator-5554` (16 KiB Android x86_64) and `emulator-5556` (Android x86_64). Zero physical transports, including unauthorized transports, were detected. Flutter’s isolated-device discovery showed the working emulator and browsers only. Manufacturer, phone model, OS/API, ABI and RAM could not be read. No physical APK was installed or launched. |
| iPhone | The founder confirmed an iPhone is available. Windows lacks macOS, Xcode, Swift and the iOS SDK. The device cannot be built for, signed or tested from this environment. No source was uploaded and no external runner was used. [macOS build and device handoff](../phase-2d/ios-parity.md#reproducible-checks-on-an-authorized-mac) |
| Physical V5 review | Unexecuted because the phone was absent from ADB. The fixture can launch the existing synthetic V5 showcase after storage checks. It uses the same shared components and needs on-device review for typography, spacing, large text, TalkBack, navigation and interaction. |

The first Flutter Android discovery hung during ADB property queries on the second emulator. The stalled test was stopped and a temporary loopback ADB server limited to the working emulator was used for Flutter tests. Normal ADB remained available for physical USB discovery. No system backup settings or existing physical device data were changed. [ADB environment reference](https://android.googlesource.com/platform/packages/modules/adb/+/refs/heads/main/docs/user/adb.1.md)

### Physical connection retry · 2026-12-09

After the founder reported connecting the phone, standard `adb devices -l` still listed only `emulator-5554` and `emulator-5556`, with zero non-emulator transports, including unauthorized devices. Windows enumerated zero portable devices and zero Android/ADB interfaces. The normal Flutter discovery stalled. A temporary discovery server that skipped the second emulator returned one x86_64 Android emulator and zero physical Android candidates. The temporary server was closed.

The existing isolated APK was checked without rebuilding. SHA-256 was `117332f89ff8568ecd525a1ed69680c97736ada6852c8474898db627ccbebb4f`. It identifies as `app.snapara.local.physicalprobe`, includes arm64-v8a, passed 16 KiB alignment, and retains the backup opt-out. Its manifest has no Firebase initializer or Internet, camera, microphone, photo or external-storage permissions. Zero physical tests were executed. No package was installed and the emulator test suites were not repeated.

## Implementation and verification boundaries

| Decision | Implemented and exercised | Remaining |
| --- | --- | --- |
| D-05.1 offline | Flutter grants cap at seven days, require current same-account foreground owner authorization and expire with monotonic and wall consistency checks. Tests reject unrelated accounts/environments, cached or failed renewal, old results after account switch, revocation, reboot and suspect time. Android probe sampled OS boot/elapsed clock. The bounded implementation requires reconnect after reboot or unverifiable clocks and never deletes data on expiry. | Authenticated native persistence, durable revocation and a verified product authority; physical clock and reboot tests. |
| D-05.2 app lock | Flutter lease checks reject missing credentials and stale results. An inactive native dialog can finish once, with access restored only on foreground. Existing Android secure-window and background revocation tests passed. The isolated Swift source adds LocalAuthentication owner policy and cancellation. | Credential-backed Android/iPhone prompts, actual biometrics, device lock and enrollment behavior, integration of native outcomes into product routes. Emulator reports credential required. |
| D-05.3 / D-05.6 recovery and encrypted backup | Checked explicit confirmation, same account, authenticated archive, verified staged originals and fresh keys as prerequisites. Local policy approves Free/Pro backups and the native handoff defines protected staging and rollback. | The encrypted archive format, password/recovery-key handling, reminders, rollback-safe promotion, selected providers and integrity tests. No backup/restore was executed. |
| D-05.4 retention | Tested 30-day cap, original expiry on retry, expiry/rollback denial and exclusion from new archives. | Catalog wiring, actual purge scheduling and a trusted clock source for retention across process and device lifecycle. |
| D-05.5 deletion | Tested separate authorization for local erase and confirmed, freshly reauthenticated same-account erasure. Added the Google Play web entry requirement. | Storage erasure, recoverable partial-failure state, trusted staging service, backend retention and published web entry. No erasure service is enabled. |
| D-06 original ZIP | Tested exact same-owner active scope, destination and unencrypted/metadata disclosure, and stale approval rejection. A separate Android fixture used `ZipOutputStream` in memory to encode real synthetic PNG bytes. It verified original bytes and SHA-256 and rejected a foreign partition, duplicate selections and derivatives. | Connect the scope approval to a safe document handoff, then verify scoped temporary-data cleanup after success, failure and interruption. The adapter produced no plaintext temporary file in the exercised fixture. |

Android uses the existing opt-in storage host and protected partition boundaries. iOS retains the independent Keychain and file-protection package. Its new native owner-authentication source has no Runner linkage. Exact Apple SQLCipher and libsodium linking, authenticated data compatibility and Flutter host wiring are gated on macOS. This work adds no production screens, camera operation, Firebase configuration or paid service. [Native and Smart Camera handoff](native-handoff.md)

## Exact test evidence

| Command or suite | Result |
| --- | --- |
| `flutter analyze --no-pub` and `flutter test --no-pub --reporter expanded` | Exit 0 for both. Analyzer clean. 64 passed, 0 failed, 0 skipped, including 11 new policy tests. |
| `flutter test --no-pub --reporter expanded -d emulator-5554 --flavor local integration_test/privacy_policy_probe_test.dart` | With local storage and Firebase flags, exit 0, 2 passed. OS facts showed an available boot sample and required device credentials. Native original PNG ZIP passed. |
| Same command with `integration_test/private_storage_probe_test.dart` and `integration_test/storage_validation_test.dart` individually | Exit 0 for each. 2 and 1 passed. SQLCipher, wrong keys, ciphertext/catalog corruption, partition isolation, recovery, 96 original fixtures and sampled memory reran. |
| `.\dev\storage\verify_android_lifecycle.ps1 -Device emulator-5554` | Exit 0. Three process recovery boundaries and secure-window/background protected access passed under the existing local flavor. |
| `.\dev\storage\verify_android_lifecycle.ps1 -Device emulator-5554 -IsolatedFixture -Showcase` | Exit 0. APK manifest, safe install, generated PNG ZIP, native fault suite, 96-original workload, three process recoveries and background privacy passed. ADB confirmed the fixture activity resumed after the showcase launch. The no-network fixture emitted a Dart VM-service socket denial during startup and completed the tests. This was emulator evidence. |
| `flutter build apk --debug --no-pub`, isolated APK rebuild, `aapt2` and `zipalign -c -P 16 4` | Both builds and both alignments exited 0. The normal APK retains its Firebase resources and initializer and excludes vault libraries. The isolated APK has nine vault library files for three ABIs, with Internet permission, Firebase resource and Firebase initializer absent. |
| `npm.cmd exec --offline --yes --package=firebase-tools@15.38.1 -- firebase --config dev/firebase/firebase.json --project demo-snapara-phase2a emulators:exec --only auth,firestore "node --test dev/firebase/account-boundary.test.mjs"` | Exit 0, 11 passed, 0 failed or skipped. |
| Same emulator wrapper with `flutter test --no-pub --reporter expanded -d emulator-5554 --flavor local integration_test/local_authentication_test.dart` | Exit 0. 1 passed, 0 failed or skipped. Auth-only APK installed and ran and contained zero vault native libraries. Verification, sign-out, password reset and account-switch regression passed. |
| Physical storage, real backup/transfer, physical display and iOS | 0 run. No physical ADB connection. On Windows no Xcode, SDK or signed iOS host. |

Earlier analyzer runs found brace-style lints and the first combined device discovery stalled. No test count includes a stalled or unexecuted case. Local logs are under ignored `build/privacy-checkpoint/`.

### Measured emulator performance

The regular storage probe wrote and reopened 96 originals totaling 60 MiB on API 37, x86_64, 16 KiB pages. Reopen took **347 ms**. Write p50/p95 was **45/110 ms** and read p50/p95 was **3/11 ms**. Sampled PSS was **172,054 KiB** initially, **175,961 KiB** maximum sampled and **170,257 KiB** at the end. KeyInfo reported **software**. This is a debug synthetic workload and includes Flutter/runtime memory. Physical hardware backing, vendor transfer, actual low-disk behavior and representative camera workloads remain unverified.

The isolated no-network fixture independently ran the 60 MiB workload on the same emulator. Reopen was **819 ms**, write p50/p95 was **136/493 ms**, read p50/p95 was **10/33 ms**, and sampled PSS was **181,135 / 185,500 / 183,364 KiB** for initial, maximum sample and final. These are two debug samples with different test sequences and runtime load.

## Safe physical continuation

When ADB shows one authorized physical transport, record manufacturer and model, Android/API, supported ABIs, low-RAM flag, total RAM and page size. Keep the transport identifier local. Review script paths and package, confirm a supported OS and enough space, then use `.\dev\storage\verify_android_lifecycle.ps1 -Device $selectedDevice -IsolatedFixture -Showcase`. The isolated debug package is `app.snapara.local.physicalprobe`. It refuses to replace an installed package and checks at least 512 MiB available. The script force-stops only its own new app and writes bounded generated media. Package inspection checks removal of Internet permission and the default Firebase initializer. The fixture stays installed for review. Use the owner’s existing lock configuration to run separately observed device lock and credential challenges. The verified host artifact is `build/privacy-checkpoint/physical-fixture.apk`.

The existing Android packages still use SQLCipher 4.21.0, AndroidX SQLite 2.7.0, LazySodium Android 5.2.0 with libsodium 1.0.20, and JNA 5.19.1. No native dependency was added. Upstream patch provenance, signed distribution, notices and the complete SBOM remain release gates. [Dependency provenance](../phase-2c/README.md#native-dependency-review) · [Risk register](../governance/RISK_REGISTER.md)

## Files and next checkpoint

The diff covers Android local storage and fixture packaging, `dev/storage/phase_2d_probe.dart` and its runner, Flutter privacy policies and the Android channel adapter, unit and integration tests, isolated Swift device authentication, and the roadmap, decisions, traceability, release and parity records. No dependency lock or production Firebase resource changed.

Run the isolated Android validation and physical V5 review as soon as the authorized transport is visible. Independently harden protected offline persistence and the synthetic archive interfaces. Validate iOS on an authorized Mac and iPhone before enabling private data on iOS. Native storage, device owner authentication and backup/restore gates precede real capture. [Roadmap](../governance/DEVELOPMENT_ROADMAP.md) · [Native implementation handoff](native-handoff.md)
