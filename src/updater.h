#pragma once

#include <QObject>
#include <QPointer>
#include <QString>
#include <QStringList>
#include <QUrl>

class QFile;
class QNetworkAccessManager;
class QNetworkReply;

// Updater checks the public GitHub release feed for a newer Aurora Hub build,
// downloads the setup package and runs it silently in place.
class Updater final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString currentVersion READ currentVersion CONSTANT)
    Q_PROPERTY(QString latestVersion READ latestVersion NOTIFY changed)
    Q_PROPERTY(bool available READ available NOTIFY changed)
    Q_PROPERTY(QString status READ status NOTIFY changed)
    Q_PROPERTY(double progress READ progress NOTIFY progressChanged)
    Q_PROPERTY(QString message READ message NOTIFY changed)
    Q_PROPERTY(QString releaseUrl READ releaseUrl NOTIFY changed)

public:
    explicit Updater(QObject *parent = nullptr);
    ~Updater() override;

    QString currentVersion() const;
    QString latestVersion() const;
    bool available() const;
    QString status() const;
    double progress() const;
    QString message() const;
    QString releaseUrl() const;

    Q_INVOKABLE void checkForUpdates();
    Q_INVOKABLE void downloadAndInstall();
    Q_INVOKABLE void dismiss();
    Q_INVOKABLE void showPreview(const QString &version);

signals:
    void changed();
    void updateAvailable(const QString &version);
    void progressChanged();

private:
    void requestNextRepo();
    void handleReleaseReply(QNetworkReply *reply, const QString &repo);
    void finishCheck(bool sawValidRelease);
    void setStatus(const QString &status, const QString &message = QString());
    void setProgress(double value);
    void fail(const QString &message);
    void installDownloaded(const QString &path);
    QStringList repos() const;

    QNetworkAccessManager *m_net = nullptr;
    QPointer<QNetworkReply> m_checkReply;
    QPointer<QNetworkReply> m_downloadReply;
    QFile *m_out = nullptr;

    QString m_latestVersion;
    bool m_available = false;
    QString m_status = QStringLiteral("idle");
    double m_progress = 0.0;
    QString m_message;
    QString m_releaseUrl;
    QString m_assetName;
    QUrl m_assetUrl;

    QStringList m_repos;
    int m_repoIndex = 0;
    bool m_sawValidRelease = false;
};
