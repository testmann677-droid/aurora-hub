#include "updater.h"

#include <QByteArray>
#include <QCoreApplication>
#include <QDebug>
#include <QDir>
#include <QDirIterator>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QProcess>
#include <QRegularExpression>
#include <QStandardPaths>
#include <QTimer>
#include <QUrl>

namespace {

struct SemVer {
    int major = 0;
    int minor = 0;
    int patch = 0;
    bool valid = false;
};

SemVer parseVersion(const QString &text)
{
    static const QRegularExpression re(
        QStringLiteral("(?<![0-9A-Za-z])v?(\\d+)\\.(\\d+)\\.(\\d+)(?![0-9])"));
    const QRegularExpressionMatch m = re.match(text);
    SemVer v;
    if (!m.hasMatch())
        return v;
    v.major = m.captured(1).toInt();
    v.minor = m.captured(2).toInt();
    v.patch = m.captured(3).toInt();
    v.valid = true;
    return v;
}

bool isNewer(const QString &candidate, const QString &current)
{
    const SemVer a = parseVersion(candidate);
    const SemVer b = parseVersion(current);
    if (!a.valid || !b.valid)
        return false;
    if (a.major != b.major)
        return a.major > b.major;
    if (a.minor != b.minor)
        return a.minor > b.minor;
    return a.patch > b.patch;
}

QString cleanVersion(const SemVer &v)
{
    return QStringLiteral("%1.%2.%3").arg(v.major).arg(v.minor).arg(v.patch);
}

bool isSetupAsset(const QString &name)
{
    const QString low = name.toLower();
    return low.contains(QStringLiteral("aurora-hub-setup"))
           || low.contains(QStringLiteral("aurorahub-setup"));
}

QString findSetupExe(const QString &dir)
{
    QString fallback;
    QDirIterator it(dir, {QStringLiteral("*.exe")}, QDir::Files, QDirIterator::Subdirectories);
    while (it.hasNext()) {
        const QString path = it.next();
        const QString name = QFileInfo(path).fileName().toLower();
        if (name == QStringLiteral("aurorahub-setup.exe"))
            return path;
        if (fallback.isEmpty() && name.contains(QStringLiteral("setup")))
            fallback = path;
    }
    return fallback;
}

bool extractZip(const QString &zipPath, const QString &destDir, QString *error)
{
    QDir().mkpath(destDir);
#ifdef Q_OS_WIN
    QString safeZip = zipPath;
    safeZip.replace(QLatin1Char('\''), QStringLiteral("''"));
    QString safeDest = destDir;
    safeDest.replace(QLatin1Char('\''), QStringLiteral("''"));
    const QString script = QStringLiteral(
        "Expand-Archive -LiteralPath '%1' -DestinationPath '%2' -Force").arg(safeZip, safeDest);

    QProcess process;
    process.start(QStringLiteral("powershell.exe"),
                  {QStringLiteral("-NoProfile"), QStringLiteral("-NonInteractive"),
                   QStringLiteral("-ExecutionPolicy"), QStringLiteral("Bypass"),
                   QStringLiteral("-Command"), script});
    if (!process.waitForStarted(15000)) {
        if (error)
            *error = QStringLiteral("Could not start PowerShell to unpack the update.");
        return false;
    }
    if (!process.waitForFinished(180000)) {
        process.kill();
        process.waitForFinished(2000);
        if (error)
            *error = QStringLiteral("Unpacking the update timed out.");
        return false;
    }
    if (process.exitStatus() != QProcess::NormalExit || process.exitCode() != 0) {
        const QString stderrText = QString::fromLocal8Bit(process.readAllStandardError()).trimmed();
        if (error) {
            *error = stderrText.isEmpty()
                         ? QStringLiteral("Could not unpack the update package.")
                         : stderrText;
        }
        return false;
    }
    return true;
#else
    QProcess process;
    process.start(QStringLiteral("unzip"), {QStringLiteral("-o"), zipPath, QStringLiteral("-d"), destDir});
    if (!process.waitForStarted(10000)) {
        if (error)
            *error = QStringLiteral("unzip is not available to unpack the update.");
        return false;
    }
    if (!process.waitForFinished(180000)) {
        process.kill();
        if (error)
            *error = QStringLiteral("Unpacking the update timed out.");
        return false;
    }
    if (process.exitStatus() != QProcess::NormalExit || process.exitCode() != 0) {
        const QString stderrText = QString::fromLocal8Bit(process.readAllStandardError()).trimmed();
        if (error) {
            *error = stderrText.isEmpty()
                         ? QStringLiteral("Could not unpack the update package.")
                         : stderrText;
        }
        return false;
    }
    return true;
#endif
}

} // namespace

