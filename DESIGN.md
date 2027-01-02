# Aurora Hub — Design System

The interface is monochrome: strictly black, grey and white, with Inter typography everywhere. Surfaces sit over a live neutral backdrop; borders are thin and quiet, and there are no decorative underlines or gloss hairlines on buttons. Every label, keycap, chip, slider, keyboard and dialog uses the same neutral language. The Hub layout and the installer share the same glass recipe; when Glass frost is 0 %, every glass surface is fully transparent (no blur, fill, rim or shadow). Icons are Lucide outline glyphs at 1.6–1.8 stroke drawn crisp. The app icon is the restored classic glossy white/grey/black tile with an infinity mark.

## Tokens (`qml/Theme.qml`)

### Color

All tokens are neutral (R = G = B); there are no hue accents.

| Token | Value | Use |
| --- | --- | --- |
| `ground` | `#0A0A0A` | Window card behind the shader |
| `surface` | `#131313` | Solid dark surfaces |
| `ink` | `#F4F4F4` | Titles, primary labels |
| `inkSoft` | `#CCCCCC` | Body copy, status, keys |
| `inkMuted` | `#9C9C9C` | Row descriptions, key badges |
| `inkDim` | `#939393` | Hints, counts, captions |
| `inkFaint` | `#7A7A7A` | Quietest helper text |
| `accent` | `#ECECEC` | On state, indicator dot (silver-white) |
| `accentSoft` | `#D8D8D8` | Active pill and switch gradient end |
| `accentDeep` | `#BCBCBC` | Switch gradient deep stop |
| `accentInk` | `#131313` | Text on light pills and lit keys |
| `focusRing` | `#66ECECEC` | Keyboard focus |
| `positive` | `#DEDEDE` | Running status (neutral) |
| `positiveDim` | `#26DEDEDE` | Running status wash |
| `danger` | `#F2F2F2` | Error emphasis (neutral) |
| `topoInk` | `#E4E4E4` | Default topography colour |
| `sheenColor` | `#F2F2F2` | Light sweep blade |
| `sheenDim` | `#59F2F2F2` | Light sweep falloff |
| `glassTop` | `#17FFFFFF` | Glass top fill |
| `glassBottom` | `#07FFFFFF` | Glass bottom fill |
| `glassBorder` | `#24FFFFFF` | Glass rim |
| `hairline` | `#14FFFFFF` | Quiet divider |
| `hairlineStrong` | `#2EFFFFFF` | Stronger divider |
| `hover` | `#0EFFFFFF` | Hover wash |
| `rowTop` | `#0FFFFFFF` | Row fill top |
| `rowBottom` | `#08FFFFFF` | Row fill bottom |
| `rowBorder` | `#14FFFFFF` | Row border |
| `rowHover` | `#1AFFFFFF` | Row hover |

Translucent colors use QML's `#AARRGGBB` order (alpha first). White overlays carry meaning: 4–9 % fill for quiet surfaces, 12–26 % for borders and rims. `Theme.sheen` is a writable global switch for glass light sweeps (Settings → Light sweeps). `Theme.motionSpeed` holds the background speed (Settings → Motion speed, 0.25× to 3×). `Theme.tabFrost` (`Theme.frost`) is Glass frost, 0.65 by default.

Neutral keyboard tokens (flat board): `keyDeckTop #181818`, `keyDeckBottom #0D0D0D`, `keyDeckBorder #1FFFFFFF`, `keyTop #2A2A2A`, `keyBottom #181818`, `keyLip #080808`, `keyBorder #26FFFFFF`, `keyLegend #DADADA`, `keyLegendDim #9A9A9A`, `keyLitTop #FFFFFF`, `keyLitBottom #E4E4E4`, `keyLitLegend #141414`, `keyLitGlow #40ECECEC`. Fortnite bind chips and set keys use neutral fills and the same Inter font as every other label.

### Type

