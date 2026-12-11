# Phase 1 acceptance checkpoint

See the [Phase 1B acceptance report](phase-1b-acceptance.md) for the dedicated Git repository and baseline Android startup, and the [Phase 2A acceptance report](phase-2a-acceptance.md) for the isolated Auth and Firestore verification.

## Reference review

| Reference | Finding |
| --- | --- |
| [Master product requirements](product/README.md) | Authoritative for functionality, business rules, privacy, security, and founder decisions. The previously reviewed native Flutter master specifies verified accounts, private local data, original media preservation, five launch languages, and Today, Progress, Capture, Lifestyle, and Reports. |
| [V5 Apple Dark Full Atlas](design/README.md) | Authoritative for UI and UX. It contains 179 prototype states. Verify native behavior in Flutter as each feature is built. |
| V4 and earlier product briefs | V4 is superseded. The native master governs over older two-tab and optional privacy-mode descriptions. |

Phase 2A copied and verified the V5 HTML and native master in their linked project folders. This checkpoint uses V5 colors verified from the local atlas. Phase 1B added project-level [AGENTS.md](../AGENTS.md).

## Work completed

- Feature-first layout, app composition, declarative navigation, and the existing counter behavior through the app entry point.
- The verified V5 dark palette, light and dark themes, semantic theme roles, two reusable layouts, and localized demo strings for five launch locales.
- Testable feature state and a repository interface backed by in-memory data. Firebase still initializes through the existing Android client configuration.
- Android automatic backup opt-out and resolution of the startup string-interpolation analyzer lint.

## Git scope and ignore rules

During Phase 1, Git resolved the app through the home-directory repository at `C:/Users/ihaba`. The project had 149 visible untracked files and zero tracked files before the ignore update. Phase 1B initialized the dedicated app-rooted repository and left the parent Git metadata unchanged.

The updated ignore rules cover nested native build outputs and caches, regenerable plugin registrants, the existing Dart backup file, packaged binaries, local environment files, service-account credentials, and signing material. Visible untracked paths dropped to 143 after adding the two reference-folder guides. The Firebase Android client configuration, Gradle wrapper configuration, and dependency lockfile are visible. Existing files are still on disk.

## Verification

| Check | Result |
| --- | --- |
| Dependency resolution and localization generation | Passed. Router 18.1.5 and its logging dependency resolved. Existing package versions stayed pinned. |
| `flutter analyze --no-pub` | Passed with zero issues. |
| `flutter test --no-pub` | All eight widget tests passed. Coverage includes the counter, all five locales, V5 dark colors on system theme change, and a small layout at 200% text scaling. |
| `flutter build apk --debug --no-pub` | Passed. APK inspection confirmed `app.snapara`, Firebase project `snapara-app-6c224`, min SDK 24, target SDK 36, and Android backup opt-out. |
| Project Git ignore rules | Passed for 37 artifact or credential path examples and 10 paths intended to stay visible. Zero app files are tracked. |
| Phase 1B device launch | Latest APK installed and launched at the Phase 1B checkpoint. Android resumed the app and Firebase initialized for the expected project. |
| iOS build and startup | Pending Apple app configuration and verification with Xcode on macOS. |

## Outstanding work before product feature acceptance

1. Review the proposed local initial commit. Remote setup is a separate decision.
2. Confirm the approved Firebase account fields before implementing verified email, Google, or Apple sign-in. The earlier proposed profile includes `language` and `photoUrl`. The native spec keeps preferences local and constrains photo movement. Verify Firebase Console provider settings, Firestore rules, and Android signing fingerprints before using live accounts.
3. Design and verify the encrypted private database, file storage, and keys for iOS and Android. Test user-controlled backup and export, account isolation, and original preservation before accepting private data. Authentication and local encryption remain open in the broader Flutter V1 Phase 1 gate.
4. Provision the iOS bundle and Firebase registration on macOS and run simulator and physical-device checks. Configure production Android signing and register release fingerprints. Gradle currently uses the debug key for release builds. Track the AGP compatibility warnings for the legacy DSL and Kotlin opt-outs ahead of future toolchain changes.
5. After acceptance, build the verified entry and account boundary, then the local journey and media repositories. Validate a narrow slice of native screens against V5 before expanding implementation.

