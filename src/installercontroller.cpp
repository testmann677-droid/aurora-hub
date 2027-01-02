#include "installercontroller.h"

#include <QCoreApplication>
#include <QDesktopServices>
#include <QDir>
#include <QDirIterator>
#include <QElapsedTimer>
#include <QFile>
#include <QFileInfo>
#include <QProcess>
#include <QStandardPaths>
#include <QStorageInfo>
#include <QThread>
#include <QUrl>

#include <algorithm>
#include <cstdio>
#include <functional>

#ifdef Q_OS_WIN
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#include <objbase.h>
#include <shobjidl.h>
#include <shlobj.h>
#include <knownfolders.h>
#endif

namespace {

constexpr qint64 kChunk = 256 * 1024;

QString normalizedAbsolute(const QString &path)
{
    if (path.trimmed().isEmpty())
        return {};
    return QDir::cleanPath(QFileInfo(path).absoluteFilePath());
}

Qt::CaseSensitivity pathCase()
{
#ifdef Q_OS_WIN
    return Qt::CaseInsensitive;
#else
    return Qt::CaseSensitive;
#endif
}

// True when `child` is the same folder as `parent` or sits inside it.
bool pathInside(const QString &child, const QString &parent)
{
    const QString c = normalizedAbsolute(child);
    const QString p = normalizedAbsolute(parent);
    if (c.isEmpty() || p.isEmpty())
        return false;
    const Qt::CaseSensitivity cs = pathCase();
    if (c.compare(p, cs) == 0)
        return true;
    return c.startsWith(p + QLatin1Char('/'), cs);
}

// Saved app settings: the same path AppController uses (org "Aurora Labs", app "Aurora Hub"),
// plus the legacy ~/.aurorahub fallback.
QStringList configFilePaths()
{
    QStringList paths;
    QString dir = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    if (dir.isEmpty())
        dir = QDir::homePath() + QStringLiteral("/.aurorahub");
    paths.append(dir + QStringLiteral("/config.json"));
    const QString legacy = QDir::homePath() + QStringLiteral("/.aurorahub/config.json");
    if (!paths.contains(legacy))
        paths.append(legacy);
    return paths;
}

bool hasConfigFile()
{
    const QStringList paths = configFilePaths();
    for (const QString &path : paths) {
        if (QFileInfo(path).isFile())
            return true;
    }
    return false;
}

void removeConfigFiles()
{
    const QStringList paths = configFilePaths();
    for (const QString &path : paths) {
        if (QFileInfo(path).isFile() && !QFile::remove(path))
            qWarning("Aurora Hub Setup: could not remove %s", qUtf8Printable(path));
    }
}

// Regular payload files, relative to the payload root, in a deterministic order.
QStringList collectRelativeFiles(const QString &root)
{
    QStringList rels;
    if (root.isEmpty())
        return rels;

    const QDir base(root);
    QDirIterator it(root, QDirIterator::Subdirectories);
    while (it.hasNext()) {
        it.next();
        const QFileInfo info = it.fileInfo();
        if (!info.isFile() || info.isSymLink())
            continue;
        if (info.fileName().compare(QStringLiteral("payload.zip"), Qt::CaseInsensitive) == 0)
            continue;
        if (info.suffix().compare(QStringLiteral("lnk"), Qt::CaseInsensitive) == 0)
            continue;
        rels.append(base.relativeFilePath(info.absoluteFilePath()));
    }
    std::sort(rels.begin(), rels.end(), [](const QString &a, const QString &b) {
        return a.compare(b, Qt::CaseInsensitive) < 0;
    });
    return rels;
}

} // namespace

#ifdef Q_OS_WIN

