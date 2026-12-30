#pragma once

#include <QWindow>

// Raw Win32 window chrome for the frameless QML window.
// Uses dwmapi: dark mode, rounded corners (Win 11) and system backdrop (Win 11 22H2+).
class Win32Window final
{
public:
    static void applyBackdrop(QWindow *window);
};