Inter Regular 400, Medium 500, SemiBold 600, Bold 700. Every text item uses `Theme.font` (Inter), including keyboard legends, key-inspector binds, Fortnite key chips, combo steps and timeline chips. Sizes: 20 for page and sheet titles, 23 for the Keybinds title (**Keyboard** / **Fortnite binds**), 14 for row titles and primary buttons, 13 for keys and chips, 12 for descriptions and captions, 11 for micro labels. Titles use −0.2 px letter spacing; numeric readouts use tabular figures.

### Shape and space

- Window card fills the window (no outer margin, no drop shadow) with radius 16 and native Windows rounding (DWM corner hint plus matching window region, radius `16 × dpr`): the app floats alone with slight rounded edges. Glass shelf radius 22, sheets and board radius 22–24, rows and preview cards radius 15–18, keycaps and chips radius 9–11, pills radius = height / 2.
- 28 px side margin for page content; 12–14 px shelf inset; rows stack with 9–12 px gaps; row height 66; shelf height 58.
- Controls: switch 46×26, pill button 42 high, search field 36 high, chips 28–35 high, keybind chips 24 high.

## Surfaces

**GlassPanel** is the single glass recipe. Above frost 0 it uses an optional frosted backdrop (`ShaderEffectSource` of the live Backdrop, blurred and masked to the panel shape), a neutral fill, subtle drifting patches, a 1 px rim at the edge only, a top-left gloss and the diagonal light sweep. Properties: `liquid`, `sweep`, `hoverSweep`, `blur`, `fillTop`, `fillBottom`, `radius`. `shadow: true` adds a soft blurred underlay for floating layers. Sweeps run only when `Theme.sheen` is on.

**Glass frost 0 %** is a hard transparency rule: `GlassPanel` sets `glassActive` false when `Theme.frost <= 0.001`, hides the blur layer, shader, rim and shadow, and skips backdrop capture and clock sync. Only the panel's content remains visible over the backdrop. This applies to the top shelf, tabs, rows, sheets, popups, keybinds and settings.

**Top shelf, tabs, rows, sheets, popups and Fortnite bind rows** all use the same `Theme.frost` value (`Glass frost`, 0.65 default). Rows keep a quieter fill and 1 px border, with no hover lift.

**Sheets and installer** sit on a glass sheet over a scrim. The Tune sheet slides in on `x` over 180 ms OutCubic with a 150 ms opacity fade; the Settings sheet fades in over 150–160 ms; neither uses a scale bounce. Only the left scrim and the back control close a right-side sheet; clicking inside never closes it. At frost 0 the settings scrim and sheet shadows are also hidden (clicking outside still closes the Settings sheet via Esc, the X or the outside click area).

**Keybinds** uses no coloured surface exception. The keyboard is a flat top-down neutral board; the Fortnite bind list is neutral glass rows with no coloured marker lines; key chips are neutral white/grey, never purple. The key inspector is a neutral glass panel that slides in from the right. The right-side view pill has comfortable top spacing and shows **Keyboard** or **Fortnite binds** as the large top-left title.

## Sliders

`TuneSlider` is the restored tick-ruler control: label and large value at top, a ruler of vertical ticks below, with active ticks brightening toward the handle and the nearest tick taller. Dragging snaps to the step. When the value changes, an internal displayed value rolls with a 180 ms OutCubic number animation; both the number and the lit ticks follow the rolling value, so numbers roll up and down smoothly. All macro delay sliders run 0–100 ms with step 1 and unit `ms`.

`MiniSlider` is the restored compact settings track with a thin 4 px rail and a round 14 px handle; Settings uses it for cursor strength, motion speed and Glass frost. Its readouts roll with the same 180 ms OutCubic animation as `TuneSlider`.

## Motion

All motion is short, flat and eased, never bouncy or slippery. No springs, no press-scale, no hover lift, no slide-in glides for pages, no hover sweeps, no laggy pointer follow.

