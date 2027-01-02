#pragma once

#include <QObject>
#include <QString>
#include <atomic>

class QThread;


// InstallerController drives Aurora Hub Setup (exposed to QML as "Setup").
// It copies the extracted payload into the chosen folder on a worker thread,
// adds shortcuts (Windows) and reports progress to the installer UI.
class InstallerController final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString payloadDir READ payloadDir CONSTANT)
    Q_PROPERTY(QString defaultTargetDir READ defaultTargetDir CONSTANT)
    Q_PROPERTY(qint64 payloadBytes READ payloadBytes CONSTANT)
    Q_PROPERTY(bool windows READ windows CONSTANT)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)

public:
    explicit InstallerController(const QString &payloadDir, QObject *parent = nullptr);
    ~InstallerController() override;

    // %LOCALAPPDATA%\Programs\Aurora Hub on Windows, ~/.aurora-hub-install elsewhere.
    static QString defaultInstallDir();

    QString payloadDir() const;
    QString defaultTargetDir() const;
    qint64 payloadBytes() const;
    bool windows() const;
    bool busy() const;

    Q_INVOKABLE QString humanBytes(qint64 bytes) const;
    Q_INVOKABLE bool dirIsWritable(const QString &path) const;
    Q_INVOKABLE qint64 freeBytes(const QString &path) const;

    // Saved app settings (config.json). Used by Setup to offer Keep / Clear.
    Q_INVOKABLE bool hasExistingConfig() const;
    Q_INVOKABLE void clearSettings() const;

    // Starts the copy on a worker thread. Emits progress(...) then finished(...).
    // keepSettings = true keeps an existing config.json; false removes it after the copy.
    Q_INVOKABLE void install(const QString &targetDir, bool desktopShortcut = true, bool launchAfter = true, bool keepSettings = true);
    Q_INVOKABLE void cancel();
    Q_INVOKABLE void launchApp(const QString &targetDir = QString());
    Q_INVOKABLE void openFolder(const QString &path = QString());
    Q_INVOKABLE void quitApp();

    // Blocking copy without any UI (--silent). Returns 0 on success, 1 on failure.
    int runSilent(const QString &targetDir, bool desktopShortcut, bool launchAfter, bool keepSettings = true);

signals:
    void progress(qreal fraction, const QString &file, qint64 copiedBytes);
    void finished(bool ok, const QString &message);
    void busyChanged();

private:
    void setBusy(bool value);
    void runInstallWorker(const QString &source, const QString &target, bool desktopShortcut, bool keepSettings);
    static qint64 scanBytes(const QString &dir);

    QString m_payloadDir;
    QString m_targetDir;
    qint64 m_payloadBytes = 0;
    QThread *m_thread = nullptr;
    bool m_busy = false;
    std::atomic_bool m_cancel{false};
};