namespace {

bool saveShortcut(const QString &lnkPath, const QString &targetExe, const QString &workDir, const QString &desc)
{
    const HRESULT init = CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
    const bool needUninitialize = SUCCEEDED(init);
    bool ok = false;

    IShellLinkW *link = nullptr;
    if (SUCCEEDED(CoCreateInstance(CLSID_ShellLink, nullptr, CLSCTX_INPROC_SERVER,
                                   IID_IShellLinkW, reinterpret_cast<void **>(&link)))) {
        const QString exeNative = QDir::toNativeSeparators(targetExe);
        const QString workNative = QDir::toNativeSeparators(workDir);
        const QString linkNative = QDir::toNativeSeparators(lnkPath);
        link->SetPath(reinterpret_cast<LPCWSTR>(exeNative.utf16()));
        link->SetArguments(L"");
        link->SetWorkingDirectory(reinterpret_cast<LPCWSTR>(workNative.utf16()));
        link->SetDescription(reinterpret_cast<LPCWSTR>(desc.utf16()));
        link->SetIconLocation(reinterpret_cast<LPCWSTR>(exeNative.utf16()), 0);

        IPersistFile *file = nullptr;
        if (SUCCEEDED(link->QueryInterface(IID_IPersistFile, reinterpret_cast<void **>(&file)))) {
            QDir().mkpath(QFileInfo(lnkPath).absolutePath());
            ok = SUCCEEDED(file->Save(reinterpret_cast<LPCOLESTR>(linkNative.utf16()), TRUE));
            file->Release();
        }
        link->Release();
    }

    if (needUninitialize)
        CoUninitialize();
    return ok;
}

// Shortcut failures are never fatal for the install.
void createShortcuts(const QString &targetDir, bool desktopShortcut)
{
    const QString exe = QDir(targetDir).filePath(QStringLiteral("aurora_hub.exe"));

    QString programs = QStandardPaths::writableLocation(QStandardPaths::ApplicationsLocation);
    if (programs.isEmpty())
        programs = qEnvironmentVariable("APPDATA") + QStringLiteral("/Microsoft/Windows/Start Menu/Programs");
    if (!programs.isEmpty()) {
        const QString menuLnk = QDir(programs).filePath(QStringLiteral("Aurora Hub/Aurora Hub.lnk"));
        if (!saveShortcut(menuLnk, exe, targetDir, QStringLiteral("Aurora Hub")))
            qWarning("Aurora Hub Setup: could not create the Start menu shortcut");
    }

    if (desktopShortcut) {
        QString desktop = QStandardPaths::writableLocation(QStandardPaths::DesktopLocation);
        if (desktop.isEmpty())
            desktop = QDir::homePath() + QStringLiteral("/Desktop");
        const QString desktopLnk = QDir(desktop).filePath(QStringLiteral("Aurora Hub.lnk"));
        if (!saveShortcut(desktopLnk, exe, targetDir, QStringLiteral("Aurora Hub")))
            qWarning("Aurora Hub Setup: could not create the desktop shortcut");
    }
}

} // namespace

#else

namespace {

void createShortcuts(const QString &, bool)
{
    // Shortcuts are Windows-only; the Linux review build is a no-op.
}

} // namespace

#endif

InstallerController::InstallerController(const QString &payloadDir, QObject *parent)
    : QObject(parent)
    , m_payloadDir(normalizedAbsolute(payloadDir))
{
    m_payloadBytes = scanBytes(m_payloadDir);
}

InstallerController::~InstallerController()
{
    m_cancel.store(true);
    if (m_thread) {
        if (!m_thread->wait(15000)) {
            m_thread->terminate();
            m_thread->wait(2000);
        }
        delete m_thread;
        m_thread = nullptr;
    }
}

QString InstallerController::defaultInstallDir()
{
#ifdef Q_OS_WIN
    QString base = qEnvironmentVariable("LOCALAPPDATA");
    if (base.isEmpty())
        base = QDir::homePath() + QStringLiteral("/AppData/Local");
    return QDir::toNativeSeparators(base + QStringLiteral("/Programs/Aurora Hub"));
#else
    return QDir::toNativeSeparators(QDir::homePath() + QStringLiteral("/.aurora-hub-install"));
#endif
}

qint64 InstallerController::scanBytes(const QString &dir)
{
    if (dir.isEmpty())
        return 0;
    qint64 total = 0;
    const QStringList rels = collectRelativeFiles(dir);
    const QDir base(dir);
    for (const QString &rel : rels)
        total += QFileInfo(base.filePath(rel)).size();
    return total;
}

QString InstallerController::payloadDir() const
{
    return m_payloadDir;
}

QString InstallerController::defaultTargetDir() const
{
    return defaultInstallDir();
}

qint64 InstallerController::payloadBytes() const
{
    return m_payloadBytes;
}

bool InstallerController::windows() const
{
#ifdef Q_OS_WIN
    return true;
#else
    return false;
#endif
}

bool InstallerController::busy() const
{
    return m_busy;
}

void InstallerController::setBusy(bool value)
{
    if (m_busy == value)
        return;
    m_busy = value;
    emit busyChanged();
}

