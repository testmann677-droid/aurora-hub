# Aurora Hub 1.0

A desktop macro-menu interface for Windows 10/11, built with C++20 and Qt 6.7+ (Qt Quick / QML, Basic style).

Aurora Hub rebuilds the Infinity 1.1 macro menu — Editing, Building, Movement, Utility, Aim and Keys — inside a dark, glassy shell with a slow topographic backdrop that lights up under the pointer. It is a **GUI build**: the screens, states and interactions are complete, but no macro is executed. Buttons that would start or change macro behavior only update the interface.

Glass effect: PrismGlass by DENZ Automation. All credits: LICENSES.txt

## Requirements

| Item | Version |
| --- | --- |
| OS | Windows 10 21H2+ or Windows 11 (x64) |
| Compiler | Visual Studio 2022, MSVC v143, C++20 (`/std:c++20` is set by CMake) |
| CMake | 3.24 or newer |
| Qt | 6.7 or newer, MSVC 2022 x64 kit |

Qt modules used: Core, Gui, Qml, Quick, QuickControls2 (Basic style), QuickEffects through the QML module `QtQuick.Effects` (ships with Qt Quick), and ShaderTools (build-time only, compiles the background shader). Win32 libraries: `user32`, `gdi32`, `dwmapi`.

Not used: Electron, Tauri, WebView2, ImGui, egui, WPF, WinUI, Avalonia, Slint, Qt Widgets, Qt 5, qmake, Python, Node.

## Build on Windows

Open a normal Command Prompt or PowerShell with CMake and MSVC 2022 available, then from the repository root:

```bat
set QTDIR=C:\Qt\6.8.1\msvc2022_64
cmake -B build -G "Visual Studio 17 2022" -A x64 -DCMAKE_PREFIX_PATH=%QTDIR%
cmake --build build --config Release
```

The short form, when `CMAKE_PREFIX_PATH` is already set, is:

```bat
cmake -B build -G "Visual Studio 17 2022" -A x64
cmake --build build --config Release
```

The executable is `build\Release\aurora_hub.exe`. `LICENSES.txt` is copied next to it by the build.

### Fonts

The four Inter TTF files (about 1.7 MB) are not stored in git. Fetch Inter 4.1 into `assets\fonts` once before building:

```powershell
pwsh -File scripts\fetch-fonts.ps1
```

The file `assets\fonts\Inter-LICENSE.txt` is in git. The GitHub workflow runs the same script.

> `Qt6::QuickEffects` is not a public CMake component in Qt 6.7–6.8. `MultiEffect` is a QML module inside `qtdeclarative`, so the project links `Qt6::Quick` and uses `import QtQuick.Effects`; `windeployqt` copies the module.

## Deploy

`scripts\deploy.bat` runs `windeployqt --release --qmldir qml` on the built executable and places the Qt runtime beside it:

```bat
scripts\deploy.bat
```

If `windeployqt` is not on `PATH`, set `QTDIR` to your Qt kit first. The equivalent manual command is:

```bat
%QTDIR%\bin\windeployqt.exe --release --qmldir qml build\Release\aurora_hub.exe
```

Ship the whole `build\Release` folder. It contains `aurora_hub.exe`, the Qt DLLs and plugins, and `LICENSES.txt`.

## Repository layout

```
CMakeLists.txt        CMake 3.24+ project, qt_add_executable, qt_add_qml_module, qt_add_shaders
LICENSES.txt          All third-party notices and full license texts
PRODUCT.md            Product brief
DESIGN.md             Design system and visual rules
README.md             This file
scripts/deploy.bat    windeployqt deployment helper
scripts/fetch-fonts.ps1  Downloads Inter 4.1 TTF files into assets/fonts
src/
  main.cpp            App setup, fonts, engine, window chrome, optional capture hook
  appcontroller.h/.cpp  JSON config + window controls exposed to QML as "App"
  win32window.h/.cpp  DWM dark mode, rounded corners, backdrop, frame margins
qml/
  Main.qml            Window frame, state, persistence, pages, sheets, shortcuts
  Theme.qml           Singleton: colors, weights, font family
  IconData.js         Lucide icon geometry (24x24, stroke only)
  MacroData.js        Tabs, rows, keys, keyboard layout, tune extras, search index
  Glyph.qml           Vector icon drawn with QtQuick.Shapes
  Backdrop.qml        Animated backdrop host (uniform bindings)
  shaders/aurora.frag Topography, fade and plain grounds; cursor light; rounded corners
  GlassPanel.qml      Glass surface: frosted backdrop blur, tint, rim, specular
  ToggleSwitch.qml    Glossy pill switch
  PillButton.qml      Primary / secondary glass button
  TopBar.qml          Brand chip, liquid tab pills, search lens + field + results
  BrandMenu.qml       Overview, Settings, About & credits, Quit
  MacroRow.qml        One macro row (icon, title, description, key, switch)
  MacroListPage.qml   Editing, Building, Movement, Utility list pages
  AimRadar.qml        Canvas radar with flick particles and sweep
  AimPage.qml         Aim tab: radar card, status, actions, rows, curve links
  KeysPage.qml        Keys tab: lit keyboard map and action chips
  OverviewBoard.qml   Five-column overview board with mini aim chart and dock
  BackgroundPreview.qml  Live preview thumbnails for the three backgrounds
  TuneSlider.qml      Tick slider control
  TuneSheet.qml       Per-macro tune sheet (timing, tiles, extras)
  SettingsSheet.qml   Appearance and About & credits sheet
  Toast.qml           Small confirmation pill
assets/
  fonts/              Inter OFL license (TTF files fetched with scripts/fetch-fonts.ps1)
  icons/Lucide-LICENSE.txt
.github/workflows/
  windows-screenshots.yml  GitHub Actions: build on Windows, capture UI screenshots, upload artifacts
```

