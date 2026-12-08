# Snapara Phase 2B.1 visual refinement

**Founder approved the Phase 2B.1 synthetic visual foundation.** Phase 2B engineering acceptance carries forward. This refinement extends its isolated showcase and preserves V5, the native product master, the five product destinations, and the verified-auth and local-first boundaries.

## Before and after on Android

The approved comparison baseline is the [Phase 2B evidence](../phase-2b/README.md). The paired Flutter surfaces use the same Pixel 9, Android API 37, portrait 1080×2424 pixels and 420 dpi. The first ten rows use standard text. The matched large-text row uses a test override of 200%. The two cold-launch captures come from the Android screen including system bars. The clean captures retain a discreet “Synthetic preview” label. The normal local build displays the full development disclosure and preview picker.

| Composition | Before | After |
| --- | --- | --- |
| Welcome | [Before](../phase-2b/screenshots/01-welcome.png) | [After](screenshots/01-welcome.png) |
| Sign in | [Before](../phase-2b/screenshots/02-signIn.png) | [After](screenshots/02-signIn.png) |
| Today | [Before](../phase-2b/screenshots/03-today.png) | [After](screenshots/03-today.png) |
| Progress | [Before](../phase-2b/screenshots/04-progress.png) | [After](screenshots/04-progress.png) |
| Populated photo library | [Before](../phase-2b/screenshots/05-library.png) | [After](screenshots/05-library.png) |
| Smart Camera | [Before](../phase-2b/screenshots/06-camera.png) | [After](screenshots/06-camera.png) |
| Compare | [Before](../phase-2b/screenshots/07-compare.png) | [After](screenshots/07-compare.png) |
| Lifestyle | [Before](../phase-2b/screenshots/08-lifestyle.png) | [After](screenshots/08-lifestyle.png) |
| Reports & studio | [Before](../phase-2b/screenshots/09-reports.png) | [After](screenshots/09-reports.png) |
| Profile & settings | [Before](../phase-2b/screenshots/10-profile.png) | [After](screenshots/10-profile.png) |
| Today at 200% text | [Before](../phase-2b/screenshots/11-today-large-text.png) | [After](screenshots/11-today-large-text.png) |
| Welcome cold launch | [Before](../phase-2b/screenshots/12-standalone-launch.png) | [After](screenshots/12-standalone-launch.png) |

[Side-by-side compare](screenshots/13-compare-side-by-side.png) · [Ghost overlay](screenshots/14-compare-ghost.png) · [Empty library](screenshots/15-library-empty.png) · [Sparse library](screenshots/16-library-sparse.png) · [Original photo viewer](screenshots/17-library-original.png) · [Sign in at 200%](screenshots/18-sign-in-large-text.png) · [Camera with full development disclosure](screenshots/19-camera-development.png)

## Design and interactions

- The [premium standard](../design/SNAPARA_PREMIUM_UI_STANDARD.md) is enforced in [AGENTS.md](../../AGENTS.md). The [179-state matrix](../design/SNAPARA_V5_CONFORMANCE.md) records components, layout, navigation, type, accessibility, variants, and delivery/review status.
- Shared Flutter code establishes the [component architecture](components.md) for scaffolds, navigation, content and focus, fields, lists, buttons, charts, media controls and status states. Colors stay in `AppTheme.dark`. `cupertino_ui` is now a direct dependency at its already resolved version.
- The entry keeps the original mark and uses official provider artwork for synthetic Apple and Google buttons. Text input uses sample labels, local validation, visibility toggle and keyboard traversal. Data stays in transient memory and successful sample submission clears it.
- Today foregrounds the daily photo and keeps Quick Log, Planner and timeline available in the preview. Progress exposes the paired photo reference first. Archive supports date groups, search, date filters, selection, a full-frame viewer and separate empty/sparse scenarios.
- The camera uses a contextual return, a full-pose viewfinder and a centered shutter. The tool row and capture settings preserve timer, guide, ghost preview, manual capture, flip, import and voice affordances. Compare supports date choice, touch dragging, keyboard slider, step buttons, side-by-side and ghost overlay. Low contrast or distorted image framing is a visual defect.
- Lifestyle displays fictional records and localizable elapsed time and timestamps. The sample sleep-duration chart presents historical values without an assessment. Studio uses sample stills and preview entry points while preserving the export privacy boundary. Settings retains explicit account, preference, subscription and private-data groups.

## Scope and limitations

The archive uses the two existing synthetic photo originals. The image-generation service returned a usage-limit response when creating additional fixtures. An optional CLI generation mode requires separate authorization and an API key. Existing file hashes and full-frame image proportions are preserved. The sample studio and comparison use these same two originals. The comparison overlay is illustrative and contains no alignment processing. Callout, source and asset details are in the [brand inventory](../design/brand/README.md).

Only the local Android debug showcase can open these routes. Normal product navigation and Firebase bootstrap remain separate. There is no camera hardware, data storage, export, production account, checkout or billing activity in these demonstrations. The [decision register](../decision-register.md) continues to govern unresolved product and live-platform decisions. The native storage and real camera/media checkpoints precede Phase 3 under native master §10.1.

