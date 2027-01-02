#pragma once

#include <QObject>
#include <QString>
#include <QStringList>
#include <QVariantMap>

#include <memory>

// MacroEngine runs the real macros. On Windows it installs global low-level
// keyboard and mouse hooks and sends keys with SendInput. On every platform a
// test mode can drive the same logic through simulateKey() and record the
// actions that would have been injected.
class MacroEngine final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool active READ active NOTIFY activeChanged)

public:
    explicit MacroEngine(QObject *parent = nullptr, bool testMode = false);
    ~MacroEngine() override;

    bool active() const;

    Q_INVOKABLE void apply(const QVariantMap &config);
    Q_INVOKABLE void stopAll();

    // Called by the global hook. Returns true when the key event must be swallowed.
    bool hookKey(int vk, bool down);

    // While the UI captures a new key, the hook lets every key through untouched.
    Q_INVOKABLE void setCapturing(bool on);

    // Test helpers (no hooks, no SendInput, recorded actions).
    Q_INVOKABLE void setTestMode(bool on);
    Q_INVOKABLE void simulateKey(const QString &name, bool down);
    Q_INVOKABLE QStringList takeTestActions();
    Q_INVOKABLE void clearTestActions();
    Q_INVOKABLE bool macroEnabled(const QString &id) const;

signals:
    void activeChanged();
    void runningChanged(bool running);
    void menuToggleRequested();
    void macroEnabledChanged(const QString &macroId, bool enabled);

private:
    struct Impl;
    std::unique_ptr<Impl> d;
};
