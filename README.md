# Aurora Hub 1.2

**Aurora Hub 1.2** is a desktop macro menu for Windows 10/11, built with C++20 and Qt 6.7+ (Qt Quick / QML, Basic style; Windows CI builds with Qt 6.8.3). It has one **Hub** layout: **Client mode is removed**. The top pills open **Editing, Building, Movement, Utility, Aim and Keybinds**. The Aim tab is intentionally blank. Every surface uses **strictly black, grey and white** with Inter typography; there is no colour outside the neutral palette.

All macro rows are backed by an event-driven Win32 macro engine. A global low-level keyboard and mouse hook watches activation and toggle keys while Aurora Hub is in the background, and `SendInput` sends the keys from your Fortnite binds. `F8` starts or pauses macros and `F12` stops them. Every surface above the backdrop shares the **Glass frost** setting; at 0 % all tabs, settings and other glass surfaces are fully transparent (no blur, fill, rim or shadow). The Keybinds tab has a clean flat keyboard view in 60 %, 75 % and 100 % layouts and a **Fortnite binds** view with two slots per bind. The app starts with every macro off and every bind and key unbound. The auto updater checks GitHub after start and every 6 hours; a neutral notice in the bottom-right offers **Download now** or **Later**.

## Requirements

| Item | Version |
| --- | --- |
| OS | Windows 10 21H2+ or Windows 11 (x64) |
| Compiler | Visual Studio 2022, MSVC v143, C++20 (`/std:c++20` is set by CMake) |
| CMake | 3.24 or newer |
| Qt | 6.7 or newer, MSVC 2022 x64 kit |

Qt modules used: Core, Gui, Qml, Quick, QuickControls2 (Basic style), QuickEffects through the QML module `QtQuick.Effects` (ships with Qt Quick), Network (update check and download), and ShaderTools (build-time only, compiles the two shaders). Win32 libraries: `user32` (global hooks and `SendInput`), `gdi32`, `dwmapi`, `ole32`, `shell32`.

Not used: Electron, Tauri, WebView2, ImGui, egui, WPF, WinUI, Avalonia, Slint, Qt Widgets, Qt 5, qmake.

## Build on Windows

The GitHub workflow builds with CMake, Ninja and the MSVC developer environment. From an x64 Native Tools / Developer PowerShell for VS 2022:

