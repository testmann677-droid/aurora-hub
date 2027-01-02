# Aurora Hub 1.2 — Product Brief

## What it is

Aurora Hub 1.2 is a Windows 10/11 desktop macro menu built with C++20 and Qt 6 (Qt Quick / QML, Basic style). **Hub** is the only mode; **Client mode is removed**. The Hub layout has tab pills for Editing, Building, Movement, Utility, Aim and Keybinds. The whole interface is strictly black, grey and white with Inter typography. The Aim tab is blank. The old glossy white/grey/black infinity icon is restored.

Every macro row is real and runs on the event-driven macro engine. A global Win32 keyboard and mouse hook watches activation and toggle keys, and `SendInput` sends the keys from the Fortnite binds while Aurora Hub is in the background. F8 starts or pauses macros and F12 stops them. The app ships with every macro off and every macro key, Fortnite bind and side mouse bind unset. It installs through `AuroraHub-Setup.exe` and updates in place from a GitHub release.

## Who it is for

Players who want their macro tools in one quiet desktop app: the Editing, Building, Movement and Utility macros, an empty Aim tab, a clear view of which macro is on, which key triggers it, and a simple way to bind Fortnite keys, tune delays and build custom combos. They also want a real installer, a crisp icon, native rounded Windows corners and an app that updates itself.

## The experience

1. **Land on Editing.** A glass shelf holds the restored app icon, brand menu, tab pills, search and window controls. Below it, one neutral glass card per macro with an icon, name, one-line description, key badge and switch. Everything starts off and unbound, so the header reads "All off".
2. **Bind keys in Keybinds.** The page title reads **Keyboard** or **Fortnite binds** in clean large type, with a view switch on the right. Keyboard view is a clean flat top-down board with 60 %, 75 % and 100 % layouts. Bound keys highlight in neutral white/grey, macro keys are outlined, and clicking a key opens the key inspector to see, record, change or remove its Fortnite binds and macro keys. Fortnite binds view lists two slots per bind in neutral rows with neutral chips and no coloured marker bars; Shoot and Rotate Building are included. Keys, wheel steps and M4/M5 side mouse buttons can be recorded. The app ships with every bind and macro key empty.
3. **Move between tabs.** The active pill moves to the new tab and the page fades in. Aim is blank. Utility shows macro rows plus custom combo sub-tabs with a **+** tab.
4. **Tune each macro.** Clicking a row opens the tune sheet: toggle key, activation key where applicable, a timeline at the top, and all delays as 0–100 ms sliders with smoothly rolling numbers. Clicking a timeline bind chip opens a smooth animated slot chooser popup. All edges are black/grey/white; toggle, activation and combo keys are recordable.
5. **Editing macros.** Drag edit holds Select Building Edit and can equip one exclusive style (Shotgun, Pickaxe or Sprint) before or after the edit with its own delay. Single edit taps Building Edit then Select Building Edit once with a delay. Rapid edit repeats that chain while held with an extra chain delay. Simple edit spams Building Edit with one delay.
6. **Building macros.** Instant build is toggle-only and holds Place Building while on; it prefers a keyboard bind and warns "Please add a secondary place building keybind that isn't a mouse button." when only mouse buttons are set. Prefire taps Shoot, waits the delay, taps Wall and taps Place Building. Wall retake arms on activation, holds Place Building while Shoot is held, then on Shoot release taps Wall and releases Place Building with no delays.
7. **Movement macros.** Click sprint is toggle-only and taps Sprint after Shoot with a delay. Zenn mantle offers Stair and Wall/Floor modes: Stair taps Stair, Rotate Building once, holds Place Building and spams Jump; Wall/Floor holds Place Building, loops Wall/Floor with one delay and spams Jump in parallel with a second delay, shown as two timelines. Crouch peek is toggle-only, taps Crouch before Shoot and sends Shoot after the delay. Anti aim uses activation to toggle Crouch spam on/off while enabled; the macro toggle still disables it.
8. **Utility macros.** Weapon pullout is toggle-only and equips one exclusive choice of Shotgun, Pickaxe or Sprint before or after Building Edit with a delay. Fast heal taps Util, waits the delay, then taps Shoot. Pickup spams Interact in Hold or Toggle mode. Own combo adds multiple custom combos as sub-tabs in Utility with **+**; each can be named, recorded as a key sequence, given per-key delays (0–100 ms), recorded again, renamed and deleted.
9. **Shape the ground and glass.** Settings offers five neutral backgrounds (Tame, Wild, Fade, Waves, Plain), neutral topography greys, Light sweeps, Cursor light, Cursor strength, Motion speed (0.25× to 3×) and Glass frost (0–100 %). At 0 % all glass surfaces — tabs, settings and everything else — are fully transparent with no blur, fill, rim or shadow. Moving the pointer only lights the ground; it never bends or ripples.
10. **Find anything.** The search lens opens a neutral glass field that narrows to matching macros, tabs, combos and settings, with Enter to open the first match.
11. **Update and install it like a real app.** The app checks GitHub for a newer release and shows a neutral notice in the bottom-right corner: Update detected, Download now or Later. Download now installs the new build in place and restarts. `AuroraHub-Setup.exe` opens a matching installer: choose the folder, pick shortcuts, watch the progress bar, then launch Aurora Hub.

## Product rules

- The macro menu comes first. Shell elements never crowd the rows.
- Strictly monochrome: black, grey and white only, everywhere in the app, including key chips, sliders, keyboards, settings and the update notice. No accent hues, no purple set keys, no coloured group bars. Inter is used for every label and key chip.
- One glass language for Hub and the installer. Every box above the backdrop follows Glass frost; at 0 % all surfaces become fully transparent. Animations are short and flat, never bouncy.
- Every change is saved automatically. There is no Save button and no sign-in.
- Hub mode only. Client mode is removed and not part of the app.
- Clean start. Every macro is off and every macro key, Fortnite bind and side mouse bind is unset until the user sets it.
- Aim stays blank. No radar, no aim rows, no hidden aim options.
- No admin rights needed. The installer copies into the user's profile and adds shortcuts for that account.
- Performance matters: the engine is event-driven, not polling, and Windows CI checks the app's RAM/CPU footprint and runs an automated key/macro self-test.

## Scope

In scope: Editing, Building, Movement, Utility and blank Aim tabs; Keybinds with clean flat 60/75/100 keyboards, key inspector and neutral Fortnite binds with two slots, Shoot and Rotate Building; all macros described above on the event-driven global-hook engine; F8/F12; Own combos as Utility sub-tabs with sequence recording and delays; tick-ruler sliders with smooth rolling numbers; single-selection edit styles; tune sheet timeline and animated slot chooser; Overview board; Settings with neutral backgrounds/glass/frost; search; window controls; config persistence; restored infinity icon; native rounded corners; automatic updates; and the installer/setup exe.

Out of scope: Client mode, game integration, accounts, anything requiring a login, coloured UI accents, aim assistance features.

## Success check

Someone can open Aurora Hub 1.2, land on Editing with all macros off, bind keys, mouse buttons and wheel steps in Keybinds, tune every macro with 0–100 ms sliders and animated timeline chip selection, create and edit multiple Own combos in the Utility sub-tabs, use the blank Aim tab, make the ground neutral and Glass frost fully transparent at 0 %, update in place from the neutral notice, and install through a setup program that looks and feels like the app itself — all in black, grey and white.
