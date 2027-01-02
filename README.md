# Aurora Hub 1.2

**Aurora Hub 1.2** is a desktop macro menu for Windows 10/11, built with C++20 and Qt 6.7+ (Qt Quick / QML, Basic style). It has one **Hub** layout: **Client mode is removed**, and the tab pills at the top open **Editing, Building, Movement, Utility and Aim**, plus Keybinds. Drag edit and Pickup run as real macros on the **1.1.0 macro engine**: a global Win32 keyboard and mouse hook watches the activation and toggle keys and `SendInput` sends the keys from your Fortnite keybinds while Aurora Hub is in the background. Every surface above the backdrop uses the same **Glass frost** setting — top shelf, tabs, rows, tune sheet, Fortnite keybind list and popups. **Keyforge** is the 3D keyboard on the Keybinds tab; clicking a key opens the key inspector to see, record, change or remove its macro and Fortnite binds. The app starts with every macro off and every bind and key unbound. The ground is a dark topographic backdrop that lights up under the pointer. The auto updater checks for a newer GitHub release after start and every 6 hours; when one exists, a red notice in the bottom-right corner offers **Download now** (downloads and installs in place) or **Later**.

## Requirements

| Item | Version |
| --- | --- |
| OS | Windows 10 21H2+ or Windows 11 (x64) |
| Compiler | Visual Studio 2022, MSVC v143, C++20 (`/std:c++20` is set by CMake) |
| CMake | 3.24 or newer |
| Qt | 6.7 or newer, MSVC 2022 x64 kit |

Qt modules used: Core, Gui, Qml, Quick, QuickControls2 (Basic style), QuickEffects through the QML module `QtQuick.Effects` (ships with Qt Quick), Network (update check and download), and ShaderTools (build-time only, compiles the two shaders). Win32 libraries: `user32` (global hooks and `SendInput`), `gdi32`, `dwmapi`, `ole32`, `shell32`.

Not used: Electron, Tauri, WebView2, ImGui, egui, WPF, WinUI, Avalonia, Slint, Qt Widgets, Qt 5, qmake, Python, Node.

## Build on Windows

The GitHub workflow builds with CMake, Ninja and the MSVC developer environment. From an x64 Native Tools / Developer PowerShell for VS 2022:

```powershell
pwsh -File scripts\fetch-fonts.ps1
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH=C:\Qt\6.8.3\msvc2022_64
cmake --build build
```

The executable is `build\aurora_hub.exe`, and the setup helper is `build\aurora_setup_stub.exe`.