Updater::Updater(QObject *parent)
    : QObject(parent)
    , m_net(new QNetworkAccessManager(this))
{
}

Updater::~Updater()
{
    if (m_out) {
        m_out->close();
        delete m_out;
        m_out = nullptr;
    }
}

QString Updater::currentVersion() const
{
    const QString v = QCoreApplication::applicationVersion();
    return v.isEmpty() ? QStringLiteral("1.2.0") : v;
}

QString Updater::latestVersion() const { return m_latestVersion; }
bool Updater::available() const { return m_available; }
QString Updater::status() const { return m_status; }
double Updater::progress() const { return m_progress; }
QString Updater::message() const { return m_message; }
QString Updater::releaseUrl() const { return m_releaseUrl; }

QStringList Updater::repos() const
{
    const QString overrideRepo = qEnvironmentVariable("AURORA_UPDATE_REPO").trimmed();
    if (!overrideRepo.isEmpty())
        return {overrideRepo};
    // Public feed first (works without a token), then the private build repo.
    return {QStringLiteral("testmann677-droid/AuroraHub"),
            QStringLiteral("testmann677-droid/aurora-hub")};
}

void Updater::setStatus(const QString &status, const QString &message)
{
    if (m_status == status && m_message == message)
        return;
    m_status = status;
    m_message = message;
    emit changed();
}

void Updater::setProgress(double value)
{
    value = qBound(0.0, value, 1.0);
    if (qFuzzyCompare(m_progress + 1.0, value + 1.0))
        return;
    m_progress = value;
    emit progressChanged();
}

void Updater::fail(const QString &message)
{
    m_status = QStringLiteral("error");
    m_message = message.isEmpty() ? QStringLiteral("The update could not be installed.") : message;
    emit changed();
}

void Updater::checkForUpdates()
{
    if (m_status == QStringLiteral("checking")
        || m_status == QStringLiteral("downloading")
        || m_status == QStringLiteral("installing")) {
        return;
    }

    m_repos = repos();
    m_repoIndex = 0;
    m_sawValidRelease = false;
    m_status = QStringLiteral("checking");
    m_message = QStringLiteral("Checking for updates…");
    emit changed();
    requestNextRepo();
}

void Updater::requestNextRepo()
{
    if (m_repoIndex >= m_repos.size()) {
        finishCheck(m_sawValidRelease);
        return;
    }
    const QString repo = m_repos.at(m_repoIndex++);
    QNetworkRequest request(QUrl(QStringLiteral("https://api.github.com/repos/%1/releases/latest").arg(repo)));
    request.setRawHeader(QByteArrayLiteral("Accept"), QByteArrayLiteral("application/vnd.github+json"));
    request.setRawHeader(QByteArrayLiteral("X-GitHub-Api-Version"), QByteArrayLiteral("2022-11-28"));
    request.setRawHeader(QByteArrayLiteral("User-Agent"), QByteArrayLiteral("AuroraHub-Updater"));
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute,
                         QNetworkRequest::NoLessSafeRedirectPolicy);

    QNetworkReply *reply = m_net->get(request);
    m_checkReply = reply;
    connect(reply, &QNetworkReply::finished, this, [this, reply, repo]() {
        handleReleaseReply(reply, repo);
    });
}

