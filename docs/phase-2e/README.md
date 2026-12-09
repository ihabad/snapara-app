# Phase 2E · Smart Camera and media checkpoint

**Scope · 2026-12-09.** The pre-existing privacy work was reviewed and committed locally at `49cea1ab31a15e27c8c35e89cd48a3eb9b0386f3`. Phase 2E is a synthetic-only capture lab launched with the opt-in Android local debug storage variant. It uses the two existing V5 showcase fixtures. The normal product continues to require verified authentication and uses the five approved destinations. The lab introduces no new platform permissions or network interfaces.

## Implementation and requirements

| Reference | Implemented | Remaining |
| --- | --- | --- |
| Master §§3, 27, 49.3 and V5 33–37, 138–139 | Driver seam, isolated permission/unavailable states, front/rear sample switching, four pose selections, grid, ghost opacity up to 60%, manual shutter, 5/10-second timers, review/retake, and lifecycle cancellation. Android reads Camera2 lens capabilities independently. | Camera sessions, actual OS permission flow, sensor orientation and physical interruptions, production capture and verified access, native landmark model, voice, automatic and multi-pose capture. Permission visuals represent synthetic outcomes only. |
| Master §§7–8, 28, 49.4 and V5 38, new10 | Select bundled JPEGs, serial batch with cancellation between durable items, retry, exact duplicate notice, dated pose/fixture-journey metadata, native EXIF read, separate aspect-preserving thumbnail, SQLCipher-backed paged archive and partition isolation. | OS file picker, HEIC/HEIF, Live Photo, production import, richer date/pose editing, near-duplicate suggestions and durably resumable multi-item jobs. |
| Master §§28, 49.3 and V5 new13 | Manual framing fallback remains available. Shared bounded similarity-transform math accepts explicitly supplied landmarks and rejects implausible or low-confidence points. | MediaPipe wiring and inference, calibrated guardrails, applied/stored alignment derivatives, and user-approved on-device guidance. |
| Master §2.1, ADR 0001 and D-05/D-06 | Captured metadata is inserted with the pending original in a single vault transaction. The published file contains unchanged original bytes. A separate encrypted thumbnail is linked to its original. The bridge reads only its own bundled fixtures, with opaque native IDs. | Physical-device backup/transfer, protected data admission, production account binding and iOS build/signing. ZIP, recovery and deletion stay under their own approved policies. |

## Design review

The Android lab was reviewed against the V5 camera, review, Magic Import, fallback and archive compositions. It uses black and graphite, system typography, lime for actionable emphasis, and existing controls and sheets. It adds a compact synthetic context switcher for development review. The product design calls for full-viewfinder contextual navigation when the real camera is wired. The lab does not change the product navigation or logo. [V5 atlas](../design/Snapara_V5_Apple_Dark_Full_Atlas.html) · [V5 design standard](../design/SNAPARA_PREMIUM_UI_STANDARD.md) · [Conformance matrix](../design/SNAPARA_V5_CONFORMANCE.md)

| Android composition | Observed visual result |
| --- | --- |
| [01 · Camera access](screenshots/01-camera-permission.png) | Clear page title, single lime action, and plain disclosure that OS permissions are outside this preview. |
| [02 · Empty archive](screenshots/02-library-empty.png) | Plain empty state with a short explanation and direct access to import above it. |
| [03 · Manual viewfinder](screenshots/03-viewfinder-manual.png) | The fixture is the dominant element. Dark gutters retain the complete image. Guide grid, pose selector and centered 64 dp shutter remain distinct. |
| [04 · Camera controls](screenshots/04-camera-controls.png) | The contextual sheet dims the viewfinder. Timer and opacity are separate, with predictable dismissal. |
| [05 · Photo review](screenshots/05-photo-review.png) | The full fixture remains visible at its original aspect ratio. Pose, primary save and secondary retake follow in order. |
| [06 · Magic Import](screenshots/06-magic-import-selected.png) | The two bounded thumbnails, file labels and checked states are easy to scan. The lime action follows selection. |
| [07 · Populated archive](screenshots/07-library-populated.png) | Encrypted derivatives resolve into a quiet list with date and pose. |
| [08 · Denied](screenshots/08-camera-denied.png) and [09 · Unavailable](screenshots/09-camera-unavailable.png) | Each outcome has its own heading and a retry action. An actual Settings entry still requires OS permission integration. |
| [10 · Thai at 200%](screenshots/10-permission-th-200.png) | Header, context controls and action wrap without clipping. Host widget tests cover permission and viewfinder at 320 × 620 logical pixels and 200% text in all five launch languages. |
| [11 · Countdown](screenshots/11-camera-countdown.png) and [12 · Interrupted](screenshots/12-camera-interrupted.png) | Countdown is centered and operational controls are disabled during its run. The simulated interruption removes the image and presents a focused retry. |
| [13 · Duplicate](screenshots/13-magic-import-duplicate.png) | A written outcome distinguishes an already-stored original. The inactive import control recedes into graphite after review. |
| [14 · Loading](screenshots/14-camera-loading.png) and [15 · Save recovery](screenshots/15-photo-save-recovery.png) | Loading shows a short status with no competing action. Save recovery retains the review frame and both recovery paths. |
| [16 · Import recovery](screenshots/16-magic-import-recovery.png) | The selection stays reviewable and the primary action offers a retry after the injected failure. |
| [17 · Import processing](screenshots/17-magic-import-processing.png) and [18 · Cancelled](screenshots/18-magic-import-cancelled.png) | Busy items are dimmed, the progress indicator and cancel action occupy one area, and the stopped state shows the result and preserves the reviewed selection. |

