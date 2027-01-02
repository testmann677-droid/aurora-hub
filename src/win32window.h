#pragma once

#include <QWindow>

// Raw Win32 window chrome for the frameless QML window.
// - DWM dark-mode hint and corner-preference hint (Windows 11).
// - System backdrop (Acrylic) only on Windows 11 22H2+ (build 22621+).
// - A real rounded window region (SetWindowRgn) on Windows 10 and 11: DWM cannot
//   round per-pixel-alpha windows, so the HWND itself is shaped to match the QML
//   card. The region is dropped while the window is maximized.
class Win32Window final
{
public:
    static void applyBackdrop(QWindow *window);
};