QString InstallerController::humanBytes(qint64 bytes) const
{
    constexpr qint64 kb = 1024;
    constexpr qint64 mb = kb * 1024;
    constexpr qint64 gb = mb * 1024;

    if (bytes <= 0)
        return QStringLiteral("0 KB");
    if (bytes >= gb)
        return QString::number(double(bytes) / double(gb), 'f', 1) + QStringLiteral(" GB");
    if (bytes >= mb)
        return QString::number(double(bytes) / double(mb), 'f', 1) + QStringLiteral(" MB");
    if (bytes >= kb) {
        const double value = double(bytes) / double(kb);
        return QString::number(value, 'f', value < 10.0 ? 1 : 0) + QStringLiteral(" KB");
    }
    return QString::number(bytes) + QStringLiteral(" B");
}

bool InstallerController::dirIsWritable(const QString &path) const
{
    const QString trimmed = path.trimmed();
    if (trimmed.isEmpty())
        return false;

    const QFileInfo info(trimmed);
    if (info.exists() && !info.isDir())
        return false;

    const QString dir = normalizedAbsolute(trimmed);
    if (dir.isEmpty())
        return false;

    // Probe in the nearest existing parent so opening Setup never creates folders by itself.
    QString probeDir = dir;
    while (!probeDir.isEmpty() && !QFileInfo::exists(probeDir)) {
        const QString parent = QFileInfo(probeDir).absolutePath();
        if (parent == probeDir)
            break;
        probeDir = parent;
    }
    if (probeDir.isEmpty() || !QFileInfo(probeDir).isDir())
        return false;

    QFile probe(QDir(probeDir).filePath(QStringLiteral(".aurora-write-test-%1").arg(QCoreApplication::applicationPid())));
    if (!probe.open(QIODevice::WriteOnly | QIODevice::Truncate))
        return false;
    const bool wrote = probe.write("ok") == 2;
    probe.close();
    probe.remove();
    return wrote;
}

qint64 InstallerController::freeBytes(const QString &path) const
{
    QString probe = path.trimmed();
    if (probe.isEmpty())
        probe = defaultInstallDir();
    if (probe.isEmpty())
        return 0;

    probe = normalizedAbsolute(probe);
    while (!probe.isEmpty() && !QFileInfo::exists(probe)) {
        const QString parent = QFileInfo(probe).absolutePath();
        if (parent == probe)
            break;
        probe = parent;
    }
    if (probe.isEmpty())
        return 0;

    const QStorageInfo storage(probe);
    return storage.isValid() ? storage.bytesAvailable() : 0;
}

bool InstallerController::hasExistingConfig() const
{
    return hasConfigFile();
}

void InstallerController::clearSettings() const
{
    removeConfigFiles();
}

void InstallerController::install(const QString &targetDir, bool desktopShortcut, bool launchAfter, bool keepSettings)
{
    Q_UNUSED(launchAfter);

    if (m_busy)
        return;

    if (m_payloadDir.isEmpty() || !QFileInfo(QDir(m_payloadDir).filePath(QStringLiteral("aurora_hub.exe"))).isFile()) {
        emit finished(false, QStringLiteral("The setup files are missing."));
        return;
    }
    if (targetDir.trimmed().isEmpty()) {
        emit finished(false, QStringLiteral("Choose a folder to install into."));
        return;
    }

    const QString target = normalizedAbsolute(targetDir);
    if (target.isEmpty() || pathInside(target, m_payloadDir)) {
        emit finished(false, QStringLiteral("Choose a different install folder."));
        return;
    }

    m_targetDir = target;
    m_cancel.store(false);
    setBusy(true);

    const QString source = m_payloadDir;
    QThread *thread = QThread::create([this, source, target, desktopShortcut, keepSettings]() {
        runInstallWorker(source, target, desktopShortcut, keepSettings);
    });
    m_thread = thread;
    connect(thread, &QThread::finished, this, [this, thread]() {
        if (m_thread == thread)
            m_thread = nullptr;
        setBusy(false);
        thread->deleteLater();
    });
    thread->start();
}