void Updater::handleReleaseReply(QNetworkReply *reply, const QString &repo)
{
    Q_UNUSED(repo);
    const int httpStatus = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
    const QByteArray data = reply->readAll();
    const auto networkError = reply->error();
    reply->deleteLater();
    if (m_checkReply == reply)
        m_checkReply = nullptr;

    if (networkError != QNetworkReply::NoError || httpStatus != 200) {
        requestNextRepo();
        return;
    }

    m_sawValidRelease = true;
    const QJsonDocument doc = QJsonDocument::fromJson(data);
    if (!doc.isObject()) {
        requestNextRepo();
        return;
    }
    const QJsonObject obj = doc.object();

    const QString tag = obj.value(QStringLiteral("tag_name")).toString();
    const QString name = obj.value(QStringLiteral("name")).toString();
    SemVer version = parseVersion(tag);
    if (!version.valid)
        version = parseVersion(name);
    if (!version.valid || !isNewer(cleanVersion(version), currentVersion())) {
        requestNextRepo();
        return;
    }

    QString zipName;
    QUrl zipUrl;
    QString exeName;
    QUrl exeUrl;
    const QJsonArray assets = obj.value(QStringLiteral("assets")).toArray();
    for (const QJsonValue &val : assets) {
        const QJsonObject asset = val.toObject();
        const QString assetName = asset.value(QStringLiteral("name")).toString();
        if (!isSetupAsset(assetName))
            continue;
        const QUrl url(asset.value(QStringLiteral("browser_download_url")).toString());
        if (!url.isValid())
            continue;
        if (assetName.toLower().endsWith(QStringLiteral(".zip"))) {
            if (zipName.isEmpty()) {
                zipName = assetName;
                zipUrl = url;
            }
        } else if (assetName.toLower().endsWith(QStringLiteral(".exe"))) {
            if (exeName.isEmpty()) {
                exeName = assetName;
                exeUrl = url;
            }
        }
    }

    if (zipName.isEmpty() && exeName.isEmpty()) {
        requestNextRepo();
        return;
    }

    m_latestVersion = cleanVersion(version);
    m_releaseUrl = obj.value(QStringLiteral("html_url")).toString();
    m_assetName = zipName.isEmpty() ? exeName : zipName;
    m_assetUrl = zipName.isEmpty() ? exeUrl : zipUrl;
    m_available = true;
    m_progress = 0.0;
    m_status = QStringLiteral("available");
    m_message = QStringLiteral("Aurora Hub v%1 is ready.").arg(m_latestVersion);
    emit progressChanged();
    emit updateAvailable(m_latestVersion);
    emit changed();
}

void Updater::finishCheck(bool sawValidRelease)
{
    if (!m_available) {
        m_status = sawValidRelease ? QStringLiteral("upToDate") : QStringLiteral("idle");
        m_message = sawValidRelease
                        ? QStringLiteral("Aurora Hub is up to date.")
                        : QString();
        emit changed();
    }
}

