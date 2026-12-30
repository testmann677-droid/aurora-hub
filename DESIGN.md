# Aurora Hub — Design System

The interface is dark charcoal glass with one lavender accent. Surfaces are translucent over a live backdrop, borders are hairlines, and the only strong color is reserved for active states. Typography is Inter; icons are Lucide outline glyphs at 1.6–1.8 stroke.

## Tokens (`qml/Theme.qml`)

### Color

| Token | Value | Use |
| --- | --- | --- |
| `ground` | `#09090C` | Window card behind the shader |
| `ink` | `#F4F3F8` | Titles, primary labels |
| `inkSoft` | `#C6C4D0` | Body copy, status, keys |
| `inkMuted` | `#9896A5` | Row descriptions, key badges |
| `inkDim` | `#858392` | Hints, counts, captions |
| `inkFaint` | `#615F6D` | Quietest helper text |
| `accent` | `#CDB9FF` | On state, glow, indicator dot |
| `accentSoft` | `#B49BF3` | Active pill and switch gradient end |
| `accentDeep` | `#8A6FE0` | Switch gradient deep stop |
| `accentInk` | `#1A1526` | Text on light pills and lit keys |

Translucent colors use QML's `#AARRGGBB` order (alpha first). White overlays carry meaning: 4–8% fill for quiet surfaces, 12–26% for borders and rims, 36–50% for specular hairlines.

### Type

Inter Regular 400, Medium 500, SemiBold 600, Bold 700. Sizes are integers because `font.pixelSize` is an int in QML: 20 for page titles, 14 for row titles and primary buttons, 13 for keys and chips, 12 for descriptions and captions, 11 for micro labels. Titles use −0.2 px letter spacing.

### Shape and space

- Window card radius 24, glass shelf radius 22, sheets and board radius 22–24, rows and preview cards radius 15–18, keycaps and chips radius 10–11, pills radius = height / 2.
- 28 px side margin for page content; 12–14 px shelf inset; rows stack with 10–12 px gaps; row height 66; shelf height 58.
- Controls: switch 46×26, pill button 42 high, search field 36 high, chips 35 high.

## Surfaces

**GlassPanel** is the single glass recipe: optional frosted backdrop (`ShaderEffectSource` of the live Backdrop, blurred and rounded with a mask), tint gradient, 1 px rim, and a top specular hairline that fades at both ends. Used for the shelf, search results, overview board, dock, settings sheet, tune panel and radar card. `shadow: true` adds a soft blurred underlay for floating layers.

**Rows** use a lighter recipe: translucent fill, 1 px border, hover wash, and a centered top specular. No blur inside rows, so the backdrop stays quiet behind text.

**Sheets** sit above a 60% scrim and enter with opacity plus a 0.96 → 1.0 scale over 240–360 ms OutCubic.

## Motion

All motion is short and eased, never bouncy except the switch knob spring.

| Event | Motion |
| --- | --- |
| Active tab pill | x slides with OutCubic (~300 ms); the pill is one shared surface behind the labels |
| Switch knob | `SpringAnimation` spring 3.2, damping 0.42; track fades 190 ms |
| Search field | width 0 → 360 with 460 ms OutExpo, lens becomes a clear button |
| Results panel | 320 ms OutCubic drop-in, 220 ms fade, rows stagger in |
| Sheets | 240 ms fade, 360 ms scale |
| Toast | fade and 8 px lift |
| Backdrop light | light position settles with SmoothedAnimation, strength fades 520 ms |
| Topography drift | continuous clock over 2 hours; roughly one contour-width per minute |

## Backdrop

One fragment shader (`qml/shaders/aurora.frag`) draws all modes and masks the window to rounded corners.

- **Topography**: warped fbm contours every 1/8 of the height field, finer micro-contours at 1/23, dim base lines (about 3–7% luminance), elevation shading, vignette and grain. The pointer light adds a soft radial lift, a wide halo, and boosts contour lines within the pool — soft enough to read text over it.
- **Fade**: four drifting gaussian pools of dark grey and one faint lavender pool on a near-black field.
- **Plain**: near-black with a gentle vertical gradient.
- Cursor light works in all three modes; it can be switched off in Settings.

## Layout

- 1200×780 default; minimum 1040×680; 10 px transparent margin around the window card for the drop shadow. Frameless with native system move and eight resize edge zones.
- Shelf occupies the top 84 px of the card. Pages start at y = 74 and reserve the bottom 58 px for the status pill ("Paused, F8 to start" / "Running, N on").
- List pages: title at left, count at right, rows spanning the page width, single column.
- Aim: radar card at left (336–404 px wide), content column at right.
- Keys: keyboard card full width (six rows of 15 unit columns, 42 px keys), action chips below in a Flow.
- Overview: centered 1092 px board over the backdrop, dock 564×50 at the bottom.
- Tune sheet: right-side panel 680 px wide, scrim over the page beneath.
- Settings: centered 764×584 sheet.

## Iconography

Lucide static 1.97 geometry stored as SVG path strings in `qml/IconData.js` and drawn by `Glyph.qml` with `QtQuick.Shapes` (round caps and joins, 24×24 viewBox). Each icon is one path; multi-path icons are concatenated with explicit commands. Icons are never filled, except the tiny status dot and ON indicators in the overview.

## Content rules

Labels stay as they appear in Infinity 1.1 ("Drag edit", "During drag edit", "Copy curve", "Lift keys, start something. Drag an action to rebind."). Sentences are plain and short. No exclamation marks, no marketing adjectives inside the app. The About page carries the exact credit line: "Glass effect: PrismGlass by DENZ Automation. All credits: LICENSES.txt".