void InstallerController::runInstallWorker(const QString &source, const QString &target, bool desktopShortcut, bool keepSettings)
{
    auto postProgress = [this](qreal fraction, const QString &file, qint64 copied) {
        QMetaObject::invokeMethod(this, [this, fraction, file, copied]() {
            emit progress(fraction, file, copied);
        }, Qt::QueuedConnection);
    };
    auto postFinished = [this](bool ok, const QString &message) {
        QMetaObject::invokeMethod(this, [this, ok, message]() {
            // Clear busy before QML sees the result so it can start another run from the handler.
            setBusy(false);
            emit finished(ok, message);
        }, Qt::QueuedConnection);
    };

    postProgress(0.0, QString(), 0);

    const QStringList rels = collectRelativeFiles(source);
    const QDir base(source);
    qint64 total = 0;
    QList<qint64> sizes;
    sizes.reserve(rels.size());
    for (const QString &rel : rels) {
        const qint64 size = QFileInfo(base.filePath(rel)).size();
        sizes.append(size);
        total += size;
    }

    QElapsedTimer clock;
    clock.start();
    qint64 lastEmitMs = -1000;
    qreal lastFraction = -1.0;
    QString lastFile;
    bool emitFailed = false;

    qint64 copied = 0;
    QByteArray buffer(int(kChunk), Qt::Uninitialized);
    const QDir targetDir(target);
    bool cancelled = false;

    for (int i = 0; i < rels.size(); ++i) {
        if (m_cancel.load()) {
            cancelled = true;
            break;
        }
        const QString rel = rels.at(i);
        const QString srcPath = base.filePath(rel);
        const QString dstPath = targetDir.filePath(rel);

        if (!QDir().mkpath(QFileInfo(dstPath).absolutePath())) {
            emitFailed = true;
            postFinished(false, QStringLiteral("Could not create the folder for %1.").arg(rel));
            break;
        }
        QFile in(srcPath);
        if (!in.open(QIODevice::ReadOnly)) {
            emitFailed = true;
            postFinished(false, QStringLiteral("Could not read %1.").arg(rel));
            break;
        }
        if (QFileInfo::exists(dstPath) && !QFile::remove(dstPath)) {
            emitFailed = true;
            postFinished(false, QStringLiteral("Could not replace %1. Close Aurora Hub and try again.").arg(rel));
            break;
        }
        QFile out(dstPath);
        if (!out.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
            emitFailed = true;
            postFinished(false, QStringLiteral("Could not write %1. Check that the folder is writable.").arg(rel));
            break;
        }

        qint64 remaining = sizes.at(i);
        const qint64 fileSize = sizes.at(i);
        qint64 doneInFile = 0;
        bool writeError = false;
        while (remaining > 0) {
            if (m_cancel.load()) {
                cancelled = true;
                break;
            }
            const qint64 want = qMin<qint64>(buffer.size(), remaining);
            const qint64 got = in.read(buffer.data(), want);
            if (got <= 0) {
                emitFailed = true;
                postFinished(false, QStringLiteral("Could not read %1.").arg(rel));
                writeError = true;
                break;
            }
            if (out.write(buffer.constData(), got) != got) {
                emitFailed = true;
                postFinished(false, QStringLiteral("Not enough space to write %1.").arg(rel));
                writeError = true;
                break;
            }
            remaining -= got;
            copied += got;
            doneInFile += got;

            // Blend file progress and byte progress so one large DLL cannot make
            // the bar sit still and then rush to the end.
            const qreal fileFrac = rels.isEmpty()
                ? 1.0
                : (qreal(i) + (fileSize > 0 ? qreal(doneInFile) / qreal(fileSize) : 1.0)) / qreal(rels.size());
            const qreal byteFrac = total > 0 ? qreal(copied) / qreal(total) : 1.0;
            const qreal fraction = qBound<qreal>(0.0, 0.65 * fileFrac + 0.35 * byteFrac, 1.0);
            const qint64 now = clock.elapsed();
            if (rel != lastFile || now - lastEmitMs >= 16 || fraction - lastFraction >= 0.002 || fraction >= 1.0) {
                lastEmitMs = now;
                lastFraction = fraction;
                lastFile = rel;
                postProgress(fraction, rel, copied);
            }
        }
        out.close();
        if (cancelled || writeError || emitFailed)
            break;
        {
            const qreal fileFrac = qreal(i + 1) / qreal(qMax(1, rels.size()));
            const qreal byteFrac = total > 0 ? qreal(copied) / qreal(total) : 1.0;
            const qreal fraction = qBound<qreal>(0.0, 0.65 * fileFrac + 0.35 * byteFrac, 1.0);
            lastFraction = fraction;
            lastEmitMs = clock.elapsed();
            lastFile = rel;
            postProgress(fraction, rel, copied);
        }
    }

    if (emitFailed)
        return;
    if (cancelled) {
        postFinished(false, QStringLiteral("Setup was canceled."));
        return;
    }

    postProgress(1.0, QString(), total);
    createShortcuts(target, desktopShortcut);
    if (!keepSettings)
        removeConfigFiles();
    postFinished(true, QDir::toNativeSeparators(target));
}