void Updater::downloadAndInstall()
{
    if (m_status == QStringLiteral("downloading") || m_status == QStringLiteral("installing"))
        return;
    if (!m_available || !m_assetUrl.isValid()) {
        m_status = QStringLiteral("error");
        m_message = QStringLiteral("No update download is available.");
        emit changed();
        return;
    }

#ifndef Q_OS_WIN
    // The installer is a Windows executable. Keep the state clear for other builds.
    fail(QStringLiteral("Automatic install is available on Windows only."));
    return;
#else
    QString dirPath = QStandardPaths::writableLocation(QStandardPaths::TempLocation);
    if (dirPath.isEmpty())
        dirPath = QDir::tempPath();
    dirPath += QStringLiteral("/AuroraHubUpdate");
    QDir(dirPath).removeRecursively();
    if (!QDir().mkpath(dirPath)) {
        fail(QStringLiteral("Could not create the update folder."));
        return;
    }

    const QString fileName = QFileInfo(m_assetName).fileName();
    const QString path = QDir(dirPath).filePath(fileName);

    if (m_out) {
        m_out->close();
        delete m_out;
        m_out = nullptr;
    }
    m_out = new QFile(path);
    if (!m_out->open(QIODevice::WriteOnly | QIODevice::Truncate)) {
        delete m_out;
        m_out = nullptr;
        fail(QStringLiteral("Could not save the update download."));
        return;
    }

    m_status = QStringLiteral("downloading");
    m_progress = 0.0;
    m_message = QStringLiteral("Downloading update…");
    emit progressChanged();
    emit changed();

    QNetworkRequest request(m_assetUrl);
    request.setRawHeader(QByteArrayLiteral("User-Agent"), QByteArrayLiteral("AuroraHub-Updater"));
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute,
                         QNetworkRequest::NoLessSafeRedirectPolicy);
    QNetworkReply *reply = m_net->get(request);
    m_downloadReply = reply;

    connect(reply, &QNetworkReply::readyRead, this, [this, reply]() {
        if (m_out && m_downloadReply == reply)
            m_out->write(reply->readAll());
    });
    connect(reply, &QNetworkReply::downloadProgress, this, [this](qint64 received, qint64 total) {
        if (total > 0)
            setProgress(static_cast<double>(received) / static_cast<double>(total));
    });
    connect(reply, &QNetworkReply::finished, this, [this, reply, path]() {
        const auto err = reply->error();
        const QString errText = reply->errorString();
        const QByteArray rest = reply->readAll();
        if (m_out) {
            if (!rest.isEmpty())
                m_out->write(rest);
            m_out->flush();
            m_out->close();
            delete m_out;
            m_out = nullptr;
        }
        reply->deleteLater();
        if (m_downloadReply == reply)
            m_downloadReply = nullptr;

        if (err != QNetworkReply::NoError) {
            QFile::remove(path);
            fail(QStringLiteral("Download failed: %1").arg(errText));
            return;
        }
        if (QFileInfo(path).size() <= 0) {
            QFile::remove(path);
            fail(QStringLiteral("The downloaded update file is empty."));
            return;
        }
        setProgress(1.0);
        installDownloaded(path);
    });
#endif
}

void Updater::installDownloaded(const QString &path)
{
#ifdef Q_OS_WIN
    m_status = QStringLiteral("installing");
    m_message = QStringLiteral("Installing update…");
    emit changed();

    const QString dirPath = QFileInfo(path).absolutePath();
    QString setupExe;
    if (path.toLower().endsWith(QStringLiteral(".zip"))) {
        const QString extractDir = QDir(dirPath).filePath(QStringLiteral("extracted"));
        QString extractError;
        if (!extractZip(path, extractDir, &extractError)) {
            fail(extractError);
            return;
        }
        setupExe = findSetupExe(extractDir);
        if (setupExe.isEmpty()) {
            fail(QStringLiteral("The update package does not contain AuroraHub-Setup.exe."));
            return;
        }
    } else {
        setupExe = path;
    }

    const QString installDir = QDir::toNativeSeparators(QCoreApplication::applicationDirPath());
    const bool started = QProcess::startDetached(
        setupExe,
        {QStringLiteral("--silent"), QStringLiteral("--dir"), installDir});
    if (!started) {
        fail(QStringLiteral("Could not start the update installer."));
        return;
    }

    // The installer waits for this process to close before replacing files and relaunches the app.
    QTimer::singleShot(350, QCoreApplication::instance(), &QCoreApplication::quit);
#else
    Q_UNUSED(path);
    fail(QStringLiteral("Automatic install is available on Windows only."));
#endif
}

void Updater::dismiss()
{
    if (m_downloadReply) {
        m_downloadReply->disconnect(this);
        m_downloadReply->abort();
        m_downloadReply->deleteLater();
        m_downloadReply = nullptr;
    }
    if (m_out) {
        m_out->close();
        delete m_out;
        m_out = nullptr;
    }
    m_available = false;
    m_progress = 0.0;
    m_status = QStringLiteral("idle");
    m_message.clear();
    emit progressChanged();
    emit changed();
}

void Updater::showPreview(const QString &version)
{
    const QString v = version.trimmed().isEmpty() ? QStringLiteral("1.2.0") : version.trimmed();
    m_latestVersion = v;
    m_available = true;
    m_progress = 0.0;
    m_status = QStringLiteral("available");
    m_message = QStringLiteral("Aurora Hub v%1 is ready.").arg(v);
    m_assetName.clear();
    m_assetUrl.clear();
    emit progressChanged();
    emit updateAvailable(v);
    emit changed();
}
