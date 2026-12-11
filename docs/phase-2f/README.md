
# Phase 2F native camera and media checkpoint

The founder-reviewed Phase 2E.1 foundation was committed locally as **fda6a610c96a580c3de9afa07175027c47943869**. That checkpoint contains 77 reviewed paths, including the 18 original and 25 revised synthetic frames. Phase 2F builds on the same feature and navigation structure. [Accepted visual reference](../phase-2e.1/README.md)

The founder's Phase 2F brief defines this isolated checkpoint. The native master §10.1 defines implementation order. The V5 reference and premium UI standard govern the capture, import and archive compositions. D-05, D-06 and ADR 0001 govern storage, authorization and egress. [Product master](../product/README.md) · [V5 reference](../design/README.md) · [Premium UI standard](../design/SNAPARA_PREMIUM_UI_STANDARD.md) · [Decision register](../decision-register.md) · [ADR 0001](../adr/0001-private-native-storage.md) · [Traceability](../requirements-traceability.md)

## Scope and implementation

| Requirement | Phase 2F implementation and boundary |
| --- | --- |
| Camera, V5 33–38 and 138–139 | Camera2 preview uses a Flutter texture. Camera authorization distinguishes initial, denied and blocked states. Android App Settings returns through a permission recheck. The capture flow has front/rear preview, pose choices, grid, adjustable previous-pose ghost, manual shutter, countdown and cancellation, review, and confirmation. The still capture asks Camera2 for JPEG orientation and sends the encoded original through the existing immutable vault path. |
| Intake, V5 38 and new10 | Android Photo Picker returns read-only content grants to the isolated app. The fallback is Android document selection on older supported SDKs. Candidate files must match a bundled fixture SHA-256 before they enter the pending vault session. The Flutter review provides per-photo states, progress counts, cancel, retry and View library. |
| Media, V5 41, 44 and new15 | Native JPEG/PNG processing supports bounded, oriented 512 px derivatives and preserves the source bytes. The optional Android HEIF/HEIC decoder path depends on platform support and an approved fixture. Existing encrypted low-resolution derivatives can be rendered at a higher resolution from the authenticated original in memory. Newly saved native media persists an independently encrypted derivative. |
| Security, ADR 0001 and D-05/D-06 | A local debug build flag, emulator hardware check and package check gate the native plug-in. The native vault lease binds image tickets to an engine, synthetic account and foreground epoch. Pending originals stay in bounded memory. Background, discard and completed save clear native pending buffers. The app retains its secure window. Media and metadata writes use the existing encrypted catalog and journal. |
| Pose guidance, V5 new13 | Android uses manual framing and the optional earlier-photo reference. No Android model is loaded. iOS has a source-only Vision request for coarse framing, with no-person, multiple-person, confidence and partial-visibility outcomes. |
| iOS handoff | The isolated Swift source bounds JPEG, PNG and HEIC derivative generation through ImageIO. It requires compilation and integration on macOS before use. |

