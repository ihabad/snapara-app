# Snapara Phase 2D acceptance report

**2026-12-08 · Founder review checkpoint.** Android emulator validation is complete for the synthetic cases below. Physical Android, iOS build and runtime, actual OS backup/transfer and real private-data admission remain open. The Phase 2C review matched all 32 approved files and found no generated binary, acceptance ZIP, private record or high-confidence credential signature in the candidate set. The dedicated local commit is **`7b22496bda0175651eeb5c73104baff61e7c4a6c`** on `main`. The repository has no remote. Phase 2D is in the working tree for review.

## Scope and observed behavior

The founder subsequently accepted the synthetic emulator scope. The 23 reviewed files are committed locally at `f4341f1bcb0fb6698668defaf81aa109653ca856`. [Approved privacy rules and next checkpoint](../privacy-checkpoint/README.md)

| Boundary | Observed result |
| --- | --- |
| Encryption, isolation and key lifecycle | The Phase 2C suite reran against current source. Keyed SQLCipher rejected an incorrect key, excluded the plaintext SQLite header and preserved the corrupted catalog on a failed open. The media vault rejected a wrong key, changed ciphertext and a truncated pending file. Account/environment binding, exclusive writer, missing alias, corrupt wrapped keyset and migration rollback/retry passed. Android Keystore returned no encoded wrapping key and reported **software** for this emulator. Keyguard, biometric enrollment, hardware-backed strength and OS invalidation require physical devices. |
| Android process termination | ADB force-stopped the actual `app.snapara.local` process at reservation before file write, synced encrypted staging before publication, and synced publication before catalog commit. Each restarted in a new process, verified the previous original byte-for-byte, checked the expected absence or verified recovery of the interrupted record, emptied its pending journal and completed a subsequent write. |
| Storage pressure | Real `StatFs` preflight runs before reserving a media row, with a 1 MiB probe cushion in addition to payload bytes. The test injected low available space and `ENOSPC` before the staged file write. It verified preservation of prior bytes, no reservation on preflight rejection and successful reopen/retry after the injected failure. The existing truncated-file test covers corrupt staging separately. An actual full filesystem and power loss remain unexecuted. |
| Foreground and background | The test activity held `FLAG_SECURE` according to `dumpsys window windows`. ADB Home backgrounded the activity, the Dart app returned to foreground, and its old lease could no longer read. Reopening the same partition returned the unchanged original. The foreground token is also checked before native result delivery. Physical Recents capture, screen recording, OS lock, background timed policies and product app-lock UX require further verification. |
| Backup and transfer | The opted-in APK declared `allowBackup=false`, nine compiled legacy exclusions, and nine each under modern cloud backup and device transfer. `run-as app.snapara.local ls -d no_backup/snapara-phase2c-probe` confirmed the effective storage root. Backup Manager was activated but disabled and Google was the selected transport. These were read-only observations. Actual transport, restore and vendor device transfer were unexecuted. |
| Larger library and original integrity | Second Android suite wrote 96 deterministic encoded-byte fixtures totaling 60 MiB, reopened the vault, read and rehashed every original, and found the pending catalog empty. This exercises the byte vault. Image decoding, EXIF and actual HEIC/Live Photo workloads remain separate. |
| iOS | Source review found iOS 15 target and standard Flutter Runner setup. The isolated Swift package adds synthetic identity partitioning, device-only Keychain queries, distinct key creation/loading and complete file protection with OS-backup exclusions. It also includes two XCTest cases. Runner linking, SQLCipher, libsodium and OS behavior remain open. [iOS review and verification plan](ios-parity.md) |

The native Android bridge requires the existing local Firebase flag, storage flag and debug flavor. The Dart lifecycle fixture entry point starts a blank test surface and does not initialize Firebase. The default Android package contains no SQLCipher, libsodium or JNA libraries. The V5 UI, routes, production Firebase configuration and commercial scope remain at the approved baseline. [ADR 0001](../adr/0001-private-native-storage.md) · [Feature traceability](../requirements-traceability.md) · [Enterprise traceability](../governance/REQUIREMENTS_TRACEABILITY.md)

## Exact verification

Windows 11 with Flutter 3.50.2, Dart 3.14.2 and the existing Gradle/JBR environment. Storage and the auth regression used `emulator-5554`, x86_64, API 37, with 16,384-byte pages. The only other attached Android device was `emulator-5556`, also an emulator. The commands below used the locked Dart dependency graph.