```powershell
pwsh -File scripts\fetch-fonts.ps1
python -m pip install pillow            # only needed to regenerate app icons
python scripts\gen-icons.py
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

When `AuroraHub-Setup.exe` runs, the stub reads the appended zip, extracts it to a temporary folder, and starts `aurora_hub.exe --setup --payload "<tmp>\app"`, forwarding its own arguments. The installer UI (`qml/Installer.qml`, same neutral glass style) shows Install location (default `%LOCALAPPDATA%\Programs\Aurora Hub`), an optional desktop shortcut (a Start menu shortcut is always added), an optional "Start Aurora Hub after setup" switch, a settings choice (Keep my settings or Clear settings for an update), a progress step that counts smoothly and a done step.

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
scripts/gen-icons.py      Generates app-64.png, app-32.png and app.ico from app-256.png
scripts/make-setup.ps1    Stages the payload and builds dist/AuroraHub-Setup.exe
src/
  main.cpp                App setup, fonts, window chrome, setup/silent modes, capture hook
  appcontroller.h/.cpp    JSON config + window controls exposed to QML as "App"
  installercontroller.h/.cpp  Installer backend exposed to QML as "Setup"
  updater.h/.cpp          GitHub release check, download and silent install exposed to QML as "Updater"
  macroengine.h/.cpp      Event-driven macro engine: global Win32 hooks, macro state, SendInput, test hooks
  macros_selftest.h/.cpp  Automated Windows macro self-test (--macro-selftest)
  setup/stub.cpp          Win32 setup launcher (aurora_setup_stub.exe)
  win32window.h/.cpp      DWM dark mode, rounded corners + region, frame margins
qml/
  Main.qml                Window frame, state, persistence, Hub layout, sheets, shortcuts, QA states
  Theme.qml               Singleton: neutral colors, weights, Inter, frost, sweeps, motion speed
  IconData.js             Lucide icon geometry (24x24, stroke only)
  MacroData.js            Tabs, rows, combo entry, search index
  KeybindsData.js         Fortnite keybind groups (incl. Shoot and Rotate Building), empty defaults, key helpers
  KeyLayout.js            Clean flat key layouts for 60%, 75% and 100%
  Glyph.qml               Vector icon drawn with QtQuick.Shapes
  Backdrop.qml            Animated backdrop host (uniform bindings)
  shaders/aurora.frag     Tame, Wild, Fade, Waves and Plain grounds; neutral lines, pointer light pool
  shaders/glass.frag      Neutral glass body, patches, rim, gloss, sweep
  GlassPanel.qml          Glass surface; fully transparent at frost 0, frosted above 0
  ToggleSwitch.qml        Pill switch
  PillButton.qml          Primary / secondary glass button
  TopBar.qml              Glass shelf: brand chip, tab pills, search, window controls
  BrandMenu.qml           Overview, Settings, Check for updates, Quit
  UpdateBanner.qml        Neutral bottom-right update notice with Download now and Later
  CaptureOverlay.qml      Key capture overlay and multi-key sequence recorder for Own combos
  MacroRow.qml            One glass macro row (icon, title, description, key badge, switch)
  MacroListPage.qml       Editing, Building, Movement, Utility pages; Utility has combo sub-tabs and +
  AimPage.qml             Blank Aim tab
  KeysPage.qml            Keybinds: Keyboard and Fortnite binds views, clean keyboard vs. list, key inspector
  OverviewBoard.qml       Overview board: active modules ring, four tab tiles, dock
  ColorPicker.qml         Neutral grey brightness pad and neutral swatches
  BackgroundPreview.qml   Live preview thumbnails for Tame, Wild, Fade, Waves and Plain
  TuneSlider.qml          Tick-ruler slider with smooth rolling number readout
  MiniSlider.qml          Small settings track slider
  TuneSheet.qml           Per-macro tune sheet: keys, timeline, slot chooser, delays, styles, combos
  SettingsSheet.qml       Settings sheet (background, glass, cursor light, motion, Glass frost)
  Installer.qml           Installer window: welcome, copying, done
  Toast.qml               Small confirmation pill
assets/
  fonts/                  Inter TTF files (fetched with scripts/fetch-fonts.ps1)
  icons/                  Restored glossy white/grey/black infinity icon (app.svg, app.ico, app-256/64/32.png)
.github/workflows/
  windows-screenshots.yml GitHub Actions: build on Windows, macro self-test, memory check, screenshots, setup exe
```

## What is in the interface

- **Top shelf** — glass bar with the restored app icon and brand chip (`Aurora Hub` with menu), tab pills (Editing, Building, Movement, Utility, Aim, Keybinds), search, minimize and close.
- **Macro rows** — each row has an icon, name, short description, activation key badge where applicable, and a switch. Click a row to open its tune sheet. Every macro starts off and unbound.
- **Keybinds** — the header reads **Keyboard** or **Fortnite binds** in clean large type. The right-side view pill switches between them with comfortable top spacing. **Keyboard** shows a clean flat top-down board with 60 %, 75 % and 100 % layout choices; bound keys are highlighted in neutral white/grey and macro keys are outlined. Clicking a key opens the smooth key inspector, listing the Fortnite binds and macro activation/toggle keys on that key with capture and clear controls. **Fortnite binds** groups Building, Editing, Movement and Weapons in neutral rows with no coloured marker lines and neutral key chips. Each bind has two slots; click a slot and press a key, mouse button (including M4 and M5) or wheel step to bind it, or click X to clear. Binds include **Shoot** and **Rotate Building**.
- **Editing macros**
  - **Drag edit** — hold the activation key. It can equip one exclusive style (Shotgun, Pickaxe or Sprint) before or after the edit, with its own delay. Before: style tap, style delay, Building Edit, Delay, hold Select Building Edit until release. After: Building Edit, Delay, hold Select Building Edit, then on release wait style delay and tap the style. A second press of the style choice clears it.
  - **Single edit** — each activation press taps Building Edit, waits Delay, then taps Select Building Edit once.
  - **Rapid edit** — repeats the single-edit chain while the activation key is held, with a second delay after each chain.
  - **Simple edit** — spams Building Edit while the activation key is held, with one delay between presses.
