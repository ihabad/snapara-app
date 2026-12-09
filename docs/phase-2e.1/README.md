
# Phase 2E.1 visual corrections and engineering checkpoint

The founder provisionally accepted Phase 2E within its synthetic Android engineering scope. This revision addresses the visual review in the existing isolated app. Final visual acceptance awaits founder review.

## Scope and authority

The working references are the native master §§3, 5, 8, 27–28 and 49.2–49.4, V5 states 33–38, 41, 44, 138–139, new10, new13 and new15, and the accepted Phase 2B.1 camera and archive compositions. REL-02 governs truthful operation states, DAT-01/DAT-05 govern encrypted storage and immutable originals, PERF-02 governs paged and bounded media loading, and QA-01/QA-07 govern evidence and regressions. Owners are Mobile and QA, with the founder responsible for visual acceptance. [Native master](../product/README.md) · [V5 standard](../design/SNAPARA_PREMIUM_UI_STANDARD.md) · [V5 conformance](../design/SNAPARA_V5_CONFORMANCE.md) · [ADR 0001](../adr/0001-private-native-storage.md)

The local debug launcher owns the preview selector. Camera, review, import and archive have contextual controls and a quiet synthetic disclosure. Successful camera saves use a bounded Today confirmation. The product router and authentication continue independently of the lab. The original assets, locale set and D-05/D-06 policy govern this work.

## Implementation

| Area | Correction |
| --- | --- |
| Camera | Shared contextual top bar, image-fitted guides, quiet corner marks, framed countdown with a separate cancel action, compact pose and timer segments, accessible pose sheet at large text, numeric ghost opacity, and shared reduced-motion-aware sheets. |
| Photo review | Full photograph, current pose, contextual back and retake, distinct busy and retry states. The pending request stays available after a failed save. Concurrent confirmation writes once. |
| Magic Import | Photo-first selection grid and per-item pending, processing, imported, duplicate, failed and skipped states. Batch progress counts completed attempts. Cancellation stops between writes, and retry preserves already imported results. |
| Archive | The synthetic account catalog pages across fixture journeys in chronological order. Date groups and responsive thumbnails are lazy-rendered. Date or pose search loads later metadata pages without decoding their images. Selection, search filters, add-photo action and full-frame viewing use existing shared controls. |
| Privacy | The local vault checks its existing account/environment lease before reads or saves. Original bytes and encrypted derivatives use the established native write path. Android preview image providers are released on disposal or background. No dependency or vault schema change. |

## Before-and-after evidence

The before and after frames use the Pixel 9 emulator on Android API 37 at 1080 × 2424 and 420 dpi. The 18 original Phase 2E files provide the comparison baseline. The 25 distinct revision PNGs total 12,694,460 bytes. Standard frames use English. Paired frame 10 uses Thai at 200% text. The archive population grows from two records in the baseline to 34 in the revision.

| Composition | Before | After | Visual review |
| --- | --- | --- | --- |
| Camera access | [Before](../phase-2e/screenshots/01-camera-permission.png) | [After](screenshots/01-camera-permission.png) | Explains when access is needed and points to the viewfinder. |
| Empty archive | [Before](../phase-2e/screenshots/02-library-empty.png) | [After](screenshots/02-library-empty.png) | A direct Add photos action opens Magic Import. |
| Smart Camera | [Before](../phase-2e/screenshots/03-viewfinder-manual.png) | [After](screenshots/03-viewfinder-manual.png) | The full subject sits inside quiet fitted guides, with the shutter centered below. |
| Camera controls | [Before](../phase-2e/screenshots/04-camera-controls.png) | [After](screenshots/04-camera-controls.png) | The sheet separates timer choices, ghost opacity and grid. |
| Photo review | [Before](../phase-2e/screenshots/05-photo-review.png) | [After](screenshots/05-photo-review.png) | The full frame leads, with pose, save and retake under it. |
| Magic Import | [Before](../phase-2e/screenshots/06-magic-import-selected.png) | [After](screenshots/06-magic-import-selected.png) | Larger thumbnails, visible selection checks and the selected count lead into import. |
| Photo library | [Before](../phase-2e/screenshots/07-library-populated.png) | [After](screenshots/07-library-populated.png) | Date sections and lazy two-column thumbnails replace the list. The workload contains 34 encrypted fixture records. |
| Permission denied | [Before](../phase-2e/screenshots/08-camera-denied.png) | [After](screenshots/08-camera-denied.png) | The retry path has a permission-specific explanation. |
| Camera unavailable | [Before](../phase-2e/screenshots/09-camera-unavailable.png) | [After](screenshots/09-camera-unavailable.png) | The camera state offers retry and a Magic Import alternative. |
| Thai permission at 200% | [Before](../phase-2e/screenshots/10-permission-th-200.png) | [After](screenshots/10-permission-th-200.png) | The heading, body and action wrap in the same locale and configuration. |
| Countdown | [Before](../phase-2e/screenshots/11-camera-countdown.png) | [After](screenshots/11-camera-countdown.png) | A prominent number sits on the image, with a separate cancel action. |
| Camera interrupted | [Before](../phase-2e/screenshots/12-camera-interrupted.png) | [After](screenshots/12-camera-interrupted.png) | The image is cleared and the viewfinder can be reopened. |
| Duplicate import | [Before](../phase-2e/screenshots/13-magic-import-duplicate.png) | [After](screenshots/13-magic-import-duplicate.png) | The two items show different outcomes, including an explicit already-in-library label. |
| Camera starting | [Before](../phase-2e/screenshots/14-camera-loading.png) | [After](screenshots/14-camera-loading.png) | An operation-specific progress surface replaces generic loading text. |
| Save recovery | [Before](../phase-2e/screenshots/15-photo-save-recovery.png) | [After](screenshots/15-photo-save-recovery.png) | The original review frame stays visible, with a named retry action. |
| Import recovery | [Before](../phase-2e/screenshots/16-magic-import-recovery.png) | [After](screenshots/16-magic-import-recovery.png) | A failed thumbnail remains identifiable and can be retried. |
| Import processing | [Before](../phase-2e/screenshots/17-magic-import-processing.png) | [After](screenshots/17-magic-import-processing.png) | Per-photo status and processed count explain the pending work. |
| Import canceled | [Before](../phase-2e/screenshots/18-magic-import-cancelled.png) | [After](screenshots/18-magic-import-cancelled.png) | The successful item stays visible beside the skipped item. |

