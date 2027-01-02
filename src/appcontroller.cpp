#include "appcontroller.h"

#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonParseError>
#include <QSaveFile>
#include <QStandardPaths>
#include <QWindow>

namespace {

QString configFilePath()
{
    QString dir = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    if (dir.isEmpty())
        dir = QDir::homePath() + QStringLiteral("/.aurorahub");
    return dir + QStringLiteral("/config.json");
}

} // namespace

AppController::AppController(QObject *parent)
    : QObject(parent)
{
}

QString AppController::version() const
{
    return QStringLiteral("1.2.0");
}

bool AppController::hooksActive() const
{
#ifdef Q_OS_WIN
    return true;
#else
    return false;
#endif
}

QString AppController::configPath() const
{
    return QDir::toNativeSeparators(configFilePath());
}

QString AppController::qaMode() const
{
    return qEnvironmentVariable("AURORA_QA_MODE");
}

QVariantMap AppController::loadConfig() const
{
    QFile file(configFilePath());
    if (!file.open(QIODevice::ReadOnly))
        return {};

    const QByteArray data = file.readAll();
    if (data.trimmed().isEmpty())
        return {};

    QJsonParseError error{};
    const QJsonDocument document = QJsonDocument::fromJson(data, &error);
    if (error.error != QJsonParseError::NoError || !document.isObject())
        return {};
    return document.object().toVariantMap();
}

void AppController::saveConfig(const QVariantMap &config) const
{
    const QString path = configFilePath();
    QDir().mkpath(QFileInfo(path).absolutePath());

    QSaveFile file(path);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
        qWarning("Aurora Hub: could not write %s", qUtf8Printable(path));
        return;
    }

    const QJsonObject object = QJsonObject::fromVariantMap(config);
    file.write(QJsonDocument(object).toJson(QJsonDocument::Indented));
    if (!file.commit())
        qWarning("Aurora Hub: could not commit %s", qUtf8Printable(path));
}

void AppController::minimizeWindow(QObject *window) const
{
    if (auto *w = qobject_cast<QWindow *>(window))
        w->showMinimized();
}

void AppController::closeWindow(QObject *window) const
{
    if (auto *w = qobject_cast<QWindow *>(window))
        w->close();
}

void AppController::startSystemMove(QObject *window) const
{
    if (auto *w = qobject_cast<QWindow *>(window))
        w->startSystemMove();
}

void AppController::startSystemResize(QObject *window, int edges) const
{
    if (auto *w = qobject_cast<QWindow *>(window))
        w->startSystemResize(static_cast<Qt::Edges>(edges));
}

void AppController::quit() const
{
    QCoreApplication::quit();
}