| Event | Motion |
| --- | --- |
| Active tab pill | x moves 140 ms OutQuad; no bottom accent line |
| Tab change | loaded pages swap visibility with a 110 ms opacity fade (no slide) |
| Slider number | rolls 180 ms OutCubic; ticks follow the animated value |
| Timeline key chooser | show: opacity 140 ms + scale 170 ms OutCubic; hide: 110 ms InQuad |
| Key inspector | slides in from the right 200 ms OutCubic |
| Switch knob | 140 ms OutQuad slide; no pulse |
| Hover on rows and tiles | wash colour only, ~110–140 ms; nothing lifts or scales |
| Search field | width/opacity fades ≤140 ms, lens becomes a clear button |
| Results panel | short fade ≤140 ms; rows do not stagger slide in |
| Sheets | Tune sheet slides `x` 180 ms OutCubic + opacity 150 ms fade; Settings fades 150–160 ms; no scale bounce |
| Toast | short fade |
| Backdrop light | light position follows the pointer directly; strength fades ≤120 ms; light only, no bend or ripple |
| Topography drift | continuous clock scaled by Motion speed (Settings); Tame drifts slowly, Wild faster |
| Light sweep | ambient sweep per panel only when Light sweeps is on; no hover sweep |

## Backdrop

One fragment shader (`qml/shaders/aurora.frag`) draws all modes with neutral greys and masks the window card to rounded corners. Uniforms: `uMeta(time, mode, lightStrength, motion)`, `uLight(x, y, w, h)`, `uShape(cornerRadius, speed, …)`, `uTint(r, g, b, 1)`. Time is scaled by the Motion speed value in `uShape.z`.

- **Tame** (default): fewer, softer contour lines on a dim neutral charcoal field, gentle elevation shading. The older busier look is kept as **Wild** (denser, brighter contours with faster drift). **Fade** is black, dark grey and grey patches that drift slowly; **Waves** is flowing ridges from black to light grey; **Plain** is near-black with a soft falloff.
- **Cursor light** works in every mode that draws lines: the pointer only adds a soft light pool that lifts the ground and makes nearby contour lines glow. The field does not bend, swirl, push or ripple on hover.
- **Topography colour** is neutral only: grey/white swatches and a grey brightness pad; any stored non-neutral tint is folded to neutral when Settings opens. It tints both the contour lines and the cursor light.

## Layout

- 1200×780 default; minimum 1040×680; the window card fills the whole window (no outer margin, no drop shadow). Frameless with native system move and eight resize edge zones.
- Shelf occupies the top of the card. Pages start below it and reserve the bottom for the status pill ("Paused, F8 to start" / "Running, N on").
- Hub list pages: title at left, count at right, rows spanning the page width, single column. Utility adds a neutral sub-tab strip under the title: **Macros**, one tab per custom combo, and a **+** tab; rows below switch between the standard Utility rows and a selected combo row.
- Aim: blank page; no title, cards, radar or rows.
- Keybinds: title at top-left reading **Keyboard** or **Fortnite binds**; view toggle pill at top-right with adequate top spacing; 60% / 75% / 100% selector in Keyboard view. Keyboard view is a clean flat top-down keycap grid for each layout plus a compact neutral mouse-button row. Bound keys use white/grey highlight; macro activation/toggle keys use a subtle outline; clicking a key opens the inspector with neutral bind slots (Change/Remove/X) and macro key entries. Fortnite binds is a grouped neutral list (Building, Editing, Movement, Weapons) with bind label, two key slots and an X that clears both slots; empty slots read "Unbound". Group rows have no coloured bar at the left.
- Overview: board with an Active modules hero (ring, count, Run macros, by-tab bars), four tab tiles for Editing, Building, Movement and Utility in a 2×2 grid, and a bottom dock.
- Tune sheet: right-side panel, scrim over the page beneath. Header shows the macro title and switch. Body shows Toggle key, Activation key (except Instant build, Click sprint, Crouch peek and Weapon pullout), a Timeline card at the top, then controls and 0–100 ms TuneSliders. Every timeline key/hold chip is clickable and opens the animated slot chooser popup; bind key chips display the chosen key.
  - Drag edit: Timeline (style if before, Style delay, Building Edit, Delay, Select Building Edit hold, style if after), Delay, Style delay, Edit styles switch, three style boxes (Shotgun, Pickaxe, Sprint) with exclusive single selection, Before edit / After edit.
  - Single edit: Timeline (Building Edit, Delay, Select Building Edit), Delay.
  - Rapid edit: Timeline (Building Edit, Delay, Select Building Edit, Chain delay), Delay, Chain delay.
  - Simple edit: Timeline (Building Edit spam), Delay.
  - Instant build: Timeline (Place Building hold), info box with the exact mouse-only warning; keyboard bind becomes default.
  - Prefire: Timeline (Shoot, Delay, Wall, Place Building), Delay.
  - Wall retake: Timeline (activation arm, Shoot hold -> Place Building hold, Shoot release -> Wall + release Place Building); no delay sliders.
  - Click sprint: Timeline (Shoot -> Delay -> Sprint), Delay.
  - Zenn mantle: Stair / Wall / Floor mode switch; Stair timeline (Stair, Rotate Building once, Place Building hold, Jump spam) with Spacebar delay; Wall/Floor shows two timelines (Timeline 1 Wall / Floor loop, Timeline 2 Spacebar Jump spam) and both Wall / Floor delay and Spacebar delay.
  - Crouch peek: Timeline (Shoot press -> Crouch -> Delay -> Shoot hold; release -> Shoot up), Delay.
  - Anti aim: Timeline (Crouch spam), Delay.
  - Weapon pullout: Timeline (Edit + style before/after with delay), Delay, three exclusive style boxes (Shotgun, Pickaxe, Sprint), Before edit / After edit.
  - Fast heal: Timeline (Util, Delay, Shoot), Delay.
  - Pickup: Timeline (Interact spam), Hold / Toggle, Delay.
  - Own combo: sub-tab strip with combo names and **+**; name field, enabled switch, toggle key, activation key, Record sequence button, step list (key badge, per-step Delay slider 0–100 ms, remove button), Delete combo button.