void InstallerController::cancel()
{
    m_cancel.store(true);
}

void InstallerController::launchApp(const QString &targetDir)
{
    QString dir = targetDir.trimmed();
    if (dir.isEmpty())
        dir = m_targetDir;
    if (dir.isEmpty())
        dir = defaultInstallDir();

    const QString nativeDir = QDir::toNativeSeparators(dir);
    const QString exe = QDir::toNativeSeparators(QDir(dir).filePath(QStringLiteral("aurora_hub.exe")));
    if (!QFileInfo::exists(exe)) {
        qWarning("Aurora Hub Setup: could not find %s", qUtf8Printable(exe));
        return;
    }
    if (!QProcess::startDetached(exe, QStringList(), nativeDir))
        qWarning("Aurora Hub Setup: could not start %s", qUtf8Printable(exe));
}

void InstallerController::openFolder(const QString &path)
{
    QString dir = path.trimmed();
    if (dir.isEmpty())
        dir = m_targetDir;
    if (dir.isEmpty())
        dir = defaultInstallDir();

    dir = normalizedAbsolute(dir);
    while (!dir.isEmpty() && !QFileInfo(dir).isDir()) {
        const QString parent = QFileInfo(dir).absolutePath();
        if (parent == dir)
            break;
        dir = parent;
    }
    if (!dir.isEmpty())
        QDesktopServices::openUrl(QUrl::fromLocalFile(dir));
}

void InstallerController::quitApp()
{
    QCoreApplication::quit();
}

int InstallerController::runSilent(const QString &targetDir, bool desktopShortcut, bool launchAfter, bool keepSettings)
{
    if (m_payloadDir.isEmpty()
        || !QFileInfo(QDir(m_payloadDir).filePath(QStringLiteral("aurora_hub.exe"))).isFile()) {
        qWarning("Aurora Hub Setup: the setup files are missing.");
        return 1;
    }

    const QString requested = targetDir.trimmed().isEmpty() ? defaultInstallDir() : targetDir.trimmed();
    const QString target = normalizedAbsolute(requested);
    if (target.isEmpty() || pathInside(target, m_payloadDir)) {
        qWarning("Aurora Hub Setup: choose a different install folder.");
        return 1;
    }

    m_cancel.store(false);
    m_targetDir = target;

    const QStringList rels = collectRelativeFiles(m_payloadDir);
    const QDir base(m_payloadDir);
    QByteArray buffer(int(kChunk), Qt::Uninitialized);
    const QDir dstRoot(target);

    for (const QString &rel : rels) {
        const QString srcPath = base.filePath(rel);
        const QString dstPath = dstRoot.filePath(rel);
        if (!QDir().mkpath(QFileInfo(dstPath).absolutePath())) {
            qWarning("Aurora Hub Setup: could not create the folder for %s.", qUtf8Printable(rel));
            return 1;
        }
        QFile in(srcPath);
        if (!in.open(QIODevice::ReadOnly)) {
            qWarning("Aurora Hub Setup: could not read %s.", qUtf8Printable(srcPath));
            return 1;
        }
        if (QFileInfo::exists(dstPath) && !QFile::remove(dstPath)) {
            qWarning("Aurora Hub Setup: could not replace %s.", qUtf8Printable(dstPath));
            return 1;
        }
        QFile out(dstPath);
        if (!out.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
            qWarning("Aurora Hub Setup: could not write %s.", qUtf8Printable(dstPath));
            return 1;
        }
        while (!in.atEnd()) {
            const qint64 got = in.read(buffer.data(), buffer.size());
            if (got < 0) {
                qWarning("Aurora Hub Setup: could not read %s.", qUtf8Printable(srcPath));
                return 1;
            }
            if (got == 0)
                break;
            if (out.write(buffer.constData(), got) != got) {
                qWarning("Aurora Hub Setup: not enough space to write %s.", qUtf8Printable(dstPath));
                return 1;
            }
        }
        out.close();
        in.close();
    }

    createShortcuts(target, desktopShortcut);
    if (!keepSettings)
        removeConfigFiles();
    if (launchAfter)
        launchApp(target);

    std::fprintf(stderr, "Installed to %s\n", qUtf8Printable(QDir::toNativeSeparators(target)));
    return 0;
}