The 18 distinct 1080 × 2424 PNGs come from the Pixel 9 Android emulator and total 5,252,116 bytes. The first review prompted a clearer countdown and lower visual priority for inactive save and import buttons. The final render includes those adjustments. Capture controls carry tooltips and selected semantics. Countdown, save and batch status use live-region semantics. Physical TalkBack, VoiceOver, landscape and native reduced-motion settings remain separate test cases.

## Dependencies and security boundaries

No package or lockfile changed. Existing Android SQLCipher, libsodium, and JNA isolation continues. The isolated Kotlin pipeline uses Android platform Camera2 discovery, EXIF parsing and `BitmapFactory` preflight with no live camera or picker. Decode is limited by compressed size, source dimensions and a sampled bitmap. A derivative targets at most 240 px before entering the existing 128 KiB thumbnail envelope. Images stay in memory during processing and the native vault writes authenticated ciphertext. The stable archive page has 16 items per request. Dart generation checks reject stale work during a foreground transition. [Android bitmap loading](https://developer.android.com/topic/performance/graphics/load-bitmap) · [Android platform EXIF](https://developer.android.com/reference/android/media/ExifInterface) · [Android CameraManager](https://developer.android.com/reference/android/hardware/camera2/CameraManager)

Apple ImageIO and AVFoundation parity source lives in the existing isolated iOS package. It prepares a transformed derivative and exposes read-only authorization and device availability. No Xcode compiler or device was available here. MediaPipe is a candidate for a separate pinned and licensed model review once native capture and privacy gates pass. The synthetic lab does not infer landmarks. [Apple ImageIO transforms](https://developer.apple.com/documentation/imageio/kcgimagesourcecreatethumbnailwithtransform) · [Google Pose Landmarker](https://ai.google.dev/edge/mediapipe/solutions/vision/pose_landmarker)

## Verification and performance

The Android lab build uses `SNAPARA_LOCAL_FIREBASE=true` and `SNAPARA_LOCAL_STORAGE=true`, with the isolated physical-device fixture flag unset. The app is `app.snapara.local`. The fixture imports are self-contained and the lab entry point does not initialize Firebase. The ordinary debug build runs with all three flags unset.

| Command | Verified result |
| --- | --- |
| `flutter gen-l10n` | Exit 0. Regenerated bindings for English, Spanish, Indonesian, Thai and Vietnamese. |
| `flutter analyze --no-pub` | Exit 0. No issues. |
| `flutter test --no-pub --reporter expanded` | Exit 0. 75 passed, 0 failed and 0 skipped. Includes 11 capture, alignment and responsive-layout tests alongside existing tests. |
| `flutter build apk --debug --no-pub --flavor local --target lib/main_capture_lab.dart` | Exit 0. Standalone local APK built. Android package inspection identified `app.snapara.local` with target 36 and no camera or Android media-read permission. `zipalign -c -P 16 4` exited 0. |
| `flutter drive --no-pub -d emulator-5554 --flavor local --driver test_driver/capture_lab_driver.dart --target integration_test/capture_lab_render_test.dart` | Exit 0. The render scenario passed, the debug activity launched and produced 18 unique application frames. All PNGs decoded at the expected size. |
| `flutter test --no-pub --reporter expanded -d emulator-5554 --flavor local integration_test/capture_media_device_test.dart` | Exit 0. One test passed. Camera2 reported front and rear lens metadata. Eight orientation cases checked output dimensions, a JPEG wider than 8,192 px and an unknown asset slot were rejected, 32 fixture originals preserved the source SHA-256 and a reopened original was read back byte for byte. The same digest in the same journey and pose reused its ID and date. Different account and environment reads were rejected. |
| `flutter test --no-pub --reporter expanded -d emulator-5554 --flavor local integration_test/private_storage_probe_test.dart` | Exit 0. Two tests passed, covering immutable originals, per-account and per-environment isolation, authenticated media, native-key faults and failed migration recovery. |
| `flutter test --no-pub --reporter expanded -d emulator-5554 --flavor local integration_test/storage_validation_test.dart` | Exit 0. One test passed. Low-space and write-failure injections, Keystore lifecycle, and 96 synthetic originals totaling 60 MiB. The emulator reported software Keystore. |
| `flutter build apk --debug --no-pub` | Exit 0. Ordinary `app.snapara` debug APK built for target 36. Package inspection found no camera or media-read permission, fixture JPEG, or isolated SQLCipher, libsodium or JNA library. |

The first concurrent Gradle invocations collided in the Kotlin incremental cache and one nullable heterogeneous row required an explicit Kotlin array type. The serial APK compile passed after that correction. After app compilation, the initial ADB install stalled. The Pixel 9 AVD was restarted with its existing data and used for the follow-up.

The native media test ran on the Pixel 9 Android API 37 debug emulator. Across 32 fixture imports, p50 was **160 ms**, p95 was **562 ms** and PSS was **176,035 KiB** at baseline and at the largest sampled point. Each timing includes the platform call, JPEG derivative and encrypted vault writes. PSS was sampled before the test and after every eight imports. The workload uses one repeated compressed fixture and eight synthetic journeys. These results do not cover continuous peak memory, system memory pressure, physical camera pipelines, thermal throttling or production image formats.

The separate 96-original byte-vault regression reopened in **1,166 ms**, wrote at **84/295 ms p50/p95**, and read at **9/105 ms p50/p95**. PSS was **182,965 KiB** initially, **186,804 KiB** at the largest sampled point, and **184,359 KiB** at the end. The low-space cases use bounded fault injection. The run did not fill a filesystem or test physical Android key strength.

## Changes

| Area | Files |
| --- | --- |
| Flutter capture and media | `lib/main_capture_lab.dart`, `lib/features/capture/domain/{alignment,capture_media,capture_section}.dart`, `lib/features/capture/data/android_capture_library.dart`, `lib/features/capture/presentation/capture_lab.dart` |
| Shared vault and language packs | `lib/features/private_storage/data/android_private_storage_probe.dart`, `lib/features/private_storage/domain/private_storage.dart`, `lib/l10n/app_{en,es,id,th,vi}.arb` |
| Local Android variant | `MediaCatalog.kt`, `PrivateVault.kt`, `StorageApplication.kt` and `SyntheticCaptureMedia.kt` in `android/app/src/localStorage/kotlin/com/example/snapara_app/storage/` |
| iOS parity source | `ios/PrivateStorageFoundation/Sources/SnaparaPrivateStorageFoundation/CaptureMediaFoundation.swift` |
| Automated verification | `test/capture_lab_test.dart`, `integration_test/{capture_lab_render,capture_media_device}_test.dart`, `test_driver/capture_lab_driver.dart` |
| Governance and evidence | This report and Android evidence, `docs/design/SNAPARA_V5_CONFORMANCE.md`, `docs/governance/{DEVELOPMENT_ROADMAP,RISK_REGISTER,THREAT_MODEL}.md` and `docs/{decision-register,implementation-progress,requirements-traceability}.md`. |

## Acceptance and next gates

Phase 2E is scoped to founder review of the synthetic Android implementation. The visual evidence covers the rendered lab, and the test evidence covers the fixture vault path. Real private-media admission still requires physical Android and native iOS security approval. Android hardware keystore strength, device backup and transfer, OS-level low-memory behavior, and physical camera timing and interruptions remain unverified. On iOS, the source has no Xcode compile, signing, camera, backup, or iPhone runtime evidence. Existing D-05 and D-06 policies remain in force.

Start the next Phase 2 slice with signed physical Android capture and permission verification using synthetic inputs, independently of iOS build and runtime verification. Follow with the locally processed pose model, native photo picker and image formats, recoverable import jobs, and tests that compare original and derivative integrity. Review these gates before admitting real photographs. Once the native master §10.1 prerequisites pass, Phase 3 should use immutable media IDs and explicit original or aligned variants for comparison, then build progress history, measurements and goals. [Native master](../product/README.md) · [Platform handoff](../privacy-checkpoint/native-handoff.md)
