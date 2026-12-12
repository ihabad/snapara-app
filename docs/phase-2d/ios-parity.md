# iOS private storage parity

## Current evidence

The Windows host has Flutter and Android emulators. It has no `xcodebuild`, `swift` or `swiftc` on PATH, iOS simulator or attached iPhone. The existing Runner targets iOS 15 and carries its Flutter engine setup. Runner has no private-vault entry point, SQLCipher linkage, libsodium linkage, Keychain bridge, `LAContext` biometric/passcode bridge, preferences channel, or vault path. The separate [Swift package](../../ios/PrivateStorageFoundation/Package.swift) is source only. It has no dependency graph connection to Runner and has not been compiled or tested here.

### Step 3 Slices 3A–3D parity gap · 2026-12-11

- On Android, Slices 3A–3D promoted the encrypted vault (`sqlcipher-android`, `lazysodium-android`, Keystore key wrapping & HMAC-sealed 7-day offline grants), schema `v6`, `JournalCatalogDao` (`journeys`, `timeline_events`, `nutrition_entries`, `sleep_entries`, `activity_entries`, `habit_definitions`, `habit_logs`, `weight_records`, `measurement_records`, `photo_derivatives`, `recently_deleted`, `saved_studio_projects`, `vault_profile_settings`), `BiometricPrompt` presence enforcement, dynamic `FLAG_SECURE`, `SharedPreferences` settings bridge, Camera2 + local-only System Photo Picker (`ProductionMediaPlugin`, `CaptureMediaCodec`), `MediaCodec`/`PdfDocument`/Share Card exporter (`StudioExportEngine`), and Argon2id + `secretstream` `.snaparabak` Backup/Restore & Original ZIP export (`VaultBackupEngine`) into `main`.
- On iOS, equivalent `Runner` production channels (`app.snapara/private_vault`, `app.snapara/vault_media`, `app.snapara/preferences`), `AVFoundation` Camera/Video export & `PHPickerViewController`, `PDFKit`/`UIImage` face masking, `UIDocumentPickerViewController` SAF equivalent, `LAContext` device-owner authentication, iOS Keychain HMAC sealing, `FileProtectionType.complete`, and SQLCipher `v6` / `libsodium` XCFramework linkage remain **unimplemented and unverified** until an authorized macOS/Xcode workstation is available.

### Security Audit Remediation parity (Stages 1–3) · 2026-12-13

- Android now binds SAF tokens, staged capture files, and exported studio tickets to verified account + operation, enforces canonical/symlink confinement on bridge paths, streams `.snaparabak` media restores directly into `EncryptedMedia` without plaintext flash temp files, seals `lockVaultOnAppOpen` with Android Keystore AES-GCM, enforces verification-resend cooldown & 8+ char registration passwords in Flutter, and protects clean release APKs via R8 + `verifyReleaseNoDevPlugins`.
- Equivalent iOS hardening (`FileProtectionType.complete` temp-free restore streaming, Keychain `kSecAttrAccessibleWhenUnlockedThisDeviceOnly` security preference protection, App Attest App Check integration, and StoreKit 2 signed transaction validation) must be implemented and tested alongside the iOS Runner storage bring-up on macOS/Xcode before iOS beta/release admission.

