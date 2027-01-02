# Aurora Hub — Design System

The interface is clean, dark neutral glass with a silver-white accent. Surfaces sit over a live backdrop, borders are thin and quiet, and there are no decorative underlines or gloss hairlines on buttons. The Hub layout and the installer share the same glass language; every box above the backdrop is frosted with the same Glass frost setting, from the top shelf and tabs to rows, sheets and popups. Typography is Inter; icons are Lucide outline glyphs at 1.6–1.8 stroke drawn crisp; the app icon is the classic glossy silver infinity mark on a dark tile, sharpened for 1.2.

## Tokens (`qml/Theme.qml`)

### Color

| Token | Value | Use |
| --- | --- | --- |
| `ground` | `#0A0A0B` | Window card behind the shader |
| `surface` | `#121216` | Solid dark surfaces |
| `ink` | `#F4F5FA` | Titles, primary labels |
| `inkSoft` | `#C7CAD4` | Body copy, status, keys |
| `inkMuted` | `#989BA8` | Row descriptions, key badges |
| `inkDim` | `#9397A6` | Hints, counts, captions |
| `inkFaint` | `#7A7E8E` | Quietest helper text |
| `accent` | `#ECEEF2` | On state, indicator dot (silver-white) |
| `accentSoft` | `#D6D9E0` | Active pill and switch gradient end |
| `accentDeep` | `#B8BDC8` | Switch gradient deep stop |
| `accentInk` | `#131418` | Text on light pills and lit keys |
| `focusRing` | `#66ECEEF2` | Keyboard focus |
| `positive` | `#86E3B6` | Running / good status |
| `danger` | `#FF8E93` | Errors, close hover |
| `topoInk` | `#E4E6EA` | Default topography colour |
| `sheenColor` | `#F2F3F5` | Light sweep blade |

Translucent colors use QML's `#AARRGGBB` order (alpha first). White overlays carry meaning: 4–9% fill for quiet surfaces, 12–26% for borders and rims. `Theme.sheen` is a writable global switch for the glass light sweeps (Settings → Light sweeps). `Theme.motionSpeed` holds the background speed (Settings → Motion speed, 0.25× to 3×).

Keyforge keyboard tokens: tilted 3D graphite/indigo deck (`#2A1A1E3E` to `#1C090B18` glass rim), quiet indigo keycaps with dark legends, mint lit macro keys (`#74E8CF`), lavender lit Fortnite keys (`#B79CFF`) and gold keys that carry both (`#FFD38A`). No black-and-white deck and no pink.

### Type

Inter Regular 400, Medium 500, SemiBold 600, Bold 700. Sizes are integers because `font.pixelSize` is an int in QML: 20 for page titles, 14 for row titles and primary buttons, 13 for keys and chips, 12 for descriptions and captions, 11 for micro labels. Titles use −0.2 px letter spacing.

### Shape and space

- Window card fills the window (no outer margin, no drop shadow) with radius 16 and native Windows rounding (DWM corner hint plus a matching window region, radius `16 × dpr`): the app floats alone with slight rounded edges. Glass shelf radius 22, sheets and board radius 22–24, rows and preview cards radius 15–18, keycaps and chips radius 10–11, pills radius = height / 2.
- 28 px side margin for page content; 12–14 px shelf inset; rows stack with 10–12 px gaps; row height 66; shelf height 58.
- Controls: switch 46×26, pill button 42 high, search field 36 high, chips 35 high, colour swatches 24.

## Surfaces

**GlassPanel** is the single glass recipe: optional frosted backdrop (`ShaderEffectSource` of the live Backdrop, blurred and masked to the panel shape), a liquid fill with a four-band vertical tint, drifting lighter/darker patches, a 1 px rim at the edge only, a top-left gloss and the diagonal light sweep. Properties: `liquid`, `sweep`, `hoverSweep`, `blur`, `fillTop`, `fillBottom`, `radius`. `shadow: true` adds a soft blurred underlay for floating layers. Sweeps run only when `Theme.sheen` is on.

**Top shelf, tabs, rows, sheets, popups and Fortnite bind rows** all use the same `Theme.frost` value (`Glass frost`, 0.65 default). Nothing above the backdrop is left unfrosted: the shelf and tabs no longer blur more than the rows, and opened menus match the page beneath them. Rows keep a quieter fill and 1 px border, with no hover lift.

**Sheets and installer** sit on a frosted glass sheet over a scrim and enter with a short fade (no scale bounce). Only the left scrim and the back control close a right-side sheet; clicking inside never closes it.

**Keyforge** is a deliberately colored exception: a tilted 3D graphite/indigo deck with raised keycaps, mint macro keys, lavender Fortnite keys and gold both-binds. The key inspector is a frosted glass panel that slides in from the right.

## Motion

All motion is short, flat and eased, never bouncy or slippery. No springs, no press-scale, no hover lift, no slide-in glides, no hover sweeps, no laggy pointer follow.

