#include <QDir>
#include <QFileInfo>
#include <QFont>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QIcon>
#include <QImage>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QStringList>
#include <QTimer>

#include "appcontroller.h"
#include "installercontroller.h"
#include "macroengine.h"
#include "macros_selftest.h"
#include "updater.h"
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

QString argValue(const QStringList &args, const QString &name)
{
    const int index = args.indexOf(name);
    if (index >= 0 && index + 1 < args.size())
        return args.at(index + 1);
    return {};
}

// Optional UI review capture: AURORA_SHOT=<png> and AURORA_SHOT_DELAY=<ms>.
// Works for both the main window and the installer window.
void scheduleCapture(QGuiApplication &app, QWindow *window)
{
    const QString shotPath = qEnvironmentVariable("AURORA_SHOT");
    if (!window || shotPath.isEmpty())
        return;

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

bool loadRoot(QQmlApplicationEngine &engine, const char *module, const char *name)
{
    QObject::connect(
        &engine, &QQmlApplicationEngine::objectCreationFailed, QCoreApplication::instance(),
        []() { QCoreApplication::exit(-1); }, Qt::QueuedConnection);
    engine.loadFromModule(module, name);
    return !engine.rootObjects().isEmpty();
}

} // namespace

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);

    // Headless macro engine self-test: no window, no QML, no hooks. Used on
    // Windows CI to test every macro trigger and injected key sequence.
    {
        const QStringList earlyArgs = QCoreApplication::arguments();
        if (earlyArgs.contains(QStringLiteral("--macro-selftest"))) {
            const QString logPath = argValue(earlyArgs, QStringLiteral("--selftest-log"));
            return runMacroSelfTest(logPath);
        }
    }

    QCoreApplication::setOrganizationName(QStringLiteral("Aurora Labs"));
    QCoreApplication::setOrganizationDomain(QStringLiteral("aurorahub.local"));
    QCoreApplication::setApplicationName(QStringLiteral("Aurora Hub"));
    QCoreApplication::setApplicationVersion(QStringLiteral("1.2.0"));
    app.setWindowIcon(QIcon(QStringLiteral(":/assets/icons/app.ico")));

    // Qt Quick Controls: Basic style, restyled entirely in QML.
    QQuickStyle::setStyle(QStringLiteral("Basic"));

    registerBundledFonts();
    QFont baseFont(QStringLiteral("Inter"));
    baseFont.setPixelSize(13);
    app.setFont(baseFont);

    const QStringList args = QCoreApplication::arguments();
    const bool setupMode = args.contains(QStringLiteral("--setup"));

    AppController controller;
    Updater updater;

    if (setupMode) {
        // Aurora Hub Setup: same executable, installer window, optional silent install.
        const QString payloadDir = argValue(args, QStringLiteral("--payload"));
        InstallerController installer(payloadDir);

        if (args.contains(QStringLiteral("--silent"))) {
            QString targetDir = argValue(args, QStringLiteral("--dir"));
            if (targetDir.isEmpty())
                targetDir = InstallerController::defaultInstallDir();
            const bool shortcuts = !args.contains(QStringLiteral("--no-shortcuts"));
            const bool launch = !args.contains(QStringLiteral("--no-launch"));
            const bool keepSettings = !args.contains(QStringLiteral("--clear-settings"));
            return installer.runSilent(targetDir, shortcuts, launch, keepSettings);
        }

        QQmlApplicationEngine engine;
        engine.rootContext()->setContextProperty(QStringLiteral("App"), &controller);
        engine.rootContext()->setContextProperty(QStringLiteral("Setup"), &installer);
        if (!loadRoot(engine, "AuroraHub", "Installer"))
            return -1;

        auto *window = qobject_cast<QWindow *>(engine.rootObjects().constFirst());
        if (window) {
            Win32Window::applyBackdrop(window);
            scheduleCapture(app, window);
        }
        return app.exec();
    }

    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("App"), &controller);
    engine.rootContext()->setContextProperty(QStringLiteral("Updater"), &updater);
    MacroEngine macroEngine;
    engine.rootContext()->setContextProperty(QStringLiteral("Macros"), &macroEngine);
    if (!loadRoot(engine, "AuroraHub", "Main"))
        return -1;

    auto *window = qobject_cast<QWindow *>(engine.rootObjects().constFirst());
    if (window) {
        Win32Window::applyBackdrop(window);
        scheduleCapture(app, window);
    }

    return app.exec();
}