| ADR boundary | Foundation and next verification |
| --- | --- |
| Keychain identity and keys | Keychain query scopes independent keys to a synthetic environment and account. It sets `kSecAttrAccessibleWhenUnlockedThisDeviceOnly` and disables synchronization. Create and load are separate. Missing, malformed and duplicate items return errors. Verify signed-app item creation, read while unlocked, denial while locked, reinstall behavior and hardware/device lifecycle. Apple documents that ThisDeviceOnly prevents migration to a different device. Actual backup contents need a separate inspection. [Apple Keychain policy](https://developer.apple.com/documentation/security/restricting-keychain-item-accessibility) |
| App support and protection | Foundation source prepares the synthetic partition directory under app support, checks resource types, reapplies the OS backup exclusion and uses `FileProtectionType.complete`. The fixture tests inspect the directory and a protected artifact. Verify at creation before writing sensitive bytes, for SQLCipher DB and sidecars, media, staging and after replacing/migrating each artifact. Test device lock and inspect backup/restore on supported devices. [Apple file protection](https://developer.apple.com/documentation/foundation/fileprotectiontype/complete) · [Apple backup exclusion](https://developer.apple.com/documentation/foundation/urlresourcevalues/isexcludedfrombackup) |
| Encrypted database | Use the official SQLCipher Community package as the first dependency candidate and verify its exact resolved version, BSD attribution, iOS binary linkage and effective cipher options on macOS. Require keyed open, `PRAGMA cipher_version`, encrypted headers, wrong-key denial and corrupt-catalog preservation. Verify complete file protection for journal/WAL/temp files and absence of plaintext SQLite fallback. [Zetetic Swift package](https://github.com/sqlcipher/SQLCipher.swift) |
| Authenticated media | Prefer the maintained official libsodium Apple XCFramework build, with reviewed provenance and release notices. Use ADR 0001 secretstream for authenticated chunks and final tags. Exercise wrong keys, modified media, account binding and end-to-end original hash equality. Confirm Android/iOS archive compatibility when the reviewed backup envelope exists. [libsodium Apple build instructions](https://doc.libsodium.org/installation) |
| Lifecycle and exports | Tie the signed test host to foreground state and protected-data notifications. Revoke verified leases, mask sensitive task snapshots, prove proper close/cleanup and validate the owner on the test host. Keychain access alone does not establish Face ID, a passcode policy or app-switcher privacy. Keep product backup, recovery, retention and deletion gated by D-05 and D-06. |

## macOS handoff

1. Use an approved macOS/Xcode host. From `ios/PrivateStorageFoundation`, run `swift package dump-package` and `xcodebuild -list`, then test the package scheme on an iOS simulator selected with `xcrun simctl list devices booted`. Review warnings and failures before wiring the package into a synthetic-only Runner configuration.
2. Use a signed synthetic app host on a physical iPhone with an approved development identity. Run the partition and file tests with Keychain available to that host. Extend verification to lock, key availability, actual backup/transfer, app switch, fault recovery, encrypted DB/media and original hashes. A macOS-only package test cannot stand in for these runtime checks.
3. Keep real data admission gated by a tested platform path, approved lifecycle policy, maintained crypto dependencies, audited local egress and release signing. Use synthetic, deterministic inputs for interoperability and corruption tests.

### Reproducible checks on an authorized Mac

Use a local copy of the reviewed repository. Check the installed toolchain and enumerate local iOS destinations:

```sh
xcodebuild -version
flutter doctor -v
xcrun simctl list devices available
xcrun xctrace list devices
cd ios/PrivateStorageFoundation
swift package dump-package
xcodebuild -list
```

Select the actual package scheme listed by Xcode and an installed iOS simulator. The device identifier in the command below is their local simulator identifier and belongs outside the report.

```sh
xcodebuild -scheme SnaparaPrivateStorageFoundation -destination 'platform=iOS Simulator,id=SIMULATOR_ID' test
```

Use the name emitted by `xcodebuild -list` if it differs. Record Xcode and SDK versions, exact destination, pass/fail counts, skipped tests and logs. The iOS device-owner adapter also needs a signed synthetic host to verify Face ID usage copy, native passcode fallback, enrollment changes, lock and cancellation. The sample package has no Runner linkage.

After creating the isolated Runner scheme and linking the reviewed SQLCipher and libsodium artifacts, build the simulator app with `flutter build ios --simulator --debug` from the repo root. Select the synthetic scheme and entry point when compiling or launching it. For the iPhone run, use an approved Apple development team and certificate, a separate test bundle ID and explicit device trust/Developer Mode, then use the local Xcode device destination. Verify the exact bundle before launch. Collect protected-data lock, backup exclusion, Keychain, media corruption, original hash, performance and recovery evidence separately for simulator and physical iPhone. Keep signing secrets in platform-managed storage. This plan requires no source upload, external CI or paid Mac service.
