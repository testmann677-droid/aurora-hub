#include "win32window.h"

#include <QDebug>

#ifdef Q_OS_WIN
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#include <dwmapi.h>

// Attribute ids from dwmapi.h (declared numerically so the project builds with
// older Windows SDKs as well as the current one).
static constexpr DWORD kDwmwaUseImmersiveDarkMode = 20;
static constexpr DWORD kDwmwaWindowCornerPreference = 33;
static constexpr DWORD kDwmwaSystemBackdropType = 38;

static constexpr DWORD kDwmwcpRound = 2;             // DWMWCP_ROUND
static constexpr DWORD kDwmwcpDoNotRound = 1;        // DWMWCP_DONOTROUND
static constexpr DWORD kDwmsbtTransientWindow = 3;   // DWMSBT_TRANSIENTWINDOW (Acrylic)
#endif

void Win32Window::applyBackdrop(QWindow *window)
{
#ifdef Q_OS_WIN
    if (!window)
        return;

    const HWND hwnd = reinterpret_cast<HWND>(window->winId());
    if (!hwnd)
        return;

    // Dark title bar treatment (also helps popups and native menus blend in).
    const BOOL darkMode = TRUE;
    if (FAILED(DwmSetWindowAttribute(hwnd, kDwmwaUseImmersiveDarkMode, &darkMode, sizeof(darkMode))))
        qDebug() << "Aurora Hub: DwmSetWindowAttribute(dark mode) not supported on this Windows build";

    // Windows 11 rounded corners. On Windows 10 this call is ignored; the QML card
    // already draws its own rounded ground with a shader alpha mask.
    const DWORD cornerPreference = kDwmwcpRound;
    DwmSetWindowAttribute(hwnd, kDwmwaWindowCornerPreference, &cornerPreference, sizeof(cornerPreference));

    // Windows 11 22H2+ Acrylic backdrop, behind the custom QML ground (best effort).
    const DWORD backdropType = kDwmsbtTransientWindow;
    DwmSetWindowAttribute(hwnd, kDwmwaSystemBackdropType, &backdropType, sizeof(backdropType));

    // Ask DWM to extend the frame so the rounded system corners clip the surface.
    MARGINS margins{0, 0, 0, 0};
    DwmExtendFrameIntoClientArea(hwnd, &margins);
#else
    Q_UNUSED(window);
#endif
}