Additional corrected states

- [Permanent denial preview](screenshots/19-permission-blocked.png)
- [Save in progress](screenshots/20-photo-saving.png)
- [Partially completed import](screenshots/21-magic-import-partial.png)
- [Thai viewfinder at 200%](screenshots/22-viewfinder-th-200.png)
- [Separate development selector](screenshots/23-development-selector.png)
- [Vietnamese archive at 200%](screenshots/24-library-vi-200.png)
- [Full original opened from the archive](screenshots/25-library-original.png)

## Engineering verification

| Command | Result |
| --- | --- |
| `flutter gen-l10n` | Exit 0. English, Spanish, Thai, Indonesian and Vietnamese bindings generated. |
| `flutter analyze --no-pub` | Exit 0. No issues. |
| `flutter test --no-pub --reporter expanded` | Exit 0. 77 passed, 0 failed and 0 skipped. The focused suite covers guide clipping, concurrent save confirmation, per-item restart, and all five languages for the permission and viewfinder layout at 320 × 620 and 200% text. |
| `flutter drive --no-pub -d emulator-5554 --flavor local --driver test_driver/capture_lab_driver.dart --target integration_test/capture_lab_render_test.dart` | Exit 0. The final Android scenario passed and rendered 25 frames. It selected an archive item, opened its original, found an older date through paginated search, and confirmed that cancellation retained one successful write. |
| `flutter test --no-pub --reporter expanded -d emulator-5554 --flavor local integration_test/capture_media_device_test.dart` | Exit 0. One test passed. Pages returned 16 + 16 unique records in order. Wrong-account and wrong-environment archive and original access were rejected. Native JPEG orientation bounds, duplicate identity and original digest checks passed. |
| `flutter test --no-pub --reporter expanded -d emulator-5554 --flavor local integration_test/private_storage_probe_test.dart` | Exit 0. Two tests passed. The suite exercises encrypted original integrity, isolated partitions, native key faults and failure recovery. |
| `flutter build apk --debug --no-pub --flavor local --target lib/main_capture_lab.dart` and `flutter build apk --debug --no-pub` | Both exited 0. The package IDs are `app.snapara.local` and `app.snapara`. The ordinary APK contained zero showcase assets or isolated vault libraries. The inspection found no new camera or media-read permission. |

The native media test measured 32 fixture writes at 41 ms p50 and 76 ms p95. Process PSS was 165,682 KiB initially and 223,293 KiB at its largest sampled point. These are debug emulator measurements. They do not establish profile or physical-device limits.

The initial render scenario failed when the test scrolled the archive selection count out of view. The revised check selects by the native photo ID and returns to the count. An intermediate visual review showed that two archive frames could be recorded before the images painted and one saving frame still showed a test pointer. The final capture waits for decoded thumbnails and lets the test pointer clear.

The V5 camera comparison shows the restored contextual header and full-width 3:4 image with unobstructed framing. In the archive, grouped images, crop disclosure, selection and search are visible. The Vietnamese large-text frame moves the longer search instruction above the field and uses a one-column layout. The original viewer shows the full frame.

The Android synthetic build and device tests used `SNAPARA_LOCAL_FIREBASE=true` and `SNAPARA_LOCAL_STORAGE=true`. The physical fixture flag was unset. The ordinary build used all three flags unset.

## Remaining gates

Android hardware camera and OS permission behavior, device security, signed iOS build and runtime, real picker formats, landmark inference and private-media admission remain separate. Permanently denied and interrupted camera states represent synthetic inputs. The archive uses the existing bounded 240 px thumbnail derivative and loads a full original only on request. The two fixture images repeat across synthetic dates and poses. The archive implements date and pose search and selection for this review. Production chapter, notes, favorites and exclusions remain governed by the V5/master scope.
