# Phase 2B.1 shared Flutter components

Use the [premium UI standard](../design/SNAPARA_PREMIUM_UI_STANDARD.md) for all new work. The initial [Phase 2B record](../phase-2b/README.md) is the before baseline. GoRouter and app entry-point isolation carry forward. The refinement makes the existing locked `cupertino_ui` 1.1.7 a direct dependency because the installed Flutter SDK deprecated its legacy Cupertino import. Resolved versions remain the same.

| Component family | Source and behavior |
| --- | --- |
| Palette, typography, dimensions | `AppTheme.dark` owns the V5 roles. `snapara_tokens.dart` defines typography, tabular metadata, gutter, corner radii, width and target size. |
| Adaptive scaffold, top bar, large titles, dock | `snapara_scaffold.dart`, `SnaparaTopBar`, `SnaparaHeading`, `SnaparaNavigation`. Safe areas, keyboard insets, scrollable body, reduced-motion routes and a compact destination sheet. |
| Action, icon action, grouped rows and divider | `snapara_components.dart`. Reusable focus and press treatment, primary/secondary/plain variants, inset separators and status with text. |
| Form and search fields | `SnaparaField` configures system keyboard actions, focused/error styles, validation and optional search icon or password control. Preview accepts synthetic identities in memory. |
| Segments, switch, slider, date choice | `snapara_interactions.dart` provides responsive segments, adaptive switch and slider, and a date sheet restricted to actual sample-photo dates. |
| Sheets, menu and alert | Shared bounded sheet with dismissal, context menu and adaptive dialog. RTL layout and text scaling apply across variants. |
| Photo grid and viewer | `snapara_media.dart` uses responsive tiles and a contained original viewer. Archive date grouping, filtering, search and selection use local fixture data. |
| Camera and comparison | `showcase_media.dart` composes shared controls with a camera guide, simulated shutter review, comparison modes, directional drag and independent step controls. Camera and comparison have contextual back navigation. |
| Charts, loading, empty and error | `SnaparaChart` pairs real fixture values with readable labels and offers text rows at large scale. `SnaparaState` represents loading, empty and error for media and archive states. |

The app uses one visual system and keeps standard Flutter input semantics. Cupertino transitions on iOS and adaptive dialogs, switches and sliders apply platform conventions where appropriate. Actual device verification for this phase is Android.

## Local review commands

PowerShell commands for the existing local emulator flavor. The regular entry displays the full development notice and preview picker. The capture driver writes only into the Phase 2B.1 evidence directory.

```powershell
$env:SNAPARA_LOCAL_FIREBASE='true'
flutter run --debug --flavor local -t lib/main_showcase.dart -d emulator-5554
flutter drive --debug --no-pub -d emulator-5554 --flavor local --driver=test_driver/showcase_driver.dart --target=integration_test/showcase_capture_test.dart
```