- **Building macros**
  - **Instant build** — toggle only. While enabled and running it holds Place Building. It prefers a keyboard slot; if Place Building is only a mouse button, the tune sheet shows: "Please add a secondary place building keybind that isn't a mouse button." Adding a keyboard bind makes it the default.
  - **Prefire** — activation press taps Shoot, waits Delay, taps Wall, then taps Place Building once.
  - **Wall retake** — activation arms it. On Shoot held/pressed it holds Place Building while Shoot passes through; when Shoot is released it taps Wall and releases Place Building. No delays.
- **Movement macros**
  - **Click sprint** — toggle only. After a Shoot press it taps Sprint after Delay.
  - **Zenn mantle** — two modes. **Stair**: activation starts tapping Stair, tapping Rotate Building once, holding Place Building and spamming Jump; press activation again to stop. **Wall / Floor**: activation holds Place Building, loops Wall/Floor with the Wall / Floor delay, and spams Jump in parallel with the Spacebar delay. Two timelines and two delays are shown.
  - **Crouch peek** — toggle only. On Shoot press it taps Crouch, waits Delay, then holds Shoot down until you release it. Both Shoot events are suppressed and re-sent after Crouch.
  - **Anti aim** — activation toggles Crouch spam on/off while the macro is enabled and running; the macro switch or toggle key still disables it. Delay between crouches.
- **Utility macros**
  - **Weapon pullout** — toggle only. On Building Edit press it equips one exclusive choice of Shotgun, Pickaxe or Sprint, before or after the edit, with Delay between the two. Clicking the active choice clears it.
  - **Fast heal** — activation press taps Util, waits Delay, then taps Shoot.
  - **Pickup** — spams Interact with Delay while the activation key is held (Hold) or after activation press (Toggle).
  - **Own combo** — multiple custom combos live as **sub-tabs in the Utility tab** with a **+** tab. Each combo has a name, toggle key, activation key, its own enabled switch, a recorded sequence, and a per-key delay (0–100 ms). You can record or re-record the sequence, edit delays, rename and delete. The capture overlay records keys, mouse buttons and wheel steps in order; Enter finishes, Backspace removes the last key, Esc cancels.
- **Aim** — intentionally blank; no controls or content.
- **Tune sheet** — each macro shows its toggle key, activation key (except toggle-only macros), timeline at the top, controls and 0–100 ms sliders. Clicking a timeline bind chip opens the smooth animated in/out slot chooser popup. Delays roll smoothly with the restored tick-ruler slider. Toggle and activation keys are recordable from the sheet or the key inspector.
- **Overview** — active modules ring with Run macros, a 2×2 tile grid for Editing, Building, Movement and Utility, and a dock with brand, status, search and board toggle.
- **Settings** — five backgrounds with live previews (Tame, Wild, Fade, Waves, Plain), neutral topography swatches and a neutral grey picker, Light sweeps, Cursor light, Cursor strength, Motion speed and **Glass frost** (0–100 %, 65 % default). At 0 % all glass surfaces are fully transparent; the content stays, but blur, fill, rim and shadow are hidden.
- **Automatic updates** — the app checks GitHub after start and every 6 hours. When a newer release with a setup package exists, a neutral notice in the bottom-right offers **Download now** or **Later**. Download now installs silently into the current install folder and restarts. Check for updates is also in the brand menu.
- **Installer** — matching neutral glass window with Install location, shortcut and launch options, Keep my settings / Clear settings, a smooth progress step and a done step.
- **Persistence** — background, topography colour, cursor light, light sweeps, motion speed, Glass frost, switches, running state, current tab, window size, keyboard layout, Fortnite keybinds, macro settings (keys, delays, styles, modes) and custom combos are saved to `config.json` in `QStandardPaths::AppDataLocation` (`%APPDATA%\Aurora Labs\Aurora Hub\config.json`).

