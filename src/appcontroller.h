#pragma once

#include <QObject>
#include <QString>
#include <QVariantMap>

// AppController exposes persistence and window chrome helpers to QML as "App".
class AppController final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString version READ version CONSTANT)
    Q_PROPERTY(QString configPath READ configPath CONSTANT)
    Q_PROPERTY(QString qaMode READ qaMode CONSTANT)
    Q_PROPERTY(bool hooksActive READ hooksActive CONSTANT)

public:
    explicit AppController(QObject *parent = nullptr);

    QString version() const;
    QString configPath() const;
    QString qaMode() const;
    // True when the global macro hook is compiled in (Windows).
    bool hooksActive() const;

    // JSON persistence in QStandardPaths::AppDataLocation/config.json
    Q_INVOKABLE QVariantMap loadConfig() const;
    Q_INVOKABLE void saveConfig(const QVariantMap &config) const;

    // Frameless window controls.
    Q_INVOKABLE void minimizeWindow(QObject *window) const;
    Q_INVOKABLE void closeWindow(QObject *window) const;
    Q_INVOKABLE void startSystemMove(QObject *window) const;
    Q_INVOKABLE void startSystemResize(QObject *window, int edges) const;
    Q_INVOKABLE void quit() const;
};