## Engineering visual review

The first on-device renders showed a tight head crop in Today, excess letterboxing in side-by-side comparison, and the integration test pointer blemish. The final pass adjusts the daily crop, fits the comparison row to the full original frames, and suppresses test pointer painting during capture. Camera and comparison preserve head-to-toe framing, and the alternate large-text dock leaves the content scrollable. The current grouping in Settings and open rows in Lifestyle give the screens distinct structures. The visual evidence still exercises only two fictional photo originals. Gallery density and studio media variety need richer fixture sets for future product-state review.

A separate cold-start check found the stock Flutter launch window before the rendered entry. The local Android flavor now uses a black launch/normal theme with the supplied Snapara mark tinted to V5 lime. The default Android configuration and launch resources remain outside this replacement. This work uses resource overlays and adds no Android runtime dependency. [Android splash screen](https://developer.android.com/develop/ui/views/launch/splash-screen) · [Flutter launch theme](https://docs.flutter.dev/platform-integration/android/splash-screen)

## Verified commands and scope

| Check | Observed result |
| --- | --- |
| `flutter gen-l10n` and `flutter pub get --offline` | Passed. All five launch locale resources generated. The existing `cupertino_ui` resolved to 1.1.7 before and after becoming a direct dependency. |
| `flutter analyze --no-pub` | Final result zero issues and exit 0. |
| `flutter test --no-pub --reporter expanded` | 51 passed, zero failed or skipped. Includes the original 11 Phase 2A baseline cases, the 19 Phase 2B showcase regressions and 21 refinement checks. |
| Layout, focus and semantics | Ten compositions checked at 320×568 logical px with 200% text. Visible controls across all ten passed Flutter Android target-size and label tests. Tests also check token contrast, forced RTL, compact dock, reduced motion, keyboard next/submit, long strings and media controls. |
| Phase 2A Node rules regression | 11 reported passed, including the wrapper, with zero failed/skipped. Emulator project `demo-snapara-phase2a`. Rules and negative tests remained unchanged. |
| Phase 2A Android regression | One end-to-end case passed on `emulator-5556`, Android API 37, including the rerun after the local launch theme change. Registration, verification, sign-out/in, password reset and account switch passed. The last run exited 0 with an ADB force-stop cleanup timeout. A separate bounded retry also timed out on that emulator. A separate Flutter test verified rejection of a superseded verification result. |
| Phase 2B.1 Android drive | One screenshot integration case passed on Pixel 9, issuing 18 frames through the driver. The case checks route titles, asset decode, clean review marker and full development marker. One additional full-screen ADB PNG records the ordinary standalone entry, for 19 after PNGs total. |
| Standalone cold launch | Pixel 9 reported `Status: ok`, `LaunchState: COLD` and 10,387 ms. The activity resumed and Welcome rendered with the full development disclosure. No fatal error was observed in the app process. Earlier debug wait commands timed out even though Android eventually drew the activity. The sampled early transition was black. APK inspection confirms the local branded splash resource. This is startup smoke evidence. |
| Android packaging | Default and local debug APKs built. AAPT2 identified `app.snapara` with the existing `snapara-app-6c224` project and zero Flutter showcase images, and `app.snapara.local` with the demo project and all five Flutter showcase assets. Both packaged `allowBackup=false`; only the local variant carried the emulator network resource. No camera, microphone or media permission observed in either merged manifest. |
| Remaining checks | Native iOS renders, physical devices, TalkBack/VoiceOver, native-speaker copy review, production startup performance, live providers and storage/commerce/security verification are unexecuted. |

The first analyzer run exposed SDK import and assignment issues. Early widget tests also exposed missing scroll-to-target setup. The corrected final analyzer and test runs passed. The Android debug screenshot harness emitted frame and accessibility-bridge diagnostics during capture. The Flutter checks and rendered evidence establish the observed preview behavior. Native accessibility and profile-build performance remain separate gates.

## Files and Git

- Shared design components live in `lib/core/theme/snapara_tokens.dart` and `lib/core/widgets/snapara_*.dart`. Refined compositions and fixtures live in `lib/features/showcase/`; `lib/main_showcase.dart` remains the isolated entry point.
- Updated the five `lib/l10n/app_*.arb` resources, `pubspec.yaml` and `pubspec.lock`. Added the two official provider marks under `assets/showcase/providers/`. Local Android launch resources are under `android/app/src/local/`.
- Updated `test/showcase_test.dart`, added `test/showcase_refinement_test.dart`, and refined `integration_test/showcase_capture_test.dart` and its `test_driver` output. The original Phase 2B screenshot PNGs are the preserved before set.
- Added the premium standard, all-state design matrix, component guide, after captures and this report. Updated AGENTS and project progress. The separate [enterprise governance addendum](../governance/README.md) records the newly supplied standards.
- The dedicated Git root remains `snapara_app` at Phase 2A baseline `6250a2e`. Phase 2B changes and governance are unstaged. No remote is configured.