Camera2 and the Android photo picker use platform APIs, so this branch adds no dependency. The review uses bundled JPEGs, a generated PNG framing target, and the Android emulator’s virtual camera feeds. This development path admits no real private photos. The approved five destinations, default app router, account behavior and Firebase configurations remain governed by the master requirements. [Camera2 JPEG orientation](https://developer.android.com/reference/android/hardware/camera2/CaptureResult#JPEG_ORIENTATION) · [Android Photo Picker](https://developer.android.com/training/data-storage/shared/photo-picker) · [Android format support](https://developer.android.com/media/platform/supported-formats) · [Apple Vision body pose](https://developer.apple.com/documentation/vision/detecting-human-body-poses-in-images)

## Native evidence and visual comparisons

| Composition | Phase 2E.1 | Phase 2F |
| --- | --- | --- |
| Camera permission | [Synthetic request](../phase-2e.1/screenshots/01-camera-permission.png) | [Android consent dialog](screenshots/native-os-camera-permission.png) |
| Camera and framing | [Synthetic viewfinder](../phase-2e.1/screenshots/03-viewfinder-manual.png) | [Native rear](screenshots/native-01-rear-camera.png) and [front](screenshots/native-02-front-camera.png) |
| Camera controls and countdown | [Earlier controls](../phase-2e.1/screenshots/04-camera-controls.png) | [Native controls](screenshots/native-03-controls.png) and [off-center countdown](screenshots/native-04-countdown.png) |
| Review and save | [Synthetic review](../phase-2e.1/screenshots/05-photo-review.png) | [Native JPEG review](screenshots/native-05-review.png) and [encrypted save receipt](screenshots/native-06-saved.png) |
| Camera interruption | [Synthetic interruption](../phase-2e.1/screenshots/12-camera-interrupted.png) | [Native preview paused](screenshots/native-07-camera-interrupted.png) |
| Picker | [Synthetic intake](../phase-2e.1/screenshots/06-magic-import-selected.png) | [Android picker album](screenshots/native-os-photo-picker.png), [two selected in Android](screenshots/native-os-picker-two-selected.png), and [app selection](screenshots/native-08-picker-selection.png) |
| Import outcome | [Earlier duplicate receipt](../phase-2e.1/screenshots/13-magic-import-duplicate.png) | [Two native imports complete](screenshots/native-09-picker-results.png) |
| Archive image quality | [Earlier archive](../phase-2e.1/screenshots/07-library-populated.png) | [Archive after native import](screenshots/native-10-library.png) |

The native camera uses the emulator’s generated test pattern. It supplies actual camera frames without a human subject. The grid remains within the image. The white shutter and compact camera controls match the approved navigation context. The receipt shows imported, duplicate, failed and skipped counts. The higher-resolution archive shows the PNG target and the JPEG fixture together.

## Rendered synthetic and fault states

These Android renders use controlled bundled inputs and deliberately injected outcomes where indicated. They complement the native OS and camera evidence above. All images use the same Pixel 9 emulator display size and density as Phase 2E.1.

- [Camera access](screenshots/synthetic-01-camera-permission.png)
- [Empty library](screenshots/synthetic-02-library-empty.png)
- [Manual framing and pose choices](screenshots/synthetic-03-viewfinder-manual.png)
- [Timer and ghost-guide controls](screenshots/synthetic-04-camera-controls.png)
- [Photo review](screenshots/synthetic-05-photo-review.png)
- [Import selection](screenshots/synthetic-06-magic-import-selected.png)
- [34-record archive](screenshots/synthetic-07-library-populated.png)
- [Permission denied](screenshots/synthetic-08-camera-denied.png)
- [Camera unavailable](screenshots/synthetic-09-camera-unavailable.png)
- [Thai permission at 200%](screenshots/synthetic-10-permission-th-200.png)
- [Cancelable countdown](screenshots/synthetic-11-camera-countdown.png)
- [Camera interrupted](screenshots/synthetic-12-camera-interrupted.png)
- [Duplicate receipt](screenshots/synthetic-13-magic-import-duplicate.png)
- [Camera starting](screenshots/synthetic-14-camera-loading.png)
- [Save failure and retry](screenshots/synthetic-15-photo-save-recovery.png)
- [Import recovery](screenshots/synthetic-16-magic-import-recovery.png)
- [Import progress](screenshots/synthetic-17-magic-import-processing.png)
- [Import canceled](screenshots/synthetic-18-magic-import-cancelled.png)
- [Permission blocked composition](screenshots/synthetic-19-permission-blocked.png)
- [Photo saving](screenshots/synthetic-20-photo-saving.png)
- [Partial import](screenshots/synthetic-21-magic-import-partial.png)
- [Thai viewfinder at 200%](screenshots/synthetic-22-viewfinder-th-200.png)
- [Isolated launcher](screenshots/synthetic-23-development-selector.png)
- [Vietnamese archive at 200%](screenshots/synthetic-24-library-vi-200.png)
- [Full-frame original](screenshots/synthetic-25-library-original.png)
- [Filtered archive search](screenshots/synthetic-26-library-search.png)

The evidence inventory contains 39 indexed PNGs at 1080 × 2424, totaling 15,976,001 bytes. The 13 native or OS entries and 26 synthetic renders contain 38 distinct images. Native and synthetic interruption intentionally render the same shared paused state. The reviewed search screen showed a single matching date heading and legible thumbnails. The fixture photos illustrate layout and do not represent the poses in their synthetic record labels.

## Verified results

| Command or activity | Observation |
| --- | --- |
| `flutter gen-l10n` and `flutter analyze --no-pub` | Generation and clean analysis passed. |
| `flutter test --no-pub --reporter expanded` | 77 passed, with zero failed or skipped after correcting typed photo keys in the layout test. The camera cases use 320 × 568 logical pixels and 200% text in all five launch languages. |
| Native consent through Android UI | The first refusal displayed temporary denial. The second displayed blocked. Open Settings launched the isolated app’s details. Returning after a test-only permission grant reached a live rear viewfinder. |
| `flutter drive --no-pub -d emulator-5554 --flavor local --driver test_driver/phase_2f_driver.dart --target integration_test/phase_2f_camera_test.dart` | Passed in the camera-only configuration. The native rear and mirrored front textures rendered. Countdown cancellation, retake, save, preview interruption and reopening passed. The capture SHA-256 matched the vault receipt and a different environment was denied. |
| `flutter drive --no-pub -d emulator-5554 --flavor local --driver test_driver/phase_2f_driver.dart --target integration_test/phase_2f_picker_test.dart` | Passed with two files actively selected in Android Photo Picker. The encrypted catalog contained both bundled SHA-256 values and the original JPEG and PNG each read back byte-for-byte. Both archive derivatives were readable. |
| `flutter drive --no-pub -d emulator-5554 --flavor local --driver test_driver/phase_2f_driver.dart --target integration_test/capture_lab_render_test.dart` | Exit 0, one rendered test scenario. Fault and recovery compositions, localized views, the paginated 34-record library, and date search passed. Flutter emitted a post-test uninstall warning against the previous physical-fixture package ID. The test ran in `app.snapara.local` and wrote all 26 synthetic screenshots. |
| `flutter test --no-pub --reporter expanded -d emulator-5554 --flavor local integration_test/private_storage_probe_test.dart` | Two passed. Isolated partitions and immutable originals, plus fail-closed catalog, encryption and Keystore faults. |
| `flutter test --no-pub --reporter expanded -d emulator-5554 --flavor local integration_test/privacy_policy_probe_test.dart` | Two passed. The OS clock probe reported an available boot sample and required a device credential. Export probe verified exact original PNG bytes and excluded foreign and derived entries. |
| `flutter test --no-pub --reporter expanded -d emulator-5554 --flavor local integration_test/storage_validation_test.dart` | One passed. Bounded low-space and write-failure injections, software Keystore checks and 96 synthetic originals totaling 60 MiB. |
| `flutter test --no-pub --reporter expanded -d emulator-5554 --flavor local integration_test/capture_media_device_test.dart` | Exit 0, one passed. Checks exact and duplicate imports, eight EXIF orientation cases, oversized JPEG and GIF rejection, paginated archive lookup, and a regenerated 512 px derivative with an unchanged encrypted original. |
| `npm.cmd exec --yes --offline --package=firebase-tools@15.38.1 -- firebase --config dev/firebase/firebase.json --project demo-snapara-phase2a emulators:exec --only auth,firestore "node --test dev/firebase/account-boundary.test.mjs"` | 11 passed, 0 failed and 0 skipped against loopback only. Expected negative-case permission denials occurred. |
| `npm.cmd exec --yes --offline --package=firebase-tools@15.38.1 -- firebase --config dev/firebase/firebase.json --project demo-snapara-phase2a emulators:exec --only auth,firestore "flutter test --no-pub --reporter expanded -d emulator-5554 --flavor local integration_test/local_authentication_test.dart"` | One passed. The actual Android Firebase SDK registered, verified, signed out, signed back in and completed password reset against local emulators. |
| `flutter build apk --debug --no-pub --flavor local --dart-define=SNAPARA_NATIVE_MEDIA=true --target lib/main_capture_lab.dart` and `flutter build apk --debug --no-pub` | Both built. `aapt2 dump badging` found camera permission in `app.snapara.local` and no camera or media-read permission in `app.snapara`. The ordinary APK contained zero showcase assets or isolated crypto/SQLite libraries. Both passed `zipalign -c -P 16 4`. |
| `flutter build apk --debug --no-pub --flavor local --target dev/storage/phase_2d_probe.dart` | Built `app.snapara.local.physicalprobe`. APK inspection found zero camera, media-read or internet permissions. The build used local Firebase and local storage flags, `SNAPARA_ISOLATED_STORAGE_FIXTURE=true`, and the native media flag unset. It was never installed on a physical device during this checkpoint. |

The native picker measured **596 ms** from reviewed selection to two confirmed receipts, with sampled process PSS of **275,751 KiB**. The camera measured **3,902 ms** to rear preview, **2,977 ms** from shutter to review and **927 ms** from save to receipt, with sampled process PSS of **348,475 KiB**. These are individual API 37 debug emulator measurements with software rendering and two virtual CPUs. They include Flutter and Android runtime costs. Profile frame pacing, repeated camera session memory growth and physical-device latency remain open. [Performance targets](../governance/PERFORMANCE_BUDGET.md)

The final 32-write encrypted media sample measured **36 ms p50**, **61 ms p95**, and **174,306 KiB initial** to **199,939 KiB maximum** sampled PSS. The first sample measured 62 ms p50 and 253 ms p95 with a different emulator process state. The separate 60 MiB library probe reported **19/40 ms p50/p95 write**, **3/10 ms p50/p95 read**, **337 ms reopen** and **179,180 KiB maximum sampled PSS**. These debug samples do not establish a release performance baseline.

The first native install failed when the emulator package service stopped responding. After restarting the Pixel with its data intact, a streamed install failed and a non-streamed install succeeded. A combined camera/picker harness also missed the picker action and encountered an emulator System UI timeout. The focused picker run verified the corrected native lease. The initial standalone pick had one failed item and one imported item. Always opening a fresh foreground vault lease after the picker returns resolved that failure in the focused regression.

The native local build used `SNAPARA_LOCAL_FIREBASE=true`, `SNAPARA_LOCAL_STORAGE=true` and `SNAPARA_NATIVE_MEDIA=true`. The physical fixture flag was unset. The ordinary debug build used all four flags unset.

The final automated runs account for 77 Flutter unit and widget tests, 10 Android scenario tests across eight targets, and 11 Firebase boundary tests. They reported zero failed or explicitly skipped cases. The Android counts exclude Flutter driver teardown hooks. The fault-injected save, cancellation and partial-import states establish Flutter behavior. Native import verification used the actual two-file picker success path.

## Changed-file inventory

| Area | Phase 2F paths |
| --- | --- |
| Android build and native media | `android/app/build.gradle.kts`, `android/app/src/nativeMedia/AndroidManifest.xml`, and `MediaCatalog.kt`, `NativeMediaPlugin.kt`, `PrivateVault.kt`, `StorageApplication.kt`, `SyntheticCaptureMedia.kt` under the local storage source set. |
| Flutter | `lib/main_capture_lab.dart`, `lib/features/capture/`, `lib/features/private_storage/data/android_private_storage_probe.dart`, and five `lib/l10n/app_*.arb` packs. |
| Fixtures | `assets/showcase/fixture-target.png` and its local-flavor entry in `pubspec.yaml`. |
| iOS parity source | `CaptureMediaFoundation.swift` and `PoseFramingFoundation.swift` in the isolated Swift package. |
| Tests | `integration_test/phase_2f_camera_test.dart`, `integration_test/phase_2f_picker_test.dart`, `integration_test/capture_lab_render_test.dart`, `integration_test/capture_media_device_test.dart`, `test/capture_lab_test.dart`, and `test_driver/phase_2f_driver.dart`. |
| Governance | Decision register, implementation progress, requirements traceability, V5 conformance, roadmap, risk register, threat model, this report and its screenshot directory. |

## Local build artifacts and source state

The repository root is `C:\Users\ihaba\AndroidStudioProjects\snapara_app`. The branch is `main`, with no remote configured. The Phase 2E.1 checkpoint is the latest local commit. Phase 2F has 31 modified tracked files, 48 untracked paths and zero staged files. `git diff --check` passed. A high-confidence credential pattern scan of changed text and a candidate path check found no private signing material, generated binaries or changes to Firebase client configuration. APKs and command logs are under the ignored `build\phase-2f` directory.

| Local artifact | Size and SHA-256 |
| --- | --- |
| `build\phase-2f\snapara-native-emulator.apk` | 195,175,199 bytes · `4d78e8cadfc18c7c481af1b932f7dffe36f6b0610a37259f478945cd87f96d26` |
| `build\phase-2f\snapara-physical-storage-fixture.apk` | 170,146,781 bytes · `42de29550270e8c5471479c321ab4ce8b8e9db98b636d7ef86541a895fc57968` |

`adb -s emulator-5554 install --no-streaming -r build/phase-2f/snapara-native-emulator.apk` installed the final standalone synthetic APK. `adb -s emulator-5554 shell am start -W -n app.snapara.local/com.example.snapara_app.MainActivity` returned `Status: ok`, cold `TotalTime: 3568` on the first launch and `3307` after restoring the standalone APK at the end of verification. The activity remained resumed, the app process remained alive and the process-specific AndroidRuntime log had no fatal exception. The first UI check could not read the accessibility hierarchy from standard output. A follow-up XML dump verified the launcher labels Smart Camera, Magic Import and Photo library, and the final launch repeated that check. These are emulator smoke samples.

Open the Android screenshot directory in Windows PowerShell.

```powershell
explorer.exe "C:\Users\ihaba\AndroidStudioProjects\snapara_app\docs\phase-2f\screenshots"
```

## Physical Android and iOS handoff

During this checkpoint, scoped ADB discovery listed only `emulator-5554` and zero physical Android transports. `flutter devices --machine` reported an x86-64 Android emulator on API 37. The Pixel 9 virtual display is 1080 × 2424 at 420 dpi. Physical-device tests were unexecuted.

When the physical Android connection is available, list devices with `adb devices -l` and compare with `flutter devices`. Keep the authorized serial out of published evidence and pass it explicitly with `adb -s <physical-serial>`. Use the separate `app.snapara.local.physicalprobe` synthetic vault package for Keystore, owner credential, background redaction and backup/transfer exclusions. Keep `SNAPARA_NATIVE_MEDIA` unset on every physical-device install. The current camera/picker build checks for the Android emulator. A subsequent physical-camera checkpoint needs a separately authorized harness and a controlled target before admitting a device capture. [Existing physical fixture procedure](../privacy-checkpoint/native-handoff.md)

On a Mac, verify Flutter and Xcode, compile the isolated Swift package for an iOS simulator destination, and exercise ImageIO and Vision on controlled fixtures. Use the existing iOS signing handoff for a separate QA identifier. Connect the authorization, capture and Photos picker paths only to a synthetic protected session. Verify AVCapturePhoto file bytes and metadata, picker original-resource identity, lifecycle privacy, hardware Keychain access, and backup exclusions separately on the founder’s iPhone. [Platform handoff](../privacy-checkpoint/native-handoff.md) · [Apple capture file representation](https://developer.apple.com/documentation/avfoundation/avcapturephoto/filedatarepresentation%28%29)

| Open verification | Current boundary |
| --- | --- |
| Physical Android | No reachable handset in this session. Rotation across physical sensors, hardware key protection, device credential effects, cloud backup/device transfer, thermal behavior and physical accessibility remain unexecuted. |
| Android media compatibility | API 37 Photo Picker with JPEG and PNG passed. HEIF/HEIC decoding, the older API document-picker fallback and physical display rotation remain unexecuted. |
| Pose | Manual Android capture and ghost guidance are available. Android inference remains unimplemented. The isolated iOS Vision source remains uncompiled and untested on Windows. |
| Runtime accessibility and performance | Widget checks and rendered large-text states provide local evidence. TalkBack traversal with the native picker and profile-build frame timing and sustained memory testing remain open. |
| Live-service and production gates | Live Firebase, OAuth, purchases and real private-data admission remain outside this checkpoint. D-03, D-04, D-07 and D-08b remain in the decision register. |

## Next gate

Review the Phase 2F evidence with the founder. Follow with capture rotation, hardware-protected vault verification, on-device Android pose evaluation and format coverage on authorized targets. Phase 3 should start with a synthetic comparison pair that references two immutable media IDs, with explicit selection of the original or a separate aligned derivative. That bounded slice follows the capture and import checkpoints in native master §10.1. Real private-data admission requires the independent platform and security gate.
