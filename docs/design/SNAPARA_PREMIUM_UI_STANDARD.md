# Snapara V5 premium native UI standard

Apply this standard to every [documented V5 state](SNAPARA_V5_CONFORMANCE.md) and new UI. The founder's decisions and [native product master](../product/README.md) govern behavior, privacy, security and commercial rules. The [V5 Apple Dark Full Atlas](README.md) governs visual and interaction intent. Use this standard to bring those references into shared Flutter components. Record conflicts before implementing a material change.

## Composition and hierarchy

- Put the content that answers the user's immediate question first. Today shows the day's photo when one exists. Progress and the library foreground photography, Lifestyle foregrounds recorded information, and Studio previews the creative outputs. Use grouped surfaces for forms, settings and related records. Use spacing, alignment and a recessed divider where grouping needs no card.
- Use the device's system type and script fallback from Flutter platform typography. Start with 34 logical px and semibold for page headings, 20 and semibold for sections, 16 regular for reading and rows, 14 regular for secondary copy, and 12 medium for metadata. Use medium for actions, stronger weights selectively and tabular figures for dates, times and comparable values. Let hierarchy and flow adapt to accessibility scaling. [Apple layout](https://developer.apple.com/design/human-interface-guidelines/layout) · [Apple typography](https://developer.apple.com/design/human-interface-guidelines/typography)
- Use increments of 4 logical px, with common gaps of 8, 12, 16, 24 and 32 and a 20 px content gutter on phones. Keep text widths readable on larger viewports and reserve room for keyboard and system insets. Use directional start/end insets and mirroring. [Flutter adaptive layout](https://docs.flutter.dev/ui/adaptive-responsive)

## Snapara appearance

| Role | Color |
| --- | --- |
| Canvas | `#000000` |
| Grouped surface | `#1C1C1E` |
| Elevated or selected surface | `#2C2C2E` |
| Separator | `#38383A` |
| Primary text | `#F5F5F7` |
| Secondary text | `#A1A1AA` |
| Brand and principal action | `#CBF547` |

Use opaque graphite for control layers, black for the canvas and whitespace between sections. At standard dimensions the primitives use 8 px media corners, 12 px control corners, 16 px grouped surfaces and 24 px sheet corners. Avoid extra framing. Lime belongs on the principal action or a meaningful active indicator with a second visual or semantic cue. Stateful elements need pressed, keyboard-focused, selected and disabled treatments. [Apple dark appearance](https://developer.apple.com/design/human-interface-guidelines/dark-mode) · [Apple materials](https://developer.apple.com/design/human-interface-guidelines/materials) · [Apple buttons](https://developer.apple.com/design/human-interface-guidelines/buttons)

Use the original Snapara mark without changing its proportions. The shared app glyph set uses Flutter rounded/outlined Material vector icons at consistent optical sizes. Platform-provided back and dismissal controls and official identity artwork retain their platform or provider conventions. Use official Apple and Google artwork only in the corresponding provider controls. Check production provider buttons with the provider SDK and platform review. Bundle no proprietary Apple font or SF Symbols files. [Apple icons](https://developer.apple.com/design/human-interface-guidelines/icons) · [Apple sign-in](https://developer.apple.com/design/human-interface-guidelines/sign-in-with-apple) · [Google sign-in branding](https://developers.google.com/identity/branding-guidelines)

## Navigation and interaction

- Keep Today, Progress, Capture, Lifestyle and Reports in order. Use a safe-area dock on the main views, with a recognizably different camera glyph and a short active indicator. At large text sizes use a single current-destination control opening the full ordered destination sheet. Keep Capture reachable and give text room to wrap. Preserve platform back behavior on review, editing and settings surfaces. Immersive capture and comparison use a contextual top bar and return to the appropriate main view. Record the preview's entry and return paths separately from future product navigation. [Apple navigation](https://developer.apple.com/design/human-interface-guidelines/navigation-and-search) · [Apple tab bars](https://developer.apple.com/design/human-interface-guidelines/tab-bars)
- Use bottom sheets for bounded tasks, filters and contextual choices. Give them a title, an obvious dismissal control and scrollable content. Use alerts for consequential actions with explicit outcomes and a clear cancel path. Use grouped rows for related Settings data and open rows for chronological records. Inline reversible controls respond immediately. [Apple sheets](https://developer.apple.com/design/human-interface-guidelines/sheets) · [Apple lists](https://developer.apple.com/design/human-interface-guidelines/lists-and-tables)
- Use short, predictable transitions and native keyboard, editing and safe-area behavior. The showcase uses reduced-motion-aware GoRouter transitions and sheets, with an iOS Cupertino transition, a short Android fade and no route animation when the OS requests it. Haptics complement the shutter press where available. Provide the same outcome with accessible controls. [Apple motion](https://developer.apple.com/design/human-interface-guidelines/motion) · [Flutter Cupertino catalog](https://docs.flutter.dev/ui/widgets/cupertino)
- Put search near its results and include clear/filter controls and honest no-results states. Show selection as text or glyph and semantics as well as color. Keep lists usable with a keyboard and at 200% text. [Apple search fields](https://developer.apple.com/design/human-interface-guidelines/search-fields)

## Photos, camera, comparison and studio

Use the content-first treatment of Photos, Camera, Journal and similar native apps as an interaction reference while retaining the Snapara design vocabulary. Thumbnails may use clearly disclosed crops. Keep the full original aspect ratio in the viewer and meaningful capture framing. Preserve originals and use separate derivatives for alignment, editing, redaction and exports. Distinguish a comparison of original frames from an aligned derivative. Use full-viewfinder capture with a centered shutter, context-specific controls and a manual alternative. Comparison controls require explicit dates, visible selection, a slider or drag handle and independent accessible actions. Use neutral, descriptive captions and no ranking or body assessments. Studio previews describe outputs before export and keep visibility, disclosure and sharing explicit. [Apple image views](https://developer.apple.com/design/human-interface-guidelines/image-views)

## Accessibility, privacy and acceptance

Use at least 48×48 logical targets for core tappable controls, meaningful localized labels and explicit headings, selected states and focus affordances. Read focus in content order and include equivalent controls for gestures. Keep semantic access to photo descriptions and chart values, and expose recording and error states in text. Honor scaling and reduced motion. At large sizes switch dense layouts to meaningful alternatives such as an ordered navigation sheet and a week-details sheet. Exercise all five launch languages, RTL, keyboard insets, contrast and 200% text. [Apple accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility) · [Flutter adaptive design](https://docs.flutter.dev/ui/adaptive-responsive)

Keep preview interactions, fixture assets and capture controls in the isolated local debug entry point. Label synthetic evidence visibly. Product routes require verified access. Keep private data local and follow the master and ADR for security, retention, exports and recovery. Treat loading, failure and availability as actual state and describe synthetic interactions as such.

Before visual acceptance record applicable conformance rows, baseline and new device frames at matching configuration, visual corrections, relevant regression results and any platform or copy review still pending. The founder reviews rendered evidence before phase acceptance. The [component guide](../phase-2b.1/components.md) records the implemented primitives and usage.
