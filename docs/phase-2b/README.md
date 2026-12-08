# Limited Phase 2B acceptance report

**Engineering checks passed. Founder visual approval is pending.** The ten representative Flutter compositions use the Snapara V5 Apple Dark Edition and run as a development-only Android showcase. The tests and screenshots exercise synthetic data. The updated [design system and component inventory](design-system.md), [brand inventory](../design/brand/README.md) and [staging checklist](../staging-configuration-checklist.md) are available for review.

## 1. Local Git checkpoint

D-08a is complete. The dedicated Git root is `C:/Users/ihaba/AndroidStudioProjects/snapara_app`. The screened 166-file Phase 2A foundation is committed on local `main` as `6250a2e`, `Checkpoint verified Snapara Phase 2A foundation`. The app repository has no remote configured and the Phase 2B changes are in the working tree for review. The staging index is empty.

## 2. Android visual evidence

Frames were captured at 1080×2424 from the Flutter surface on Pixel 9 `emulator-5554`, Android API 37, with the local debug variant. Engineering reviewed each frame after correcting the full-pose framing in camera and comparison and removing Flutter's debug ribbon. The synthetic-data disclosure remains visible on every screen. Longer sections scroll, and the five navigation destinations remain available at large text sizes.

| Android capture | Composition |
| --- | --- |
| [01 – Welcome](screenshots/01-welcome.png) | Original Snapara mark, privacy copy, registration and sign-in entry. |
| [02 – Sign in](screenshots/02-signIn.png) | Sample Apple, Google, email, password and recovery controls. |
| [03 – Today](screenshots/03-today.png) | Date, week strip, journey progress, actions and timeline. |
| [04 – Progress](screenshots/04-progress.png) | Comparison photos, photo library entry and progress categories. |
| [05 – Photo library](screenshots/05-library.png) | Two dated synthetic photos and original-photo treatment. |
| [06 – Smart Camera](screenshots/06-camera.png) | Synthetic full-frame pose, guide and manual-capture controls. |
| [07 – Compare](screenshots/07-compare.png) | Reference dates, shared framing and an interactive preview slider. |
| [08 – Lifestyle](screenshots/08-lifestyle.png) | Optional nutrition, sleep, activity and notes. |
| [09 – Reports & studio](screenshots/09-reports.png) | Sample AutoMovie, LifeMovie, report, share card and coach entries. |
| [10 – Profile & settings](screenshots/10-profile.png) | Sample verified account and Snapara Free settings. |
| [11 – Today at 200% text](screenshots/11-today-large-text.png) | Wrapped heading and date strip, scrollable content and two-row destination layout. |
| [12 – Standalone Android launch](screenshots/12-standalone-launch.png) | Full Android screenshot with system bars after launching the regular showcase APK. |

Synthetic photo panels use two views of one fictional adult generated with the built-in image tool from a text prompt. Sign-in previews accept no account input, guide/shutter and creative controls operate only within the preview, and no runtime camera or photo permission was added. The standalone showcase uses `app.snapara.local`, with no showcase route added to the Phase 2A or default app router. Existing verified-auth checks continue to govern access to the protected development route.

## 3. Verification