## Historical checkpoint · limited Phase 2B

The founder accepted Phase 2A for its verified local engineering scope. The reviewed baseline is committed on local `main` as `6250a2e`. D-08a is complete. The [Phase 2B acceptance report](phase-2b/README.md) covers the design system, representative Android showcase, rendered evidence and regressions. The visual approval was still pending at that checkpoint. The [staging checklist](staging-configuration-checklist.md) records preparation only. Follow the [decision register](decision-register.md) for all remaining founder and live-platform gates.

## Phase 1B enterprise and Phase 2B.1 review evidence · 2026-12-08

- [Phase 2B.1](phase-2b.1/README.md) refines the existing showcase and documents its Android before/after evidence, regressions and founder visual checkpoint. The premium standard and 179-state register govern future UI.
- The [Phase 1B enterprise governance addendum](governance/README.md) incorporates the newly supplied engineering sources, risk register, current assessment and enterprise requirements. The existing local Phase 2A and engineering Phase 2B acceptances carry forward. The two current reviews do not grant Phase 3, production, staging or commerce authorization.

## Founder approval and Phase 2C checkpoint · 2026-12-08

The founder approved the Phase 1B enterprise baseline and Phase 2B.1 visual foundation for local and synthetic use. Git checkpoint `84a738bcc12b66c8e18fa6c4c330c7a6e2a3a240` records those changes on local `main`. The acceptance ZIP is excluded. No remote is configured.

The [reconciled roadmap](governance/DEVELOPMENT_ROADMAP.md) follows native master §10.1. Encrypted local storage precedes actual camera and media work, which precedes comparison and progress. The showcase provides visual evidence.

Phase 2C adds a bounded synthetic Android vault for early proof of the private storage architecture. It runs only with the Android local debug opt-in. See the [acceptance report](phase-2c/README.md), [enterprise traceability](governance/REQUIREMENTS_TRACEABILITY.md) and [risk register](governance/RISK_REGISTER.md) for results and open evidence. D-05 and D-06 remain gated. Review the storage checkpoint before actual capture or import work.

## Phase 2C conditional acceptance and Phase 2D

The founder accepted the documented Phase 2C emulator scope. The 32 reviewed paths are committed on local `main` as `7b22496bda0175651eeb5c73104baff61e7c4a6c`. Phase 2D adds Android process/lifecycle validation, a larger synthetic library and isolated iOS foundation source. The [Phase 2D report](phase-2d/README.md) records the actual tests and device limits. [D-05 and D-06 recommendations](phase-2d/founder-decisions.md) remain open for approval.

## Phase 2D acceptance and private data policies · 2026-12-08

The founder accepted the documented Phase 2D synthetic Android emulator scope. The 23 reviewed paths are committed at `f4341f1bcb0fb6698668defaf81aa109653ca856`. The founder approved [D-05.1–D-05.6 and D-06](privacy-checkpoint/approved-policies.md). The [next checkpoint](privacy-checkpoint/README.md) distinguishes those approvals, bounded implementation, observed tests and physical or live-service gates.