| Command | Result |
| --- | --- |
| `flutter analyze --no-pub` | Exit 0, no issues. |
| `flutter test --no-pub --reporter expanded` | Exit 0. 53 passed, 0 failed, 0 skipped. |
| `flutter test --no-pub --reporter expanded -d emulator-5554 --flavor local integration_test/private_storage_probe_test.dart` | Both opt-ins enabled. Exit 0. 2 passed, 0 failed, 0 skipped. |
| `flutter test --no-pub --reporter expanded -d emulator-5554 --flavor local integration_test/storage_validation_test.dart` | Both opt-ins enabled. Exit 0. 1 passed, 0 failed, 0 skipped. |
| `.\dev\storage\verify_android_lifecycle.ps1 -Device emulator-5554` | Exit 0. Built and installed the local APK, then passed three actual force-stop/reopen cases and one secure-window/background/foreground case. PID pairs were 10606 → 10699, 10763 → 10831 and 10889 → 10962. |
| `flutter build apk --debug --no-pub` | Both opt-ins cleared. Exit 0. Built `app.snapara`. Launch evidence comes from the isolated local builds. |
| `npm.cmd exec --offline --yes --package=firebase-tools@15.38.1 -- firebase --config dev/firebase/firebase.json --project demo-snapara-phase2a emulators:exec --only auth,firestore "node --test dev/firebase/account-boundary.test.mjs"` | Exit 0. 11 passed, 0 failed, 0 skipped. Signed-out, cross-account, unknown/private records and client mutation protections passed. |
| Same Firebase emulator wrapper with `flutter test --no-pub --reporter expanded -d emulator-5554 --flavor local integration_test/local_authentication_test.dart` | Storage opt-in cleared. Latest auth-only APK installed and launched. Exit 0. 1 passed, 0 failed, 0 skipped. Registration, verification, sign-out, sign-in, password reset and second UID behavior passed. |
| `aapt2 dump badging`, `aapt2 dump xmltree`, ZIP native library listing, and `zipalign -c -P 16 4` | Normal and opted-in APK passed alignment and packaged SDK checks, min SDK 24 and target SDK 36. Normal and auth-only local APKs contained zero vault native libraries. Opt-in contained nine library files across three ABIs. Compiled backup config inspected. |
| `adb -s emulator-5554 shell bmgr enabled`, `bmgr activated` and `bmgr list transports` | Service activated, backup disabled, Google transport selected. No transport launched or changed. |
| `flutter devices`, `Get-Command xcodebuild,swift,swiftc -ErrorAction SilentlyContinue` and `flutter build ios --debug --no-pub` | Only Android emulators and web browsers detected. Native Apple tools absent. Flutter exited 64 before iOS compilation. Zero iOS tests executed. |
| Local Git and documentation checks | `git diff --check` passed with the repository's line-ending settings. All Phase 2D report links resolved. The bounded scan of 23 candidate paths found zero generated artifacts or high-confidence credential signatures. No Phase 2D paths are staged. |

Earlier attempts are retained locally under ignored `build/phase-2d/`. The combined Android integration command initially lost the Phase 2C suite to an ADB installation/cleanup error, while its Phase 2D test passed. The two dedicated reruns passed. The first lifecycle attempt passed all three process recoveries but timed out after backgrounding. A second attempt failed to receive the initial fixture route. Handling the inactive transition, starting each cold fixture in a fresh Android task and waiting for the actual background transition yielded a full pass. Run logs contain synthetic fixture events and aggregate measurements.

## Debug emulator measurements

The workload used eight 2 MiB and 88 512 KiB originals. The latest run measured **357 ms** to reopen, **75/198 ms** per write at p50/p95 and **3/13 ms** per authenticated read at p50/p95. Sampled process PSS was **172,410 KiB** before the loop, **177,581 KiB** at the largest sampled point and **174,005 KiB** at the end. PSS includes Flutter, Android runtime and native libraries. Samples were taken before and after batches of 16 operations. These are sampled debug results on one emulator. Continuous peak memory, pressure attacks, thermal behavior, native codecs and physical-device budgets remain unmeasured.

## Files changed in Phase 2D

| Paths | Purpose |
| --- | --- |
| `android/app/src/localStorage/kotlin/com/example/snapara_app/storage/{PartitionKeys,PrivateVault,StorageApplication}.kt` | Keystore inspection, space preflight, foreground epoch, secure window and revocation. |
| `android/app/src/localStorage/kotlin/com/example/snapara_app/storage/{ProcessInterruption,StorageValidation}.kt` | Deterministic native process, pressure and library test fixtures. |
| `lib/features/private_storage/domain/private_storage.dart`, `integration_test/storage_validation_test.dart` | Typed low-space failure and test invocation. |
| `dev/storage/phase_2d_probe.dart`, `dev/storage/verify_android_lifecycle.ps1` | Isolated lifecycle entry point and host runner. |
| `ios/PrivateStorageFoundation/Package.swift`, `Sources/SnaparaPrivateStorageFoundation/StorageProtection.swift`, `Tests/SnaparaPrivateStorageFoundationTests/StorageProtectionTests.swift` inside that package | Unwired iOS protection foundation and staged XCTest source. |
| `docs/phase-2d/{README,founder-decisions,ios-parity}.md`, `docs/phase-2c/README.md`, `docs/adr/0001-private-native-storage.md`, `docs/{implementation-progress,decision-register,requirements-traceability}.md` | Acceptance, previous checkpoint approval, parity, pending policies and native traceability. |
| `docs/governance/{DEVELOPMENT_ROADMAP,REQUIREMENTS_TRACEABILITY,RISK_REGISTER}.md` | Revised sequence, evidence and remaining release risks. |

There are no dependency additions in Phase 2D. Android keeps the already opted-in Phase 2C versions. The libsodium patch-provenance and native release SBOM items remain open. The Swift package uses Apple SDK modules and carries no new external dependency. [Phase 2C dependency review](../phase-2c/README.md#native-dependency-review) · [Risk register](../governance/RISK_REGISTER.md)

## Founder checkpoint

Review [D-05 and D-06](founder-decisions.md) for the proposed offline limit, OS biometric/device passcode, same-UID recovery, retention, verified deletion, independent encrypted backup and separately disclosed ZIP export. Each remains pending. The next recommended checkpoint is to build and test the isolated iOS package on macOS and run signed, synthetic storage validation on physical Android and iPhone. Require real backup/transfer, key/device lock, disk-full, physical performance and authenticated DB/media evidence before enabling personal-data capture. Full Smart Camera remains behind that storage review.