## What is in the interface

- **Top shelf** — brand chip (`Aurora Hub` with infinity mark and menu), six tab pills with a sliding active pill, search lens that expands into a glass search field with live results, minimize and close.
- **Editing, Building, Movement, Utility** — the same rows, descriptions, keys and switches as the Infinity 1.1 macro menu. Click a row to open its tune sheet; flip the switch to change the count.
- **Aim** — radar card, "No reliable pattern in 317 flicks. Your aim looks even.", Add a round, Compare with and without, Dynamic sensitivity and Keep learning rows, Copy curve / Paste curve / Start over, and the two captions.
- **Keys** — full keyboard map with lit keys, the hint line, and 29 action chips.
- **Overview** — five-column board (Editing, Building, Movement, Utility, Aim with mini radar) and bottom dock.
- **Tune sheet** — Select tiles, Wait between presses, How long, Extras (Reset tiles first, Equip pickaxe, Shoot after), live total in ms.
- **Settings** — three backgrounds (Topography, Fade, Plain), cursor light switch, config path; About & credits page.
- **Persistence** — the current tab, switches, background, cursor light, running state and window size are saved to `config.json` in `QStandardPaths::AppDataLocation` (`%APPDATA%\Aurora Labs\Aurora Hub\config.json`).

### Shortcuts

| Key | Action |
| --- | --- |
| `F8` | Toggle "Running" / "Paused" |
| `F12` | Stop all (sets Paused) |
| `Ctrl+K` | Open search |
| `Esc` | Close the open sheet, search, or overview |

## Background shader

`qml/shaders/aurora.frag` is one GLSL 440 fragment shader compiled to `.qsb` by `qt_add_shaders` and loaded as `qrc:/shaders/aurora.frag.qsb`. It draws all three grounds, the pointer light (a soft radial pool plus a wide halo), vignette, grain and the rounded window corners:

- **Topography** — domain-warped noise contours that drift slowly on a dim charcoal field. Dimmest by default; the pointer lifts and brightens the contours below it with soft radial falloff. Toggle the pointer light, or switch background, in Settings.
- **Fade** — drifting pools of dark-grey gradient.
- **Plain** — near-black ground with a soft vertical falloff.

## Credits and licenses

Glass effect: PrismGlass by DENZ Automation. All credits: LICENSES.txt

`LICENSES.txt` (also visible under Settings → About & credits) contains the PrismGlass notice and MIT text, Dear ImGui MIT, JSON for Modern C++ MIT, Inter SIL OFL 1.1, and Lucide ISC (plus the Feather-derived MIT notice). Inter, Lucide and the PrismGlass, Dear ImGui and nlohmann/json notices are retained in the bundle.

## Notes for review and development

- `App` (C++ `AppController`) exposes `loadConfig()`, `saveConfig(map)`, `minimizeWindow()`, `closeWindow()`, `startSystemMove()`, `startSystemResize()`, `quit()`, `configPath` and `version` to QML.
- `src/win32window.cpp` uses `DwmSetWindowAttribute` for dark mode (20), rounded corners (33) and system backdrop (38), and `DwmExtendFrameIntoClientArea`, guarded by `#ifdef Q_OS_WIN`. Other platforms get a no-op, so the QML can be built for UI review on Linux.
- Review helpers read two environment variables: `AURORA_QA_MODE` puts the interface into a named state (for example `tab:aim`, `overview`, `settings`, `about`, `tune:editing:dragEdit`, `search:reset`, `bgfade`, `bgplain`, `running:editing`, `light:0.30:0.35`), and `AURORA_SHOT=<png>` with `AURORA_SHOT_DELAY=<ms>` grabs the window and exits. QA runs start from defaults and never read or write `config.json`.