On 2026-12-09, physical Android verification remained blocked after the USB connection retry. Windows and ADB did not enumerate a phone, the isolated APK passed host inspection, and no device tests ran. [Connection evidence](privacy-checkpoint/README.md#physical-connection-retry--2026-12-09)

The reviewed privacy checkpoint was committed locally at `49cea1ab31a15e27c8c35e89cd48a3eb9b0386f3`. [Phase 2E](phase-2e/README.md) records the synthetic-only Smart Camera lab, encrypted media path, native compatibility work, rendered evidence and remaining product gates.

The founder provisionally accepted Phase 2E engineering within the documented synthetic Android scope. [Phase 2E.1](phase-2e.1/README.md) records the visual corrections, account-scoped archive pagination, per-photo import outcomes and the paired Android evidence for founder review.

The founder approved Phase 2E.1, recorded at local commit `fda6a61`. Phase 2F is ready for founder review within the synthetic Android emulator scope. Camera2 and system picker intake passed, the final standalone APK launched, and the report indexes 39 Android screenshots and the regression logs. Physical device validation, HEIF/HEIC runtime evidence, Android pose inference, iOS runtime and private-data admission remain open. [Phase 2F evidence](phase-2f/README.md)

## Step 1 P0 hygiene and security foundation · 2026-12-11

- Committed the Phase 2F baseline cleanly on local `main` at `a5663ab` and removed leftover ignored template/debug files (`lib/main.dart.bak`, `firebase-debug.log`, `firestore-debug.log`).
- Updated `StoragePlugin` in `android/app/src/localStorage/kotlin/com/example/snapara_app/storage/StorageApplication.kt` so all `MethodChannel.Result.error(...)` replies are posted on the Android main looper alongside `result.success(...)`.
- Removed the debug signing fallback from `buildTypes.release` in `android/app/build.gradle.kts`; release signing now activates only when `android/key.properties` is provided (`:app:signingReport` confirmed `Variant: release -> Config: none`).
- Promoted Android `fullBackupContent` (`@xml/snapara_cloud_exclusions`) and `dataExtractionRules` (`@xml/snapara_transfer_exclusions`) into `android/app/src/main/AndroidManifest.xml` and `android/app/src/main/res/xml/`, removing the duplicate exclusion definitions from the `local` flavor while keeping `snapara_local_network.xml` isolated to `local`.
- **Verification observed:** `flutter analyze --no-pub` (0 issues), `flutter test --no-pub` (77 passed), `flutter build apk --debug --no-pub` (passed), `flutter build apk --debug --no-pub --flavor local --dart-define=SNAPARA_NATIVE_MEDIA=true -t lib/main_capture_lab.dart` with `SNAPARA_LOCAL_FIREBASE=true`, `SNAPARA_LOCAL_STORAGE=true`, `SNAPARA_NATIVE_MEDIA=true` (passed), merged manifest checks for both `debug` and `localDebug`, and `./gradlew :app:signingReport` (`release` config `none`). Note: `flutter build apk --release --no-pub` failed in `:app:compileReleaseJavaWithJavac` because `--no-pub` retained `IntegrationTestPlugin` (a `dev_dependency`) in the generated `GeneratedPluginRegistrant.java`; running without `--no-pub` (or regenerating without dev plugins) and configuring `android/key.properties` remain required before producing a signed release artifact. Physical Android/iOS devices and emulators were not connected in this session (`adb` daemon failed to connect).

## Step 2 Verified auth entry and 5-tab production shell · 2026-12-11

- Committed Step 1 fixes on local `main` at `bd8d842`.
- Replaced `CounterPage` in `lib/main.dart` and `lib/app/app_router.dart` with verified Firebase Auth entry (`/welcome`, `/sign-in`, `/register`, `/reset-password`, `/verify-email`), fail-closed `AccountBoundaryController` checks, and the ordered 5-tab product shell (`/today`, `/progress`, `/capture`, `/lifestyle`, `/reports`) plus `/profile`. Preserved `emulatorPreview: true` for `lib/main_emulator.dart`.
- Added typed domain/repository contracts (`AccountBoundaryRepository`, `PreferencesRepository`, `WorkspaceRepository`) with zero new pub packages (`PendingRemoteAccountBoundaryRepository`, `LocalMemoryPreferencesRepository`, `PendingLocalVaultWorkspaceRepository`), generation/UID guards, explicit loading/empty/vault-locked/error/retry states, Free ($0) vs. Pro ($9.99/month or $39.99/year) plan summaries, and permanent local-only privacy guarantees.
- Added Brazilian Portuguese (`lib/l10n/app_pt_BR.arb` with base fallback `lib/l10n/app_pt.arb`) and localized all Step 2 strings across all 6 launch locales (`en`, `es`, `th`, `id`, `vi`, `pt_BR`). Refined `AppTheme.light` with >=4.5:1 contrast alongside `AppTheme.dark`, and wired `ThemeMode` (`system`/`dark`/`light`) and `Locale` switching locally.
- **Verification observed:** `flutter gen-l10n` (passed), `flutter analyze --no-pub` (0 issues), `flutter test --no-pub` (82 passed, 0 failed, 0 skipped — including contrast on Dark & Light themes, 6-locale parity incl. `pt_BR`, deep-link & suspended/deletion-pending/unprovisioned/unavailable boundary denial, stale completion rejection, workspace error/retry recovery, and `320x568` at 200% text scaling with `>=48dp` targets), and `flutter build apk --debug --no-pub` (passed).
- **Remaining verification gates:** Firebase emulator/staging end-to-end auth & rules verification (`cloud_firestore`, Google/Apple OAuth, and store billing packages remain uninstalled pending authorization), physical Android/iOS runtime verification, and Step 3 local encrypted SQLCipher domain storage & real media integration.

## Step 3 Slice 3A · Production Android vault core, schema v4, and presence · 2026-12-11

- Committed Step 2 baseline on local `main` at `287ec8e`.
- **Promoted Android vault core to production `main`:** Moved shared SQLCipher, libsodium secretstream, Keystore wrapping/HMAC, and file integrity primitives into `android/app/src/main/kotlin/com/example/snapara_app/storage/` (`VaultFiles.kt`, `EncryptedMedia.kt`, `PartitionKeys.kt`, `MediaCatalog.kt`, `PrivateVault.kt`) and removed the duplicate `localStorage` copies while preserving strict `ProbeIdentity` (`fixture-*`) isolation vs. `ProductionIdentity` (verified Firebase UID, Keystore prefix `snapara.vault.v1.*`, bounded `64 KiB` chunked file streaming up to `32 MiB` for originals).
- **Android dependencies (`android/app/build.gradle.kts`):** Promoted `net.zetetic:sqlcipher-android:4.21.0`, `androidx.sqlite:sqlite:2.7.0`, `com.goterl:lazysodium-android:5.2.0` (excluding `jna`), and `net.java.dev.jna:jna:5.19.1@aar` into `main` `dependencies`, and added `androidx.biometric:biometric:1.1.0`. Zero new pub packages were added (`pubspec.yaml` and `pubspec.lock` unchanged).
- **Schema `v3 -> v4` and pre-migration snapshot:** Upgraded `MediaCatalog` to schema `version = 4` with encrypted pre-migration catalog snapshot (`catalog.pre-v<from>.bak`) and added the 11 unified tables (`journeys`, `timeline_events`, `weight_records`, `measurement_records`, `nutrition_entries`, `sleep_entries`, `activity_entries`, `habit_definitions`, `habit_logs`, `photo_derivatives`, `recently_deleted` with `purge_at > removed_at`).
- **Presence, `BiometricPrompt`, 7-day offline grants, and local preferences:** Switched `MainActivity` to `FlutterFragmentActivity`, added `VaultPlugin` (`app.snapara/private_vault` with `BiometricPrompt` strong biometric/device-credential check, foreground epoch tracking, Keystore HMAC-sealed offline grants, and dynamic `FLAG_SECURE` when a production vault is active) and `PreferencesBridge` (`app.snapara/preferences` storing non-sensitive `ThemeMode` and locale strictly in `MODE_PRIVATE` `SharedPreferences`). Wired `PrivateVaultSessionController`, `AndroidPrivateVaultGateway`, `VaultWorkspaceRepository`, `AndroidPreferencesRepository`, `WorkspaceStage.vaultLocked` / `offlineExpired` UI, and all 6 launch locales (`en`, `es`, `th`, `id`, `vi`, `pt_BR`).
- **Verification observed (host + Dart/widget + Gradle APK builds):**
  - `flutter gen-l10n` -> passed (`0`).
  - `flutter analyze --no-pub` -> passed (`No issues found!`).
  - `flutter test --no-pub` -> passed (`88` passed, `0` failed, `0` skipped — including new `test/slice_3a_vault_session_test.dart` covering `AndroidPreferencesRepository`, `AndroidPrivateVaultGateway` channel error mapping, `PrivateVaultSessionController` lifecycle lock/biometric prompt/7-day monotonic expiry/boot-session mismatch/sign-out clear, and end-to-end `MyApp` pause->lock->unlock & offline expiry gating).
  - `flutter build apk --debug --no-pub` (`assembleDebug`) -> passed (`app-debug.apk`).
  - `flutter build apk --debug --no-pub --flavor local --dart-define=SNAPARA_NATIVE_MEDIA=true -t lib/main_capture_lab.dart` with `SNAPARA_LOCAL_FIREBASE=true`, `SNAPARA_LOCAL_STORAGE=true`, `SNAPARA_NATIVE_MEDIA=true` (`assembleLocalDebug`) -> passed (`app-local-debug.apk`).
- **Remaining unverified scope (stopping before Slice 3B):** Live Android emulator/physical-device runtime verification (`adb` connected devices unavailable on host during this session; Android `VaultPlugin` `BiometricPrompt`, SQLCipher `v3 -> v4` runtime migration, Keystore HMAC sealing, and streaming I/O compiled into both APKs but remain untested on live Android hardware/emulator) and iOS/macOS parity (`ios/PrivateStorageFoundation` and `Runner` Face ID / Keychain / SQLCipher / libsodium linkage cannot be compiled or tested on Windows).

## Step 3 Slice 3B · Unified Journeys, Today, Lifestyle, Progress & Persistent Preferences · 2026-12-11

- Committed Slice 3A on local `main` at `4556ed2`.
- **SQLCipher `v4 -> v5` schema migration & `JournalCatalogDao`:** Upgraded [MediaCatalog.kt](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/android/app/src/main/kotlin/com/example/snapara_app/storage/MediaCatalog.kt) to `version = 5` (adding `started_at` and `duration_days` to `journeys` with pre-migration encrypted snapshot preservation), added [JournalCatalogDao.kt](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/android/app/src/main/kotlin/com/example/snapara_app/storage/JournalCatalogDao.kt) for parameterized atomic transactions across `journeys`, `timeline_events`, `nutrition_entries`, `sleep_entries`, `activity_entries`, `habit_definitions`, `habit_logs`, `weight_records`, and `measurement_records`, and wired the authenticated session methods through [PrivateVault.kt](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/android/app/src/main/kotlin/com/example/snapara_app/storage/PrivateVault.kt) and [VaultPlugin.kt](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/android/app/src/main/kotlin/com/example/snapara_app/storage/VaultPlugin.kt).
- **Persistent Preferences (`PreferencesBridge` & Profile settings):** Extended [PreferencesBridge.kt](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/android/app/src/main/kotlin/com/example/snapara_app/PreferencesBridge.kt), `AppPreferences`, `AndroidPreferencesRepository`, `PreferencesController`, and [ProfilePage](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/lib/features/workspace/presentation/profile_page.dart) to persist `weightUnit` (`kg`, `lb`, `st_lb`, `lb_oz`), `lengthUnit` (`cm`, `in`, `ft_in`), and `hideWeightTracking` locally alongside `ThemeMode` (`system`/`dark`/`light`) and all 6 launch locales (`en`, `es`, `th`, `id`, `vi`, `pt_BR`). Zero new pub packages were added.
- **Repositories, Controllers & V5 Product Views (`Today`, `Lifestyle`, `Progress`, `Journeys`):**
  - Added typed domain models, SQLCipher-backed `Vault*Repository` adapters (`PrivateCatalogGateway`), and stale-async-guarded `ChangeNotifier` controllers in `lib/features/journeys/`, `lib/features/timeline/`, `lib/features/lifestyle/`, and `lib/features/progress/`.
  - Implemented `TodayTabView`, `LifestyleTabView`, `ProgressTabView` (`WeightTrendChart` with 7-day moving average curve, `% change` toggle, `1W/1M/3M/6M/1Y/ALL` ranges, `±0.1`/`±1` quick adjust, `20–400 kg` bounds, `>5 kg/day` confirmation prompt, `"For personal tracking only. Not medical advice."` notice, `"Hide weight tracking"` support, and manual body measurements), shared `lifestyle_editors.dart` / `progress_editors.dart`, and `journey_sheet.dart` enforcing Free (`1` active journey + archived chapters retained) vs. Pro (`unlimited` active journeys, `$9.99/month or $39.99/year`).
  - Wired [MyApp](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/lib/app/snapara_app.dart) and [WorkspaceShellPage](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/lib/features/workspace/presentation/workspace_shell_page.dart) so domain caches clear immediately on lock, sign-out, or account switch, and cold-start / resume waits cleanly for foreground `DevicePresence`.
- **Verification observed (host + Dart/widget + Gradle APK builds):**
  - `flutter gen-l10n` -> passed (`0`, all 6 launch locales + `pt` base fallback).
  - `flutter analyze --no-pub` -> passed (`No issues found!`).
  - `flutter test --no-pub` -> passed (`93` passed, `0` failed, `0` skipped — including [slice_3b_journal_lifestyle_progress_test.dart](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/test/slice_3b_journal_lifestyle_progress_test.dart) covering `UnitConverter` bounds and delta warnings, `AndroidPreferencesRepository` persistence, Free vs Pro journey gating, end-to-end Today/Lifestyle/Progress/Profile workflow, `"Hide weight tracking"`, pause->lock clearing, and `320x568` at `200%` text scaling with zero overflow).
  - `flutter build apk --debug --no-pub` (`assembleDebug`) -> passed (`app-debug.apk`, `206.1s`).
  - `flutter build apk --debug --no-pub --flavor local --dart-define=SNAPARA_NATIVE_MEDIA=true -t lib/main_capture_lab.dart` (`assembleLocalDebug`) -> passed (`app-local-debug.apk`, `148.8s`).
- **Remaining unverified scope (stopping before Slice 3C/3D):** Real Capture/Import/Archive/Comparison UI (`Slice 3C`), Reports/AutoMovie/LifeMovie/Encrypted Backup UI (`Slice 3D`), live Android emulator/physical device runtime verification of `JournalCatalogDao` SQLCipher `v4 -> v5` migration and `BiometricPrompt`, and iOS/macOS parity.

## Step 3 Slice 3C · Production Smart Camera, Magic Import, Alignment Derivatives, Archive (30-Day Trash) & Comparison · 2026-12-11

- Committed Slice 3B on local `main` at `63b2a6a`.
- **Android Production Capture & Bounded Media Pipeline:**
  - Added `<uses-permission android:name="android.permission.CAMERA" />` and `<uses-feature android:name="android.hardware.camera.any" android:required="false" />` to [android/app/src/main/AndroidManifest.xml](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/android/app/src/main/AndroidManifest.xml).
  - Extracted shared bounded EXIF orientation/date decode (`ImageDecoder` on API >= 28 for HEIF/HEIC, `BitmapFactory` `inSampleSize`), `512px` JPEG thumbnail encoder (`<= 128 KiB`), and bounded copy utilities into [CaptureMediaCodec.kt](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/android/app/src/main/kotlin/com/example/snapara_app/storage/CaptureMediaCodec.kt) and refactored [SyntheticCaptureMedia.kt](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/android/app/src/localStorage/kotlin/com/example/snapara_app/storage/SyntheticCaptureMedia.kt) to delegate while keeping `localStorage` probe isolation intact.
  - Added [ProductionMediaPlugin.kt](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/android/app/src/main/kotlin/com/example/snapara_app/storage/ProductionMediaPlugin.kt) (`app.snapara/vault_media`) wired into [MainActivity.kt](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/android/app/src/main/kotlin/com/example/snapara_app/MainActivity.kt) for Camera2 preview/JPEG capture, permission checks/settings intent, and local-only System Photo Picker (`ACTION_PICK_IMAGES` / `ACTION_OPEN_DOCUMENT` with `EXTRA_LOCAL_ONLY = true`) writing into app-private `snapara-vault/staging`.
- **SQLCipher Archive, Derivatives, and 30-Day Recently Deleted:**
  - Extended [JournalCatalogDao.kt](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/android/app/src/main/kotlin/com/example/snapara_app/storage/JournalCatalogDao.kt), [PrivateVault.kt](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/android/app/src/main/kotlin/com/example/snapara_app/storage/PrivateVault.kt), and [VaultPlugin.kt](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/android/app/src/main/kotlin/com/example/snapara_app/storage/VaultPlugin.kt) with canonical staging-path validation (`stagingRoot`), atomic `saveStagedCapture` (preserving original encrypted bytes separately from `512px` `archive_thumb` and optional alignment framing metadata in `photo_derivatives`, plus `timeline_events`), paginated `listCaptures`, `readArchiveThumbnail`, and 30-day `recently_deleted` soft-delete/restore/permanent-delete/auto-purge (`Today` and active queries exclude trashed photos).
- **Flutter Repositories, Controllers, Localizations, & V5 UI:**
  - Added [VaultCaptureRepository](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/lib/features/capture/data/vault_capture_repository.dart), [ProductionCameraDriver](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/lib/features/capture/data/vault_capture_repository.dart), and [ProductionCaptureController](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/lib/features/capture/presentation/production_capture_controller.dart). Zero new pub packages were added.
  - Built V5 [CaptureTabView](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/lib/features/capture/presentation/capture_tab_view.dart), [ProductionCameraPage](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/lib/features/capture/presentation/production_camera_page.dart), [ProductionImportPage](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/lib/features/capture/presentation/production_import_page.dart), [ProductionArchivePage](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/lib/features/capture/presentation/production_archive_page.dart) (search, pose filters, 16-item pagination, original full-frame decrypt sheet, 30-day Trash tab), and [ProductionComparePage](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/lib/features/capture/presentation/production_compare_page.dart) (`Slider` with drag & 5% stepper buttons, `Side by side`, `Ghost overlay`, `Multi-date (2–4)`), wired into [ProgressTabView](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/lib/features/progress/presentation/progress_tab_view.dart), [WorkspaceShellPage](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/lib/features/workspace/presentation/workspace_shell_page.dart), [app_router.dart](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/lib/app/app_router.dart) (redirecting `/capture*` routes on vault lock), and [MyApp](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/lib/app/snapara_app.dart) across all 6 launch locales (`en`, `es`, `th`, `id`, `vi`, `pt_BR` + `pt` fallback).
- **Verification observed (host + Dart/widget + Gradle APK builds):**
  - `flutter gen-l10n` -> passed (`0`).
  - `flutter analyze --no-pub` -> passed (`No issues found!`, `6.6s`).
  - `flutter test --no-pub` -> passed (`98` passed, `0` failed, `0` skipped — including [slice_3c_capture_archive_compare_test.dart](file:///c:/Users/ihaba/AndroidStudioProjects/snapara_app/test/slice_3c_capture_archive_compare_test.dart) covering `ProductionCameraDriver` & `VaultCaptureRepository` SHA-256 integrity checks, `ProductionCaptureController` 16-item pagination/cache/30-day trash, end-to-end Camera/Import/Archive/Trash/Compare flows, `320x568` at `200%` text scale with zero overflow, and background-pause lock redirect + cache clearing).
  - `flutter build apk --debug --no-pub` (`assembleDebug`) -> passed (`app-debug.apk`, `171.2s`).
  - `$env:SNAPARA_LOCAL_FIREBASE = 'true'; $env:SNAPARA_LOCAL_STORAGE = 'true'; $env:SNAPARA_NATIVE_MEDIA = 'true'; flutter build apk --debug --no-pub --flavor local --dart-define=SNAPARA_NATIVE_MEDIA=true -t lib/main_capture_lab.dart` (`assembleLocalDebug`) -> passed (`app-local-debug.apk`, `173.7s`).
- **Remaining unverified scope (stopping before Slice 3D):** Live Android emulator/physical-device runtime verification (`flutter devices` failed because `adb.exe` exited `1`: `cannot connect to daemon` on `tcp:5037`, so live Camera2, HEIF/HEIC decode, local-only System Photo Picker, SQLCipher photo/derivative/trash persistence, and `BiometricPrompt` are compiled into `app-debug.apk` & `app-local-debug.apk` but untested on live hardware/emulator), Slice 3D (`Reports` / `AutoMovie` / `LifeMovie` / `Encrypted Backup`), and iOS/macOS parity.