### Shortcuts

| Key | Action |
| --- | --- |
| `F8` | Toggle "Running" / "Paused" (works in the game too) |
| `F12` | Stop all (sets Paused; works in the game too) |
| `Ctrl+K` | Open search |
| `Esc` | Close the open sheet, search, overview, key inspector or capture overlay |

## Performance

The macro engine is event-driven: the worker thread blocks on a condition variable and wakes on input events or the next scheduled delay instead of polling every few milliseconds. Held keys and latched macros are released immediately on pause, disable or stop. There are no per-macro timers or polling loops. The Windows CI workflow records the app's working set and CPU usage in `shots/memory.log` alongside the automated macro self-test.

## Windows CI self-test and screenshots

The GitHub Actions workflow builds the Release app and setup stub, deploys Qt, runs:

```powershell
Start-Process -FilePath build\aurora_hub.exe -ArgumentList @('--macro-selftest', '--selftest-log', 'shots\macro-selftest.log') -Wait -PassThru
```

The self-test drives the engine in test mode (no hooks, recorded actions) through every macro and key path: toggles and F8/F12, Drag edit before/after style, Single edit, Rapid edit, Simple edit, Instant build hold/release, Prefire, Wall retake (including Shoot already held), Click sprint, Crouch peek suppression, Anti aim latch/stop, Zenn mantle Stair and Wall/Floor parallel timelines, Weapon pullout before/after, Fast heal, Pickup hold/toggle, multiple Own combos, capture mode, pause/disable release and key parsing. The log is uploaded with the screenshots.

The workflow then captures screenshots of every tab and menu state using `AURORA_QA_MODE` — all tabs, keyboard 60/75/100, key inspector, Fortnite binds, each macro's tune sheet, slot chooser, Instant build warning, Zenn modes, Own combo editor, Utility combo sub-tab, overview, settings, search, update notice, frost 0 transparency, running state, installer steps and the installed app — and measures RAM/CPU. Each Windows CI run uploads its screenshots, `macro-selftest.log`, `memory.log` and `run.log` as the `aurora-hub-screenshots-windows` artifact; the latest run is on the repository's Actions page. The refreshed captures are also kept in [`screenshots/aurora-hub-1.2.0/`](screenshots/aurora-hub-1.2.0/) with the capture log [`run.log`](screenshots/aurora-hub-1.2.0/run.log).

## Background and glass shaders

Two GLSL fragment shaders are compiled to `.qsb` by `qt_add_shaders` and loaded from `qrc:/shaders/`.

`qml/shaders/aurora.frag` draws the grounds, the pointer light, vignette, grain and the rounded window card:

- **Tame** (default) — soft, quiet contour lines that drift slowly on a dark charcoal field; elevation shading stays subtle so text stays readable.
- **Wild** — the older, busier topography: denser, brighter contours.
- **Fade** — black, dark grey, lighter dark grey and grey patches that slowly drift and blend.
- **Waves** — flowing ridges from black to light grey that slowly move.
- **Plain** — near-black ground with a soft vertical falloff.
- **Cursor light** — the pointer only lights the ground: a soft pool lifts the ground brightness and makes the contour lines near it glow. The topography does not bend, swirl or ripple. Topography colour is restricted to neutral greys/whites. Both can be switched in Settings.
- **Motion speed** — Settings has a Motion speed slider (0.25× to 3×) that sets how fast the background drifts.

`qml/shaders/glass.frag` draws the glass body for `GlassPanel` when Glass frost is above 0: a neutral fill, subtle drifting patches, a 1 px edge rim, a top gloss and a diagonal light sweep. The **Light sweeps** switch turns the sweep on or off for all panels. When **Glass frost is 0 %**, GlassPanel hides its blur capture, shader, rim and shadow completely, leaving only content over the backdrop.

## Notes for review and development