| Check | Actual result |
| --- | --- |
| Flutter analyzer | `flutter analyze --no-pub` exited 0 with zero issues. |
| Flutter tests | `flutter test --no-pub --reporter expanded` exited 0. 30 passed, 0 failed, 0 skipped. The run includes all 11 Phase 2A baseline checks and 19 new showcase checks. |
| Small screen and large text | All ten compositions rendered and scrolled in Flutter widget tests at 320×568 logical pixels with 200% text. The Android screenshot drive also captured Today at 200%. |
| Accessibility and localization | Android tap-target size and labeled-target guidelines passed for Today. The selected tab exposes its button label, selected state and tap action. Five locale tests exercised English, Spanish, Thai, Indonesian and Vietnamese. A forced RTL test verified mirrored destination order. |
| Phase 2A rules regression | Loopback Firebase Auth and Firestore suite exited 0. 11 passed, including the enclosing Node test. 0 failed, skipped or canceled. The exercised cases included verified ownership, client write denials, cross-account and private-path denials, synthetic provider claims and trusted entitlement mutations. |
| Phase 2A Android regression | 1 passed, 0 failed, 0 skipped. Registration, verification, sign-in/out, reset and unverified second-account isolation ran on the Pixel 9. The Flutter regression also rejected an old verification response after switching accounts. |
| Default debug APK | `flutter build apk --debug --no-pub` exited 0. APK inspection found `app.snapara`, project `snapara-app-6c224`, Android backup disabled and zero showcase images. |
| Android screenshot drive | `assembleLocalDebug` passed, the APK installed, and the one screenshot integration case exited 0 with all 11 PNGs. Each route heading and disclosure rendered and all three local images decoded before capture. No Flutter exception was reported. |
| Standalone showcase APK | Standalone `flutter build apk --debug --no-pub --flavor local -t lib/main_showcase.dart` and installation passed. Android reported `Status: ok`, a cold start of 4,765 ms and the showcase activity resumed. The app process stayed active and its log contained no matched fatal exception. The local build packages demo project `demo-snapara-phase2a`; ZIP inspection found all three flavor-scoped images. |
| Unexecuted | iOS build and VoiceOver, physical Android and TalkBack, native-speaker translation review, live OAuth/Firebase and deployed rules, store sandbox, native camera, and encrypted storage/backup verification. |

The initial analyzer and widget runs identified setup and test-harness issues that were corrected before the passing runs. The debug screenshot harness logged image-reader cleanup and emulator frame warnings during capture. This run establishes successful rendering and route access. Performance requires dedicated device measurement.

## 4. Files created and modified

| Area | Paths |
| --- | --- |
| Shared Flutter design system | New `lib/core/theme/snapara_tokens.dart`, `lib/core/widgets/snapara_components.dart` and `lib/core/widgets/snapara_navigation.dart`. |
| Showcase | New `lib/main_showcase.dart` and five Dart files under `lib/features/showcase/`, covering composition, journey, media, profile and shared preview widgets. |
| Assets | New `assets/brand/snapara-symbol-white.png` and two `assets/showcase/fixture-*.jpg` files. Original archive and preview copied into `docs/design/brand/` with the checksum inventory. |
| Localization and packaging | Modified the five `lib/l10n/app_*.arb` files and added local-only asset entries to `pubspec.yaml`. No package versions changed. |
| Tests and evidence | New `test/showcase_test.dart`, `integration_test/showcase_capture_test.dart`, `test_driver/showcase_driver.dart` and 12 PNGs under `docs/phase-2b/screenshots/`. |
| Records | New acceptance report, design-system guide, and staging checklist. Updated design index, decision register, implementation progress and requirements traceability. |

## 5. Pending decisions and gates

- **Founder visual acceptance.** Review the rendered compositions against V5 on the target device class before accepting the limited slice for further feature work.
- **D-03 / D-04.** Account allowlist and username policy, trusted provisioning, live Google and Apple verification, linking, and real email behavior.
- **D-05 / D-06.** Offline session limits, recovery, bounded retention and deletion, platform-protected storage verification, and bulk export policy.
- **D-07.** Store verification, restore/refund/grace/revocation, entitlement lifecycle, and commercial policy. Keep optional trials, premium single exports and referral rewards disabled.
- **D-08b.** Separate staging ownership, billing approval, platform access, deployed rule verification and eventual release provisioning. Follow the [staging checklist](../staging-configuration-checklist.md) under separate authorization.

Production Firebase and store configuration received no changes. The design-system implementation is ready for founder visual review. Subsequent product flows remain gated by the applicable product decisions, live-service checks and native security verification.
