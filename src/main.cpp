#include <QDir>
#include <QFileInfo>
#include <QFont>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QImage>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QTimer>

#include "appcontroller.h"
#include "win32window.h"

namespace {

void registerBundledFonts()
{
    const QStringList fonts = {
        QStringLiteral(":/assets/fonts/Inter-Regular.ttf"),
        QStringLiteral(":/assets/fonts/Inter-Medium.ttf"),
        QStringLiteral(":/assets/fonts/Inter-SemiBold.ttf"),
        QStringLiteral(":/assets/fonts/Inter-Bold.ttf"),
    };

    for (const QString &font : fonts) {
        const int id = QFontDatabase::addApplicationFont(font);
        if (id < 0)
            qWarning("Aurora Hub: could not register font %s", qUtf8Printable(font));
    }
}

} // namespace

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);

    QCoreApplication::setOrganizationName(QStringLiteral("Aurora Labs"));
    QCoreApplication::setOrganizationDomain(QStringLiteral("aurorahub.local"));
    QCoreApplication::setApplicationName(QStringLiteral("Aurora Hub"));
    QCoreApplication::setApplicationVersion(QStringLiteral("1.0.0"));

    // Qt Quick Controls: Basic style, restyled entirely in QML.
    QQuickStyle::setStyle(QStringLiteral("Basic"));

    registerBundledFonts();
    QFont baseFont(QStringLiteral("Inter"));
    baseFont.setPixelSize(13);
    app.setFont(baseFont);

    AppController controller;

    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("App"), &controller);

    QObject::connect(
        &engine, &QQmlApplicationEngine::objectCreationFailed, &app,
        []() { QCoreApplication::exit(-1); }, Qt::QueuedConnection);

    engine.loadFromModule("AuroraHub", "Main");
    if (engine.rootObjects().isEmpty())
        return -1;

    auto *window = qobject_cast<QWindow *>(engine.rootObjects().constFirst());
    if (window)
        Win32Window::applyBackdrop(window);

    // Optional UI review capture: AURORA_SHOT=<png> and AURORA_SHOT_DELAY=<ms>.
    const QString shotPath = qEnvironmentVariable("AURORA_SHOT");
    if (window && !shotPath.isEmpty()) {
        int delay = qEnvironmentVariableIntValue("AURORA_SHOT_DELAY");
        if (delay <= 0)
            delay = 1600;
        QTimer::singleShot(delay, &app, [window, shotPath, &app]() {
            if (auto *quickWindow = qobject_cast<QQuickWindow *>(window)) {
                const QImage frame = quickWindow->grabWindow();
                QDir().mkpath(QFileInfo(shotPath).absolutePath());
                if (frame.isNull() || !frame.save(shotPath))
                    qWarning("Aurora Hub: could not save capture %s", qUtf8Printable(shotPath));
            }
            app.quit();
        });
    }

    return app.exec();
}