- `App` (C++ `AppController`) exposes `loadConfig()`, `saveConfig(map)`, `minimizeWindow()`, `closeWindow()`, `startSystemMove()`, `startSystemResize()`, `quit()`, `configPath` and `version` to QML.
- `Updater` (C++ `Updater`) exposes `currentVersion`, `latestVersion`, `available`, `status`, `progress`, `message`, `releaseUrl`, `checkForUpdates()`, `downloadAndInstall()`, `dismiss()` and the QA helper `showPreview(version)`. It checks `testmann677-droid/aurora-hub` releases with a setup asset, and runs the installer with `--silent --dir <app dir>`. On Windows the installer replaces the app after the old process exits; on other platforms it reports that automatic install is Windows-only.
- `Macros` (C++ `MacroEngine`) exposes `apply(config)`, `stopAll()` and `setCapturing(bool)` to QML. It owns the global low-level keyboard and mouse hooks, ignores injected input, suppresses macro activation/toggle keys, and sends keys with `SendInput`. `M4`, `M5`, mouse buttons and wheel steps are supported for binds, macro keys and combo steps. On non-Windows platforms hooks are no-ops and test mode still runs for local checks. Test-only methods (`setTestMode`, `simulateKey`, `takeTestActions`, `clearTestActions`, `macroEnabled`) let the Windows CI self-test exercise the same event path without hooks or a game.
- `Setup` (C++ `InstallerController`) exposes `payloadDir`, `defaultTargetDir()`, `payloadBytes`, `windows`, `busy`, `hasExistingConfig()`, `humanBytes()`, `dirIsWritable()`, `freeBytes()`, `install()` (with a keep-settings flag), `clearSettings()`, `cancel()`, `launchApp()`, `openFolder()`, `quitApp()` and `runSilent()`. On Windows it creates shortcuts through `IShellLink` (`ole32`, `shell32`).
- `src/win32window.cpp` uses `DwmSetWindowAttribute` for dark mode (20) and rounded corner preference (33), `DwmExtendFrameIntoClientArea`, and `SetWindowRgn(CreateRoundRectRgn)` with radius `16 × dpr`. Guarded by `#ifdef Q_OS_WIN`; other platforms get a no-op.
- Review helpers read three environment variables: `AURORA_QA_MODE` puts the interface into a named state, and `AURORA_SHOT=<png>` with `AURORA_SHOT_DELAY=<ms>` grabs the window and exits. Valid `AURORA_QA_MODE` values are `tab:<editing|building|movement|utility|aim|keys>` (Keyboard layouts are `tab:keys:60`, `tab:keys:75`, `tab:keys:100`), `keyboard-inspector`, `fortnite`, `overview`, `settings`, `settings-color`, `about`, `brand`, `update`, `tune:<tab>:<row>` (for example `tune:editing:dragEdit`, `tune:editing:singleEdit`, `tune:editing:doubleEdit`, `tune:editing:simpleEdit`, `tune:building:instantBuild`, `tune:building:prefire`, `tune:building:wallRetake`, `tune:movement:clickSprint`, `tune:movement:zennMantle`, `tune:movement:crouchPeek`, `tune:movement:antiAim`, `tune:utility:weaponPullout`, `tune:utility:fastHeal`, `tune:utility:pickup`, `tune:utility:ownCombo`), `tune-picker`, `tune-after`, `tune-instant-warn`, `tune-instant-ready`, `tune-zenn-wallfloor`, `tune-combo`, `utility-combo`, `search:<text>` (for example `search:edit`, `search:combo`), `bgwild`/`bgvivid`, `bgtame`, `bgfade`, `bgwaves`, `bgplain`, `running:<tab>`, and `light:<x>:<y>:<strength>:<energy>` (for example `light:0.30:0.34:1.0:0.75`). Any state can be prefixed with `frost:`, `frost0:` (Glass frost 100 % or 0 %) or `nosheen:`. `--setup --payload <dir>` switches to the installer window, which accepts the same variables with `installer`, `installer:progress:0.64` and `installer:done`. QA runs start from clean defaults and never read or write `config.json`.
