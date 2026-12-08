# Snapara brand source inventory

The source files supplied by the founder were found in the local Snapara Images folder. The archive and standalone preview were copied byte for byte. Use the original package for logo geometry and the verified V5 atlas for in-app UI colors and layout.

| File | Purpose | SHA-256 |
| --- | --- | --- |
| [Snapara-icon-package.zip](Snapara-icon-package.zip) | Original 78-entry archive. Contains vector masters, transparent variants, native launcher, app-store, web, and social exports, and the usage README and preview. | `09B40C5CDDB9E59DF0BC6E116317A6C41A6565A422644C0EE6D48E1658B328E4` |
| [Snapara-icon-preview.png](Snapara-icon-preview.png) | Original standalone icon overview. | `3C51BEA32CD51D4FB512C68E0F5119589B5379D0F8E00AC0449A33773C77BB68` |
| [snapara-symbol-white.png](../../../assets/brand/snapara-symbol-white.png) | Transparent white mark from the archive. The showcase tints it to V5 lime in Flutter. | `6502D8FCEAB3F615A30204A0344C6D918F4C25E17C3CCD868B2A751DC11A81F9` |

The package's Concept 03 artwork includes its own lime and blue export variants. V5 governs the showcase canvas, surfaces and lime accent. Existing native launcher artwork stays in place. Use of the packaged PNG avoids introducing an SVG runtime dependency. The SVG masters remain in the source archive.

The comparison, gallery, camera and studio use two synthetic fixture images generated with the built-in image tool and cropped from a single contact sheet to equal-size JPEGs. They depict a fictional adult in the same room, fully clothed and in the same stance. They carry no real product or private user data. [Older fixture](../../../assets/showcase/fixture-1.jpg) · [Recent fixture](../../../assets/showcase/fixture-2.jpg)

## Synthetic fixture prompt

```text
Use case: photorealistic-natural. Create one landscape 3:2 raster contact sheet for a synthetic-data Flutter mobile progress-photo demo. Exactly two seamless equal-width vertical photo panels side-by-side divided at the exact horizontal midpoint, no borders, no captions, no type, no logos or UI. Both photos show the same fictional fully clothed adult woman in her early thirties with medium brown skin and dark tied-back hair in plain charcoal exercise t-shirt, black straight leggings and light gray running shoes, standing naturally and front-facing with arms relaxed 15 degrees from sides, composed neutrally with no fitness transformation, no changes to body size. Both panels contain the complete standing adult head to toes with comfortable space, equal head height, centered in each panel. A refined minimal home studio, warm gray plaster wall and dark charcoal floor, softly lit from the left. Keep both shots almost identical, with only subtle change in room light and relaxed stance. Tactile, realistic everyday smartphone capture, restrained warm-gray editorial grading and no stylized effects. These are clearly fictional photo fixtures and no original person or brand asset should be used.
```

## Sign-in preview artwork

The Android local preview includes the unaltered [Google multicolor G](https://developers.google.com/identity/branding-guidelines) and the white left-aligned [Apple sign-in mark](https://developer.apple.com/design/resources/#technologies) from the official Apple artwork package. These are preview-only flavor-scoped assets. Provider SDK integration and production brand review remain separate.

| Local provider artwork | SHA-256 |
| --- | --- |
| `assets/showcase/providers/apple-white.png` | `1F270ED470E58BCA3251DFC546372ED4C5771DBAFE0E3623BBBE5D21840103FB` |
| `assets/showcase/providers/google-g.png` | `D1CE9C2AF0B10A7333ABC99BC706F9A6A199E5B65BF3E3009624F076B8638E6A` |

The `local` Android flavor references a byte-identical copy of the white Snapara mark for its system launch window. Runtime tint supplies the V5 accent. The default launcher artwork is a separate release decision.
