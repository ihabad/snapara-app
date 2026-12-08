# Snapara architecture

## Project layout

| Location | Responsibility |
| --- | --- |
| `lib/main.dart` | Initialize the existing Firebase app and start Flutter. |
| `lib/app/` | Compose the app, configure the router, and connect global themes and localization. |
| `lib/core/theme/` | Map the V5 dark palette to Material color roles and derive the light scheme from the V5 accent. |
| `lib/core/widgets/` | Build shared page framing and content that can scroll under large text scaling. |
| `lib/features/counter/` | Keep the developer counter's presentation, state, and in-memory storage together. |
| `lib/l10n/` | Maintain ARB strings for English, Spanish, Thai, Indonesian, and Vietnamese. |

## Phase 1 decisions

1. Use `go_router` for declarative navigation. The development build has a single `/` route for the counter. Product entry and deep links need verified authentication before they expose product data or capabilities.
2. Use `ChangeNotifier` for feature-owned state and inject repository interfaces into controllers. The demo repository holds an integer in memory for the screen's lifetime. A new app instance starts at zero as before.
3. Use the [in-project V5 Apple Dark Full Atlas](design/README.md) for UI and UX. The Material dark scheme maps the atlas background, surfaces, separator, text, and `#CBF547` accent to semantic roles. The demo follows system appearance, uses native platform typography, and derives its light scheme from the V5 accent. Check native screen layouts against the atlas as features are implemented.
4. Use `gen-l10n` for app strings and `material_ui` localization delegates for framework controls on Flutter 3.50. Use directional layout primitives and locale-aware formatting. Native-speaker review applies to product copy before release.
5. Keep account services outside feature repositories for private records. The planned native private store uses encrypted app-private media and an encrypted SQLite database with platform-protected keys, atomic writes, versioned migrations, and account isolation. The current in-memory repository exercises the boundary before the private storage implementation.

## Privacy boundary

- Private photos, media derivatives, journey and lifestyle records, health values, and on-device analysis belong in local repositories. Firebase writes for these records are outside the approved data flow. Firebase access belongs behind an explicitly approved account or business service.
- Keep originals intact. Derived previews, edited media, and exports need separate files. Backup and export flows require an explicit user action. Backups need encryption before leaving the device.
- Android automatic app backup is disabled in the main manifest. Before storing private data, verify device-transfer behavior and backup exclusions on supported Android devices and apply iOS backup exclusions to the private store.

Dependencies added by Phase 1 are `go_router` for navigation and direct declarations of Flutter's `flutter_localizations` and `intl` for generated strings and formatting. Resolve versions from `pubspec.lock` and repeat the app and native build checks when changing the SDK or packages.

Run `flutter pub get` in a fresh checkout before building directly with a native tool. Flutter generates the platform plugin registrants. The repository ignore rules cover these outputs, caches, build artifacts, and signing and credential files.

Phase 2A adds an authentication repository and session controller using the existing GoRouter and ChangeNotifier architecture. The isolated Android app routes signed-out and unverified identities away from its verified preview. A separately scoped backend account check is required before product routes can open. [Local Firebase verification](../dev/firebase/README.md)

## Enterprise system boundary

The [system design](governance/SYSTEM_DESIGN.md) describes the observed directory structure, dependency choices, account interfaces and future lifecycle controls. The [enterprise governance index](governance/README.md) is the permanent entry point for the security, test, performance, scaling, cost and release standards. The [data design](governance/DATABASE_DESIGN.md) extends the existing private storage ADR with schema, migration and verification expectations. The [Phase 2B.1 component guide](phase-2b.1/components.md) documents the isolated showcase and shared adaptive design layer.

Phase 2C adds a storage port in `lib/features/private_storage`. The Flutter test adapter tracks session generations and calls an opt-in Android local debug bridge. The bridge serializes requests and owns the active vault. SQLCipher owns the catalog and authenticated files hold encoded media bytes. The Keystore wrapper stays on Android. No product route constructs this adapter. [Storage ADR](adr/0001-private-native-storage.md) · [Acceptance evidence](phase-2c/README.md)
