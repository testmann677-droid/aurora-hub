#include "win32window.h"

#include <QDebug>
#include <QEvent>
#include <QObject>
#include <QtGlobal>
#include <QVariant>

#ifdef Q_OS_WIN
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#include <dwmapi.h>

namespace {

// Attribute ids from dwmapi.h, declared numerically so the project builds with
// older Windows SDKs as well as the current one.
constexpr DWORD kDwmwaUseImmersiveDarkMode = 20;
constexpr DWORD kDwmwaWindowCornerPreference = 33;

constexpr DWORD kDwmwcpRound = 2;             // DWMWCP_ROUND (hint, Win 11 22000+)

// Must match qml/Main.qml: the transparent margin around the card and the card
// corner radius, in logical pixels.
constexpr qreal kOuterMargin = 0.0;
constexpr qreal kCardRadius = 16.0;

// Gives the HWND a real rounded outline. DWM cannot round per-pixel-alpha windows, so this is
// the only way to shape the window itself on Windows 10 and 11. Radius = outer margin + card
// radius, so the 1-bit region edge stays in the transparent margin, outside the anti-aliased
// shader corners.
void applyRoundedRegion(QWindow *window)
{
    if (!window)
        return;
    const HWND hwnd = reinterpret_cast<HWND>(window->winId());
    if (!hwnd)
        return;

    // Native windows are square when maximized; follow that.
    if (IsZoomed(hwnd)) {
        SetWindowRgn(hwnd, nullptr, TRUE);
        return;
    }

    RECT rc{};
    if (!GetWindowRect(hwnd, &rc))
        return;
    const int w = rc.right - rc.left;
    const int h = rc.bottom - rc.top;
    if (w <= 0 || h <= 0)
        return;

    // The window rect is in physical pixels; the QML radii are logical pixels.
    const qreal dpr = window->devicePixelRatio() > 0.0 ? window->devicePixelRatio() : 1.0;
    int radius = qRound((kOuterMargin + kCardRadius) * dpr);
    radius = qBound(0, radius, qMin(w, h) / 2);

    // Region coordinates are window-relative. +1 so the right/bottom pixel is included
    // (CreateRoundRectRgn excludes the right and bottom edges).
    const HRGN region = CreateRoundRectRgn(0, 0, w + 1, h + 1, radius * 2, radius * 2);
    if (!region)
        return;
    // On success the system owns the region and deletes it; only free it on failure.
    if (SetWindowRgn(hwnd, region, TRUE) == 0)
        DeleteObject(region);
}

// Re-applies the region whenever Qt shows, resizes, recreates or moves the window to a screen
// with another DPI scale. Parented to the QWindow, so it dies with the window.
class ShapeKeeper final : public QObject
{
public:
    explicit ShapeKeeper(QWindow *window)
        : QObject(window)
        , m_window(window)
    {
    }

    bool eventFilter(QObject *watched, QEvent *event) override
    {
        if (watched == m_window) {
            switch (event->type()) {
            case QEvent::Show:
            case QEvent::Resize:
            case QEvent::WinIdChange:
            case QEvent::ScreenChangeInternal:
                applyRoundedRegion(m_window);
                break;
            default:
                break;
            }
        }
        return QObject::eventFilter(watched, event);
    }

private:
    QWindow *m_window = nullptr;
};

} // namespace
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

    // Corner-preference hint. The system ignores it for per-pixel-alpha windows; the rounded
    // window region below is what actually shapes the window.
    const DWORD cornerPreference = kDwmwcpRound;
    DwmSetWindowAttribute(hwnd, kDwmwaWindowCornerPreference, &cornerPreference, sizeof(cornerPreference));

    // No system backdrop: the QML ground fills the rounded window itself, so no square
    // Acrylic frame can show behind it.

    // Reset the DWM frame extension to none; the QML backdrop shader is the ground.
    MARGINS margins{0, 0, 0, 0};
    DwmExtendFrameIntoClientArea(hwnd, &margins);

    // Shape the window (rounded region) now and keep it in sync with size / DPI changes.
    applyRoundedRegion(window);
    if (!window->property("auroraShapeKeeper").toBool()) {
        window->installEventFilter(new ShapeKeeper(window));
        window->setProperty("auroraShapeKeeper", true);
    }
#else
    Q_UNUSED(window);
#endif
}