- Settings: centered sheet, up to 880×624, radius 24, one page; two columns (Background cards at left, neutral Topography colour + Light sweeps + Cursor light + Cursor strength + Motion speed + Glass frost at right). Glass frost (0–100 %) applies one blur value to every surface above the backdrop, and 0 % makes every surface fully transparent.
- Installer: 860×580 window, Welcome (icon, title, Install location, options, Keep my settings / Clear settings choice, step dots, Cancel / Install), Copying (smoothly counted percent at the left, continuous progress bar, file line, Cancel) and Done. The installer backdrop drifts like the app backdrop.

## Iconography

- **App icon**: `assets/icons/app-256.png` is the restored old glossy white/grey/black rounded tile with a bold infinity loop; `app-64.png`, `app-32.png` and `app.ico` are generated from it, and `app.svg` is the matching vector source. Used for the window, taskbar, shortcuts, installer and brand chip. Windows CI uses the committed raster rather than re-rendering from SVG.
- **UI icons**: Lucide static 1.97 geometry stored as SVG path strings in `qml/IconData.js` and drawn by `Glyph.qml` with `QtQuick.Shapes` using `Shape.CurveRenderer` plus a 4-sample layer so strokes stay crisp at every size (round caps and joins, 24×24 viewBox). Icons are never filled, except the tiny status dot and ON indicators in the overview. Icon tiles are neutral white-alpha glass.

## Content rules

Labels use the macro menu names: "Drag edit", "Single edit", "Rapid edit", "Simple edit", "Instant build", "Prefire", "Wall retake", "Click sprint", "Zenn mantle", "Crouch peek", "Anti aim", "Weapon pullout", "Fast heal", "Pickup", "Own combo". Sentences are plain and short. No exclamation marks, no marketing adjectives inside the app. Key names in Fortnite binds match Fortnite ("Building Edit", "Select Building Edit", "Place Building", "Rotate Building", "Shoot", "LShift", "Wheel Up"). The Instant build warning copy is exact: "Please add a secondary place building keybind that isn't a mouse button." Slider values use `ms` for macro delays and `%` only for Settings sliders. Never use colour to signal state; use brightness, fill and outline within black/grey/white.
