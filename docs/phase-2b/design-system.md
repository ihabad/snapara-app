# Snapara Phase 2B design system

[Snapara V5 Apple Dark Full Atlas](../design/README.md) governs UI and UX. The [native Flutter master](../product/README.md) governs product behavior and privacy. The representative work follows V5 states 2 and 5 (entry), 12 (Today), 33 (Smart Camera), 45, 47, and 48 (comparison modes), 52 (Progress), 54 (Lifestyle), 89 (studio), and 114 (settings). The photo library uses the same photo, date and navigation primitives as the progress area. These compositions are an initial selection from the atlas.

## Architecture

- `lib/core/theme/app_theme.dart` remains the color authority. The showcase uses black canvas, `#1C1C1E` surfaces, `#2C2C2E` raised controls, `#38383A` dividers, `#F5F5F7` text, `#A1A1AA` secondary text and `#CBF547` lime. Flutter uses system typography and Material vector icons. The existing app can still select light and dark themes.
- `lib/core/theme/snapara_tokens.dart` defines semantic spacing, radius, heading, supporting text, readable content width and minimum targets. Widgets reference `ColorScheme` roles. Page scaffolding uses directional alignment and scrollable content.
- `lib/core/widgets/` contains the general components below. `lib/features/showcase/` binds them to synthetic compositions, has its own GoRouter, and owns only transient preview state. Locale changes stay in the preview process. Account and local-data repositories are outside this dependency graph.
- `lib/main_showcase.dart` permits an Android debug build of the existing `local` flavor. The three image assets are flavor-scoped. The default and Phase 2A authentication entry points remain separate. The preview-picker button is an engineering control. Every route shows the localized synthetic-data disclosure.
- No camera permission, picker, OAuth connection, purchase request or private record collection was added. Showcased actions either change preview state, navigate within the showcase, or show localized sample feedback.

## Component inventory

| Component | Responsibility |
| --- | --- |
| `SnaparaHeading` | Page and section typography with heading semantics. |
| `SnaparaSurface` | Rounded surface for content and section groups. |
| `SnaparaAction` | Primary and secondary actions with icons, wrapping labels and an accessible target. |
| `SnaparaRow` | Baseline list and settings row with optional caption and action. |
| `SnaparaStatus` | Text-and-icon status with no color dependency for meaning. |
| `SnaparaNavigation` | Selected semantics, five ordered destinations and a prominent Capture control. Flows into two rows at high text scale. |
| `PreviewTitle`, `PreviewGroup` | Showcase page headers and divider-separated lists. |
| `PreviewWeek`, `PreviewThumbnail`, `PreviewPhoto` | Locale-aware dates, accessible photo buttons and local synthetic media. |
| Camera and comparison controls | Synthetic framing guides, pose labels, comparison modes and accessible slider. |

## Running locally

Open a PowerShell session in the repository with an Android emulator. Select `Preview screens` in the disclosure bar to open any composition. Welcome and Settings expose the preview language selector.

```powershell
$env:SNAPARA_LOCAL_FIREBASE='true'
flutter run --debug --flavor local -t lib/main_showcase.dart -d emulator-5554
```

The screenshot test launches the same entry point and saves native Flutter frames through the integration-test driver.

```powershell
$env:SNAPARA_LOCAL_FIREBASE='true'
flutter drive --debug --no-pub --flavor local -d emulator-5554 --driver=test_driver/showcase_driver.dart --target=integration_test/showcase_capture_test.dart
```