A Visual Studio generator also works (output goes to `build\Release\`):

```bat
cmake -B build -G "Visual Studio 17 2022" -A x64 -DCMAKE_PREFIX_PATH=C:\Qt\6.8.3\msvc2022_64
cmake --build build --config Release
```

### Fonts

The four Inter TTF files (about 1.7 MB) are not stored in git. Fetch Inter 4.1 into `assets\fonts` once before building:

```powershell
pwsh -File scripts\fetch-fonts.ps1
```

The GitHub workflow runs the same script.

> `Qt6::QuickEffects` is not a public CMake component in Qt 6.7–6.8. `MultiEffect` is a QML module inside `qtdeclarative`, so the project links `Qt6::Quick` and uses `import QtQuick.Effects`; `windeployqt` copies the module.

## Setup executable

`scripts\make-setup.ps1` builds `dist\AuroraHub-Setup.exe`, the installer that matches the app. First make sure the Qt runtime is next to the built app (for example run `scripts\deploy.bat` for a Visual Studio build, or `windeployqt --release --qmldir qml build\aurora_hub.exe` for a Ninja build), then:

```powershell
pwsh -File scripts\make-setup.ps1 -BuildDir build -StubExe build\aurora_setup_stub.exe -OutDir dist
```

The script stages the app into `dist\payload\app`, zips it with `app/` as the root folder to `dist\payload\payload.zip`, checks the archive, and composes:

```
AuroraHub-Setup.exe = [ aurora_setup_stub.exe ][ payload.zip ][ "AURHSET1" ][ uint64 LE zip size ]
```

`-StageOnly` only stages the payload folder. `-SkipZipTest` skips the zip content check.

When `AuroraHub-Setup.exe` runs, the stub reads the appended zip, extracts it to a temporary folder, and starts `aurora_hub.exe --setup --payload "<tmp>\app"`, forwarding its own arguments. The installer UI (`qml/Installer.qml`, same glass style) shows Install location (default `%LOCALAPPDATA%\Programs\Aurora Hub`), an optional desktop shortcut (a Start menu shortcut is always added), an optional "Start Aurora Hub after setup" switch, a settings choice (Keep my settings or Clear settings for an update), a progress step that counts smoothly and a done step. The setup window background animates its topography.

The same installer UI can be opened directly from a build or an extracted payload:

```powershell
build\aurora_hub.exe --setup --payload build
```

Silent install (no window, for scripts):

```powershell
dist\AuroraHub-Setup.exe --silent --dir C:\path\to\target --no-launch --no-shortcuts
```

`--silent` copies the payload, adds shortcuts unless `--no-shortcuts` is given, keeps saved settings unless `--clear-settings` is given, and exits with code 0 on success. `--no-launch` skips starting the app afterwards.

## Deploy

`scripts\deploy.bat` runs `windeployqt --release --qmldir qml` on `build\Release\aurora_hub.exe`:

```bat
scripts\deploy.bat
```

If `windeployqt` is not on `PATH`, set `QTDIR` to your Qt kit first. For a Ninja build, run the equivalent manually on `build\aurora_hub.exe`:

```bat
%QTDIR%\bin\windeployqt.exe --release --qmldir qml build\aurora_hub.exe
```

Ship the whole app folder. It contains `aurora_hub.exe` and the Qt DLLs and plugins.

## Repository layout

```
CMakeLists.txt            CMake 3.24+ project, aurora_hub, qt_add_qml_module, qt_add_shaders, aurora_setup_stub
PRODUCT.md                Product brief
DESIGN.md                 Design system and visual rules
README.md                 This file
app.rc.in                 Windows icon resource for aurora_hub.exe
scripts/deploy.bat        windeployqt deployment helper
scripts/fetch-fonts.ps1   Downloads Inter 4.1 TTF files into assets/fonts
scripts/make-setup.ps1    Stages the payload and builds dist/AuroraHub-Setup.exe
src/
  main.cpp                App setup, fonts, window chrome, setup/silent modes, capture hook
  appcontroller.h/.cpp    JSON config + window controls exposed to QML as "App"
  installercontroller.h/.cpp  Installer backend exposed to QML as "Setup"
  updater.h/.cpp          GitHub release check, download and silent install exposed to QML as "Updater"
  macroengine.h/.cpp      Global Win32 keyboard/mouse hook, macro state machine and SendInput, exposed to QML as "Macros"
  setup/stub.cpp          Win32 setup launcher (aurora_setup_stub.exe)
  win32window.h/.cpp      DWM dark mode, rounded corners + region, frame margins
qml/
  Main.qml                Window frame, state, persistence, Hub layout, sheets, shortcuts
  Theme.qml               Singleton: neutral colors, weights, font family, Light sweeps switch, motion speed, Glass frost
  IconData.js             Lucide icon geometry (24x24, stroke only)
  MacroData.js            Tabs, rows, keys, tune extras, search index
  KeybindsData.js         Fortnite keybind groups, empty defaults, key-name helpers and side-mouse capture
  KeyLayout.js            Keyboard geometry for 60%, 75% and 100% layouts
  Glyph.qml               Vector icon drawn with QtQuick.Shapes (crisp curve renderer + 4x samples)
  Backdrop.qml            Animated backdrop host (uniform bindings)
  shaders/aurora.frag     Tame, Wild, Fade, Waves and Plain grounds; neutral lines, clean round cursor light pool
  shaders/glass.frag      Liquid glass body, light/dark patches, rim, gloss, sword sweep
  GlassPanel.qml          Frosted glass surface: blur, liquid fill, patches, sweep, rim
  ToggleSwitch.qml        Pill switch (no springs, no hairlines)
  PillButton.qml          Primary / secondary glass button
  TopBar.qml              Frosted glass shelf: brand chip, tab pills, search, window controls
  BrandMenu.qml           Overview, Settings, Check for updates, Quit
  UpdateBanner.qml        Red bottom-right update notice with Download now and Later
  CaptureOverlay.qml      Key capture overlay for key slots and macro key chips (keys, wheel and M4/M5 side buttons)
  MacroRow.qml            One frosted macro row (icon, title, description, key, switch)
  MacroListPage.qml       Editing, Building, Movement, Utility list pages
  AimRadar.qml            Canvas radar with flick particles and sweep
  AimPage.qml             Aim tab: radar card, status, actions, rows, curve links
  KeysPage.qml            Keyforge tab: 3D colored keyboard with key inspector, mouse strip, and Fortnite keybinds list
  OverviewBoard.qml       Overview board: active modules ring, tab tiles, Aim card, dock
  ColorPicker.qml         Custom topography colour picker
  BackgroundPreview.qml   Live preview thumbnails for Tame, Wild, Fade, Waves and Plain
  TuneSlider.qml          Dial slider with animated value readout
  MiniSlider.qml          Small settings dial slider with animated value
  TuneSheet.qml           Per-macro tune sheet (Drag edit and Pickup controls, timeline, key chooser, timing, tiles, extras, Movement Speed)
  SettingsSheet.qml       Settings sheet (background, glass, cursor light, motion, Glass frost)
  Installer.qml           Installer window: welcome, copying, done
  Toast.qml               Small confirmation pill
assets/
  fonts/                  Inter TTF files (fetched with scripts/fetch-fonts.ps1)
  icons/                  App icon (app.svg, app.ico, app-256/64/32.png)
shots-windows/            Windows screenshots captured by the workflow
.github/workflows/
  windows-screenshots.yml GitHub Actions: build on Windows, capture UI screenshots, build the setup exe
```

## What is in the interface

- **Top shelf** — frosted glass bar with the app icon and brand chip (`Aurora Hub` with menu), tab pills with an animated active pill (Editing, Building, Movement, Utility, Aim) plus Keybinds, search lens that expands into a glass search field with live results, minimize and close.
- **Hub layout** — one layout only: tabs at the top, one column of frosted macro rows. Aim and Keybinds each replace the list with a focused layout. Pages stay loaded so tab switches only fade the new page.
- **Editing, Building, Movement, Utility** — the macro rows, descriptions, keys and switches. All modules start off and every macro key starts unset. Drag edit and Pickup run on the 1.1.0 macro engine; the other rows keep their rows and tune controls. Click a row to open its tune sheet; flip the switch to change the count.
- **Aim** — radar card, "No reliable pattern in 317 flicks. Your aim looks even.", Add a round, Compare with and without, Dynamic sensitivity and Keep learning rows, Copy curve / Paste curve / Start over, and the two captions.
- **Keyforge** — two views, picked at the top: **Keyforge** is a 3D tilted colored keyboard deck (graphite and indigo with lavender keycaps, mint macro keys, lavender Fortnite keys and gold both-binds) with a 60%, 75% or 100% layout switch and a mouse strip (LMB, RMB, MMB, M4, M5, Wheel Up, Wheel Down). Click a key to open the key inspector, which shows the macro and Fortnite binds on that key and lets you record, change or remove them. **Fortnite binds** is the frosted list the macros use, grouped as Building, Editing, Movement and Weapons. Each bind has two slots. Click a slot and press a key, mouse button (including M4 and M5 side buttons) or wheel step to bind it; the X on the row clears both slots. Everything starts unbound.
- **Overview** — a board with an Active modules ring and Run macros, tab tiles for Editing, Building, Movement, Utility, an Aim card with mini radar and Calibrate / Compare, and a dock with brand, status, search and board toggle.
- **Drag edit macro** — uses your Fortnite keybinds: Building Edit, Select Building Edit, and the Shotgun, Pickaxe and Sprint binds when an edit style is on. Nothing is bound at first; set the activation and toggle keys from the row, the Tune sheet or the Keyforge key inspector. Hold the activation key and the macro taps the edit key, waits the Delay (0–100 ms), then holds the select edit key until you let go. **Edit styles** adds three boxes (Shotgun, Pickaxe, Sprint) and an **Equip before / after** choice with its own Style delay (0–100 ms). When styles equip **after**, the timeline sends the edit key, Delay, select edit hold, Style delay, then the style keys. Click a bound key chip in the Timeline to open an animated key chooser when that Fortnite bind has two keys set; if only one key is set, the macro uses it with no menu. The chooser has no remove button; change or clear keys in Fortnite binds or Keyforge.
- **Pickup macro** — spams your Fortnite Interact key. Choose Hold (default) or Toggle, set the activation and toggle keys, click the Interact chip to choose between its two binds, and set Delay between presses (0–100 ms; 0 spams with no gap). The Timeline shows the repeating interact key.
- **Tune sheet** — Drag edit and Pickup show their own controls as above; other modules keep Select tiles, Wait between presses, How long, Extras (Reset tiles first, Equip pickaxe, Shoot after), live total in ms, and Movement Speed (50–200 %). Sliders are dial controls with a knob, tick marks and a smoothly counted value. Clicking inside the sheet never closes it; only the left scrim (and the back button) closes it.
- **Settings** — five backgrounds with live previews (Tame, Wild, Fade, Waves, Plain), Topography colour (Silver, White, Mint, Sand, Rose, Amber or Custom, warm hues only), Light sweeps switch, Cursor light switch, Cursor strength, Motion speed and **Glass frost** (0–100 %, 65 % by default). Glass frost applies the same frosted blur to every surface above the backdrop: top shelf, tabs, rows, sheets, popups and the Fortnite keybind list.
- **Automatic updates** — the app checks GitHub after start and every 6 hours. When a newer release with an Aurora Hub setup package exists, a red card appears in the bottom-right corner: **Update detected**, **Download now** or **Later**. Download now saves the package, runs the setup silently in the current install folder and restarts the app. The brand menu also has Check for updates.
- **Installer** — matching glass window with Install location, shortcut and launch options, the Keep my settings / Clear settings choice, an animated progress step and a done step.
- **Persistence** — background, topography colour, cursor light, light sweeps, motion speed, Glass frost, per-row Tune speeds, switches, running state, current tab, window size, keyboard layout, Fortnite keybinds and macro settings (activation keys, toggle keys, delays, edit styles) are saved to `config.json` in `QStandardPaths::AppDataLocation` (`%APPDATA%\Aurora Labs\Aurora Hub\config.json`).

### Shortcuts

| Key | Action |
| --- | --- |
| `F8` | Toggle "Running" / "Paused" (works in the game too) |
| `F12` | Stop all (sets Paused; works in the game too) |
| `Ctrl+K` | Open search |
| `Esc` | Close the open sheet, search, overview, key inspector or capture overlay |

## Screenshots

Screenshots from the Windows CI run for version 1.2.0 are in [`screenshots/aurora-hub-1.2.0/`](screenshots/aurora-hub-1.2.0/) with the capture log [`run.log`](screenshots/aurora-hub-1.2.0/run.log). The release [`aurora-hub-v1.2.0-screenshots-2027-01-02-0022`](https://github.com/testmann677-droid/aurora-hub/releases/tag/aurora-hub-v1.2.0-screenshots-2027-01-02-0022) also carries `aurora-hub-screenshots-windows.zip`.

## Background and glass shaders

Two GLSL fragment shaders are compiled to `.qsb` by `qt_add_shaders` and loaded from `qrc:/shaders/`.

`qml/shaders/aurora.frag` draws the grounds, the pointer light, vignette, grain and the rounded window card:

- **Tame** (default) — soft, quiet contour lines that drift slowly on a dark charcoal field; elevation shading stays subtle so text stays readable.
- **Wild** — the older, busier topography: denser, brighter contours.
- **Fade** — black, dark grey, lighter dark grey and grey patches that slowly drift and blend.
- **Waves** — flowing ridges from black to light grey that slowly move.
- **Plain** — near-black ground with a soft vertical falloff.
- **Cursor light** — the pointer only lights the ground: a soft pool lifts the ground brightness and makes the contour lines near it glow. The topography does not bend, swirl or ripple. The topography colour tints the lines and the light. Both can be switched in Settings.
- **Motion speed** — Settings → Appearance has a Motion speed slider (0.25× to 3×) that sets how fast the background drifts.

`qml/shaders/glass.frag` draws the liquid glass for `GlassPanel`: a four-band fill, three slowly drifting patches (one lighter, two darker), a 1 px edge rim, a top gloss and a diagonal sword-like light sweep with a narrow bright core. The **Light sweeps** switch in Settings turns the sweep on or off for all panels.

## Notes for review and development

- `App` (C++ `AppController`) exposes `loadConfig()`, `saveConfig(map)`, `minimizeWindow()`, `closeWindow()`, `startSystemMove()`, `startSystemResize()`, `quit()`, `configPath` and `version` to QML.
- `Updater` (C++ `Updater`) exposes `currentVersion`, `latestVersion`, `available`, `status`, `progress`, `message`, `releaseUrl`, `checkForUpdates()`, `downloadAndInstall()`, `dismiss()` and the QA helper `showPreview(version)`. It reads `https://api.github.com/repos/<owner>/<repo>/releases/latest` from `testmann677-droid/AuroraHub` then `testmann677-droid/aurora-hub` (override with the `AURORA_UPDATE_REPO` environment variable), accepts only releases with an `AuroraHub-Setup` / `aurora-hub-setup` asset, and runs the installer with `--silent --dir <app dir>`. On Windows the installer replaces the app after the old process exits; on other platforms it reports that automatic install is Windows-only.
- `Macros` (C++ `MacroEngine`) exposes `apply(config)` and `stopAll()`. It owns the global low-level keyboard and mouse hooks, ignores injected input, suppresses the macro activation and toggle keys, and sends keys with `SendInput`; `M4` and `M5` side buttons, mouse buttons and wheel steps are supported for both binds and macro keys. On other platforms it is a no-op so the QML can be reviewed on Linux.
- `Setup` (C++ `InstallerController`) exposes `payloadDir`, `defaultTargetDir()`, `payloadBytes`, `windows`, `busy`, `hasExistingConfig()`, `humanBytes()`, `dirIsWritable()`, `freeBytes()`, `install()` (with a keep-settings flag), `clearSettings()`, `cancel()`, `launchApp()`, `openFolder()`, `quitApp()` and `runSilent()`. On Windows it creates shortcuts through `IShellLink` (`ole32`, `shell32`).
- `src/win32window.cpp` uses `DwmSetWindowAttribute` for dark mode (20) and rounded corner preference (33), `DwmExtendFrameIntoClientArea`, and — because DWM does not round per-pixel-alpha windows — `SetWindowRgn(CreateRoundRectRgn)` with radius `16 × dpr` (removed when maximized). The window has no outer margin or drop shadow: the app floats alone with slight rounded edges. Guarded by `#ifdef Q_OS_WIN`; other platforms get a no-op, so the QML can be built for UI review on Linux.
- Review helpers read two environment variables: `AURORA_QA_MODE` puts the interface into a named state (for example `tab:aim`, `tab:keys`, `overview`, `settings`, `settings-color`, `about`, `tune:editing:dragEdit`, `tune:movement:clickSprint`, `tune-picker`, `tune-after`, `keyforge-demo`, `fortnite`, `update`, `frost:tab:editing`, `search:reset`, `bgwild`, `bgtame`, `bgfade`, `bgplain`, `running:editing`, `light:0.30:0.34:1.0:0.75`, `nosheen:<state>`), and `AURORA_SHOT=<png>` with `AURORA_SHOT_DELAY=<ms>` grabs the window and exits. `--setup --payload <dir>` switches to the installer window, which accepts the same variables with `installer`, `installer:progress:0.64` and `installer:done`. QA runs start from defaults and never read or write `config.json`.
