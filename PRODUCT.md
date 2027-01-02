# Aurora Hub 1.2 — Product Brief

## What it is

Aurora Hub 1.2 is a Windows 10/11 desktop macro menu built with C++20 and Qt 6 (Qt Quick / QML, Basic style). **Hub** is the only mode; **Client mode is removed**. The app has one Hub layout with tab pills for Editing, Building, Movement, Utility and Aim, plus Keybinds with the Keyforge 3D keyboard.

Drag edit and Pickup run as real macros on the **1.1.0 macro engine**. A global Win32 keyboard and mouse hook watches the activation and toggle keys, and `SendInput` sends the keys from the Fortnite keybinds while Aurora Hub is in the background. F8 starts or pauses macros and F12 stops them. The other tabs keep their macro rows, descriptions, toggle switches and tune controls. The app ships with every macro off and every macro key, Fortnite bind and side mouse bind unset. It installs through `AuroraHub-Setup.exe` and updates in place from a GitHub release.

## Who it is for

Players who want their macro tools in one quiet desktop app: the Editing, Building, Movement, Utility and Aim tabs, a clear view of which macro is on, which key triggers it, and how each step is tuned. They also want a real installer, a crisp icon, native rounded Windows corners and an app that updates itself.

## The experience

1. **Land on Editing.** A frosted glass shelf holds the app icon, brand menu, the tab pills, search and the window controls. Below it, one frosted card per macro with an icon, name, one-line description, key badge and switch. Everything starts off and unbound, so the header reads "All off".
2. **Bind keys in Keyforge.** Keybinds opens Keyforge, a tilted 3D colored deck with mint macro keys, lavender Fortnite keys and gold keys with both. Click a key to open the key inspector: see the macro and Fortnite binds on it, then record, change or remove them. The Fortnite binds view lists two slots per bind; keys, wheel steps and M4/M5 side mouse buttons can be recorded. The app ships with every bind and macro key empty.
3. **Move between tabs.** The active pill moves to the new tab and the page fades in without reloading. Aim and Keyforge each replace the list with a focused layout.
4. **Open a row to tune it.** Clicking a row opens the tune sheet from the right: "Tune · Editing / Drag edit", a timeline, dial sliders with smoothly counted numbers, Select tiles stepper and Extras chips. Drag edit and Pickup show their own controls. Timeline key chips open an animated chooser when a Fortnite bind has two keys; with one key it is used directly. When edit styles equip after the edit, the delay comes before the style keys.
5. **Run real macros.** Turn Drag edit or Pickup on and set their activation and toggle keys. With the app in the background, hold the activation key (or use Toggle mode for Pickup) and Aurora Hub sends the keys from your Fortnite keybinds. F8 starts or pauses; F12 stops all.
6. **See everything at once.** The brand menu opens Overview: an Active modules ring with Run macros, tiles for Editing, Building, Movement and Utility, an Aim card with mini radar and Calibrate / Compare, and a dock with the brand, status, search and a way back to tabs.
7. **Shape the ground and glass.** Settings offers five backgrounds — Tame (default, soft neutral contour lines), Wild, Fade, Waves and Plain — a topography colour picker with presets and Custom, a Light sweeps switch, a Cursor light switch, Cursor strength, Motion speed (0.25× to 3×) and Glass frost (0–100 %). Glass frost blurs every surface above the backdrop evenly: top shelf, tabs, rows, sheets, popups and Fortnite binds. The ground is neutral black/grey, not blue. Moving the pointer only lights the ground and the lines beneath it.
8. **Find anything.** The search lens opens a glass field that narrows to matching macros, tabs and settings, with Enter to open the first match.
9. **Update and install it like a real app.** The app checks GitHub for a newer release and shows a red card in the bottom-right corner: Update detected, Download now or Later. Download now installs the new build in place and restarts. `AuroraHub-Setup.exe` opens a matching glass installer: choose the folder, pick shortcuts, watch the progress bar, then launch Aurora Hub.

## Product rules

- The macro menu comes first. Shell elements never crowd the rows.
- Quiet by default: dark neutral charcoal glass, soft contour lines, generous spacing, a silver-white accent. No blue. No underlines or gloss hairlines under buttons; no springs or bouncy, slippery motion.
- One glass language for Hub and the installer. Every box above the backdrop is frosted with the same Glass frost setting; light sweeps stay subtle and every animation is short and flat. The app window floats alone with slight rounded edges, not in a square frame.
- Every change is saved automatically. There is no Save button and no sign-in.
- Hub mode only. Client mode is removed and not part of the app.
- Clean start. Every macro is off and every macro key, Fortnite bind and side mouse bind is unset until the user sets it.
- No admin rights needed. The installer copies into the user's profile and adds shortcuts for that account.

## Scope

In scope: the Editing, Building, Movement, Utility and Aim tabs; Keybinds with the 3D Keyforge keyboard, key inspector, mouse strip and Fortnite binds with two slots and side mouse buttons; Drag edit and Pickup macros on the 1.1.0 macro engine with global hooks, F8/F12 and SendInput; the single Hub layout; Overview board; tune sheet with dial sliders, timeline key chooser and Movement Speed; Settings (backgrounds, topography colour, light sweeps, cursor light, motion speed, Glass frost); search; window controls; config persistence; the dark neutral backdrop with hover light only; the app icon; native rounded window corners; automatic updates; and the installer/setup exe.

Out of scope: Client mode, game integration, accounts, and anything requiring a login.

## Success check

Someone can open Aurora Hub 1.2, land on Editing with all macros off, bind keys and side mouse buttons in Keyforge, run Drag edit and Pickup with their Fortnite keybinds, tune each macro, make the neutral ground and Glass frost their own, update in place from the red notice, and install it through a setup program that looks and feels like the app itself.