| Event | Motion |
| --- | --- |
| Active tab pill | x moves 140 ms OutQuad; no bottom accent line |
| Tab change | loaded pages swap visibility with a 110 ms opacity fade (no slide) |
| Timeline key chooser | fade + scale 140–170 ms OutCubic |
| Key inspector | slides in from the right 200 ms OutCubic |
| Switch knob | 140 ms OutQuad slide; no pulse |
| Hover on rows and tiles | wash colour only, ~110–140 ms; nothing lifts or scales |
| Search field | width/opacity fades ≤140 ms, lens becomes a clear button |
| Results panel | short fade ≤140 ms; rows do not stagger slide in |
| Sheets | short fade (≤160 ms); no scale bounce |
| Toast | short fade |
| Backdrop light | light position follows the pointer directly; strength fades ≤120 ms; light only, no bend or ripple |
| Topography drift | continuous clock scaled by Motion speed (Settings); Tame drifts slowly, Wild faster |
| Light sweep | ambient sweep per panel only when Light sweeps is on; no hover sweep |

## Backdrop

One fragment shader (`qml/shaders/aurora.frag`) draws all modes with neutral greys and masks the window card to rounded corners. Uniforms: `uMeta(time, mode, lightStrength, motion)`, `uLight(x, y, w, h)`, `uShape(cornerRadius, speed, …)`, `uTint(r, g, b, 1)`. Time is scaled by the Motion speed value in `uShape.z`.

- **Tame** (default): fewer, softer contour lines on a dim neutral charcoal field, gentle elevation shading. The old busy look is kept as **Wild** (denser, brighter contours with faster drift). **Fade** is black, dark grey and grey patches that drift slowly; **Waves** is flowing ridges from black to light grey; **Plain** is near-black with a soft falloff.
- **Cursor light** works in every mode that draws lines: the pointer only adds a soft light pool that lifts the ground and makes nearby contour lines glow. The field does not bend, swirl, push or ripple on hover.
- **Topography colour** is chosen in Settings (Silver, White, Mint, Sand, Rose, Amber or Custom, default neutral `#E4E6EA`) and tints both the contour lines and the cursor light.

## Layout

- 1200×780 default; minimum 1040×680; the window card fills the whole window (no outer margin, no drop shadow). Frameless with native system move and eight resize edge zones.
- Shelf occupies the top of the card. Pages start below it and reserve the bottom for the status pill ("Paused, F8 to start" / "Running, N on").
- Hub list pages: title at left, count at right, rows spanning the page width, single column.
- Aim: radar card at left, content column at right.
- Keyforge: a two-option switch at the top picks **Keyforge** or **Fortnite binds**. Keyforge is a 3D tilted colored deck in 60%, 75% or 100% layouts (size switch at the top), with a mouse strip (LMB, RMB, MMB, M4, M5, Wheel Up, Wheel Down) and a legend. Clicking a key opens the key inspector with macro entries, Fortnite bind entries, Change/Remove buttons and record controls. Fortnite binds is a frosted grouped list (Building, Editing, Movement, Weapons); each row has the bind label, two key slots and an X that clears both slots. Empty slots read "Unbound".
- Overview: board with an Active modules hero (ring, count, Run macros, by-tab bars), tab tiles for Editing, Building, Movement, Utility, an Aim card with mini radar and Calibrate / Compare, and a bottom dock.
- Tune sheet: right-side panel, scrim over the page beneath. Drag edit shows Toggle key, Activation key, a Timeline card with the key chips in order, Delay (0–100 ms), an Edit styles switch, three boxes (Shotgun, Pickaxe, Sprint), Equip before / after and Style delay (0–100 ms). With Equip after, the timeline order is edit key, Delay, select edit hold, Style delay, style keys. Clicking a two-key chip opens an animated key chooser (no remove button); a one-key bind is used directly. Pickup shows Toggle key, Activation key, Hold / Toggle, the Interact key chip, Delay between presses (0–100 ms) and its Timeline.
- Sliders: dial controls with a round knob, tick marks and an animated numeric readout; Settings uses MiniSlider with the same feel.
- Settings: centered sheet, up to 880×624, radius 24, one page; two columns (Background cards at left, Topography colour + Light sweeps + Cursor light + Cursor strength + Motion speed + Glass frost at right). Glass frost (0–100 %) applies one blur value to every surface above the backdrop.
- Installer: 860×580 window, Welcome (icon, title, Install location, options, Keep my settings / Clear settings choice, step dots, Cancel / Install), Copying (smoothly counted percent at the left, continuous progress bar, file line, Cancel) and Done. The installer backdrop drifts like the app backdrop.

## Iconography

- **App icon**: `assets/icons/app.svg` with `app.ico` (16–256) and PNGs. The classic silver infinity loop on a rounded dark tile, redrawn sharper for 1.2; used for the window, the taskbar, shortcuts and the installer.
- **UI icons**: Lucide static 1.97 geometry stored as SVG path strings in `qml/IconData.js` and drawn by `Glyph.qml` with `QtQuick.Shapes` using `Shape.CurveRenderer` plus a 4-sample layer so the strokes stay crisp at every size (round caps and joins, 24×24 viewBox). Each icon is one path; multi-path icons are concatenated with explicit commands. Icons are never filled, except the tiny status dot and ON indicators in the overview. Icon tiles are neutral white-alpha glass, never blue.

## Content rules

Labels keep the established macro menu names ("Drag edit", "During drag edit", "Copy curve", "Lift keys, start something. Drag an action to rebind."). Sentences are plain and short. No exclamation marks, no marketing adjectives inside the app. Key names in the Fortnite keybinds list match Fortnite ("Building Edit", "Select Building Edit", "LeftShift", "Wheel Up").
