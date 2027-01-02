#include "macros_selftest.h"

#include "macroengine.h"

#include <QCoreApplication>
#include <QDir>
#include <QElapsedTimer>
#include <QFile>
#include <QFileInfo>
#include <QList>
#include <QPair>
#include <QStringList>
#include <QTextStream>
#include <QThread>
#include <QVariant>
#include <QVariantList>
#include <QVariantMap>

#include <initializer_list>

namespace {

QString k(const char *text)
{
    return QString::fromUtf8(text);
}

QStringList downKey(const char *key)
{
    return QStringList{k(key) + k(":down")};
}

QStringList upKey(const char *key)
{
    return QStringList{k(key) + k(":up")};
}

QStringList tapKey(const char *key)
{
    return QStringList{k(key) + k(":down"), k(key) + k(":up")};
}

QStringList join(std::initializer_list<QStringList> parts)
{
    QStringList out;
    for (const QStringList &part : parts)
        out += part;
    return out;
}

QString formatList(const QStringList &list)
{
    return list.isEmpty() ? k("(none)") : list.join(k(", "));
}

void settle(int ms = 0)
{
    if (ms <= 0) {
        QCoreApplication::processEvents();
        return;
    }
    int elapsed = 0;
    while (elapsed < ms) {
        const int slice = qMin(5, ms - elapsed);
        QThread::msleep(static_cast<unsigned long>(slice));
        elapsed += slice;
        QCoreApplication::processEvents();
    }
    QCoreApplication::processEvents();
}

void simDown(MacroEngine &engine, const char *key)
{
    engine.simulateKey(k(key), true);
}

void simUp(MacroEngine &engine, const char *key)
{
    engine.simulateKey(k(key), false);
}

void simTap(MacroEngine &engine, const char *key, int holdMs = 4)
{
    simDown(engine, key);
    if (holdMs > 0)
        QThread::msleep(static_cast<unsigned long>(holdMs));
    simUp(engine, key);
}

QStringList takeActions(MacroEngine &engine)
{
    QCoreApplication::processEvents();
    return engine.takeTestActions();
}

QVariantMap baseMacros()
{
    QVariantMap macros;
    macros.insert(k("dragEdit"), QVariantMap{
        {k("enabled"), false}, {k("activationKey"), QString()}, {k("toggleKey"), QString()},
        {k("delayMs"), 0}, {k("stylesEnabled"), false}, {k("styleKey"), QString()},
        {k("styleWhen"), k("before")}, {k("styleDelayMs"), 0},
        {k("editKey"), QString()}, {k("selectKey"), QString()}
    });
    macros.insert(k("singleEdit"), QVariantMap{
        {k("enabled"), false}, {k("activationKey"), QString()}, {k("toggleKey"), QString()},
        {k("delayMs"), 0}, {k("editKey"), QString()}, {k("selectKey"), QString()}
    });
    macros.insert(k("doubleEdit"), QVariantMap{
        {k("enabled"), false}, {k("activationKey"), QString()}, {k("toggleKey"), QString()},
        {k("delayMs"), 0}, {k("chainDelayMs"), 0},
        {k("editKey"), QString()}, {k("selectKey"), QString()}
    });
    macros.insert(k("simpleEdit"), QVariantMap{
        {k("enabled"), false}, {k("activationKey"), QString()}, {k("toggleKey"), QString()},
        {k("delayMs"), 0}, {k("editKey"), QString()}
    });
    macros.insert(k("instantBuild"), QVariantMap{
        {k("enabled"), false}, {k("toggleKey"), QString()}, {k("placeKey"), QString()}
    });
    macros.insert(k("prefire"), QVariantMap{
        {k("enabled"), false}, {k("activationKey"), QString()}, {k("toggleKey"), QString()},
        {k("delayMs"), 0}, {k("shootKey"), QString()}, {k("wallKey"), QString()},
        {k("placeKey"), QString()}
    });
    macros.insert(k("wallRetake"), QVariantMap{
        {k("enabled"), false}, {k("activationKey"), QString()}, {k("toggleKey"), QString()},
        {k("shootKey"), QString()}, {k("wallKey"), QString()}, {k("placeKey"), QString()}
    });
    macros.insert(k("clickSprint"), QVariantMap{
        {k("enabled"), false}, {k("toggleKey"), QString()}, {k("delayMs"), 0},
        {k("shootKey"), QString()}, {k("sprintKey"), QString()}
    });
    macros.insert(k("zennMantle"), QVariantMap{
        {k("enabled"), false}, {k("activationKey"), QString()}, {k("toggleKey"), QString()},
        {k("mode"), k("stair")}, {k("spaceDelayMs"), 0}, {k("floorDelayMs"), 0},
        {k("stairKey"), QString()}, {k("rotateKey"), QString()}, {k("wallKey"), QString()},
        {k("floorKey"), QString()}, {k("placeKey"), QString()}, {k("jumpKey"), QString()}
    });
    macros.insert(k("crouchPeek"), QVariantMap{
        {k("enabled"), false}, {k("toggleKey"), QString()}, {k("delayMs"), 0},
        {k("shootKey"), QString()}, {k("crouchKey"), QString()}
    });
    macros.insert(k("antiAim"), QVariantMap{
        {k("enabled"), false}, {k("activationKey"), QString()}, {k("toggleKey"), QString()},
        {k("delayMs"), 0}, {k("crouchKey"), QString()}
    });
    macros.insert(k("weaponPullout"), QVariantMap{
        {k("enabled"), false}, {k("toggleKey"), QString()}, {k("styleKey"), QString()},
        {k("styleWhen"), k("before")}, {k("delayMs"), 0}, {k("editKey"), QString()}
    });
    macros.insert(k("fastHeal"), QVariantMap{
        {k("enabled"), false}, {k("activationKey"), QString()}, {k("toggleKey"), QString()},
        {k("delayMs"), 0}, {k("utilKey"), QString()}, {k("shootKey"), QString()}
    });
    macros.insert(k("pickup"), QVariantMap{
        {k("enabled"), false}, {k("activationKey"), QString()}, {k("toggleKey"), QString()},
        {k("mode"), k("hold")}, {k("delayMs"), 0}, {k("interactKey"), QString()}
    });
    macros.insert(k("ownCombo"), QVariantMap{
        {k("combos"), QVariantList{}}
    });
    return macros;
}

void setMacro(QVariantMap &macros, const char *id, const QVariantMap &fields)
{
    QVariantMap macro = macros.value(k(id)).toMap();
    for (auto it = fields.constBegin(); it != fields.constEnd(); ++it)
        macro.insert(it.key(), it.value());
    macros.insert(k(id), macro);
}

QVariantMap rootConfig(const QVariantMap &macros, bool running)
{
    QVariantMap root;
    root.insert(k("running"), running);
    root.insert(k("macros"), macros);
    return root;
}

QVariantMap stepMap(const char *key, int delayMs)
{
    return QVariantMap{{k("key"), k(key)}, {k("delayMs"), delayMs}};
}

QVariantMap comboMap(const char *id, const char *name, bool enabled,
                     const char *activationKey, const char *toggleKey,
                     const QVariantList &steps)
{
    return QVariantMap{
        {k("id"), k(id)}, {k("name"), k(name)}, {k("enabled"), enabled},
        {k("activationKey"), k(activationKey)}, {k("toggleKey"), k(toggleKey)},
        {k("steps"), steps}
    };
}

class Runner
{
public:
    explicit Runner(const QString &logPath)
    {
        if (!logPath.isEmpty()) {
            QDir().mkpath(QFileInfo(logPath).absolutePath());
            m_file.setFileName(logPath);
            m_file.open(QIODevice::WriteOnly | QIODevice::Text);
        }
    }

    ~Runner()
    {
        if (m_file.isOpen())
            m_file.close();
    }

    void pass(const QString &name)
    {
        ++m_total;
        ++m_passed;
        writeLine(k("PASS ") + name);
    }

    void fail(const QString &name, const QString &detail)
    {
        ++m_total;
        writeLine(k("FAIL ") + name + (detail.isEmpty() ? QString() : k(": ") + detail));
    }

    bool expect(const QString &name, bool ok, const QString &detail = QString())
    {
        if (ok)
            pass(name);
        else
            fail(name, detail.isEmpty() ? k("condition failed") : detail);
        return ok;
    }

    bool expectActions(const QString &name, const QStringList &actual, const QStringList &expected)
    {
        if (actual == expected) {
            pass(name);
            return true;
        }
        fail(name, k("expected [") + formatList(expected) + k("] actual [")
                       + formatList(actual) + k("]"));
        return false;
    }

    int finish()
    {
        writeLine(k("SUMMARY ") + QString::number(m_passed) + k("/") + QString::number(m_total));
        if (m_file.isOpen())
            m_file.flush();
        return (m_total > 0 && m_passed == m_total) ? 0 : 1;
    }

private:
    void writeLine(const QString &line)
    {
        QTextStream out(stdout);
        out << line << Qt::endl;
        if (m_file.isOpen()) {
            QTextStream fileOut(&m_file);
            fileOut << line << Qt::endl;
            fileOut.flush();
        }
    }

    QFile m_file;
    int m_passed = 0;
    int m_total = 0;
};

bool hasEvent(const QList<QPair<QString, bool>> &events, const char *id, bool enabled)
{
    for (int i = events.size() - 1; i >= 0; --i) {
        if (events.at(i).first == k(id)) {
            // Only the latest event for this id matters.
            return events.at(i).second == enabled;
        }
    }
    return false;
}

} // namespace

int runMacroSelfTest(const QString &logPath)
{
    Runner runner(logPath);

    // ——— 1. Key parsing across keyboard, mouse buttons and wheel ———
    {
        const char *keys[] = {
            "F", "Q", "1", "Tab", "Space", "LShift", "LeftCtrl", "L Alt", "Up",
            "LMB", "RMB", "MMB", "M4", "M5", "Wheel Up", "Wheel Down",
            "F1", "F12", "F24", "Enter", "Backspace", "CapsLock", "Delete", "Home",
            "PgDn", "Left", "Down", "Right", "RShift", "RightCtrl", "R Alt",
            "-", "=", "[", "]", "\\", ";", "'", ",", ".", "/", "`"
        };
        QStringList failures;
        for (const char *key : keys) {
            QVariantMap macros = baseMacros();
            setMacro(macros, "singleEdit", QVariantMap{
                {k("enabled"), true}, {k("activationKey"), k("End")}, {k("delayMs"), 0},
                {k("editKey"), k(key)}, {k("selectKey"), k("P")}
            });
            MacroEngine engine(nullptr, true);
            engine.apply(rootConfig(macros, true));
            simDown(engine, "End");
            QThread::msleep(3);
            simUp(engine, "End");
            settle(28);
            const QStringList actual = takeActions(engine);
            const QStringList expected = join({tapKey(key), tapKey("P")});
            if (actual != expected) {
                failures << k(key) + k(" -> expected [") + formatList(expected)
                                + k("] actual [") + formatList(actual) + k("]");
            }
        }
        runner.expect(k("key parsing across ") + QString::number(int(sizeof(keys) / sizeof(keys[0]))) + k(" keys"),
                      failures.isEmpty(), failures.join(k("; ")));
    }

    // ——— 1b. Key aliases resolve to canonical names ———
    {
        const struct { const char *alias; const char *canonical; } aliases[] = {
            { "escape", "Esc" }, { "return", "Enter" }, { "control", "LeftCtrl" },
            { "mouse4", "M4" }, { "wheelup", "Wheel Up" }, { "scrollDown", "Wheel Down" }
        };
        QStringList failures;
        for (const auto &alias : aliases) {
            QVariantMap macros = baseMacros();
            setMacro(macros, "singleEdit", QVariantMap{
                {k("enabled"), true}, {k("activationKey"), k("CapsLock")}, {k("delayMs"), 0},
                {k("editKey"), QString::fromLatin1(alias.alias)}, {k("selectKey"), k("P")}
            });
            MacroEngine engine(nullptr, true);
            engine.apply(rootConfig(macros, true));
            simTap(engine, "CapsLock");
            settle(28);
            const QStringList actual = takeActions(engine);
            const QStringList expected = join({tapKey(alias.canonical), tapKey("P")});
            if (actual != expected) {
                failures << QString::fromLatin1(alias.alias) + k(" -> expected [") + formatList(expected)
                                + k("] actual [") + formatList(actual) + k("]");
            }
        }
        runner.expect(k("key aliases resolve to canonical keys"), failures.isEmpty(), failures.join(k("; ")));
    }

    // ——— 2. Toggle key, disabled macro ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "singleEdit", QVariantMap{
            {k("enabled"), false}, {k("activationKey"), k("End")}, {k("toggleKey"), k("F9")},
            {k("delayMs"), 0}, {k("editKey"), k("F")}, {k("selectKey"), k("P")}
        });
        MacroEngine engine(nullptr, true);
        QList<QPair<QString, bool>> events;
        QObject::connect(&engine, &MacroEngine::macroEnabledChanged, &engine,
                         [&events](const QString &id, bool enabled) {
                             events.append(qMakePair(id, enabled));
                         });
        engine.apply(rootConfig(macros, true));

        simTap(engine, "End");
        settle(25);
        runner.expectActions(k("disabled macro ignores activation"), takeActions(engine), {});

        simTap(engine, "F9");
        settle(15);
        runner.expect(k("toggle key enables macro and reports it"),
                      hasEvent(events, "singleEdit", true),
                      k("no enabled event for singleEdit"));

        simTap(engine, "End");
        settle(30);
        runner.expectActions(k("toggle-enabled macro runs"), takeActions(engine),
                             join({tapKey("F"), tapKey("P")}));

        simTap(engine, "F9");
        settle(15);
        runner.expect(k("toggle key disables macro"),
                      hasEvent(events, "singleEdit", false),
                      k("no disabled event for singleEdit"));

        simTap(engine, "End");
        settle(25);
        runner.expectActions(k("disabled again ignores activation"), takeActions(engine), {});
    }

    // ——— 3. Pause and capture mode ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "singleEdit", QVariantMap{
            {k("enabled"), true}, {k("activationKey"), k("End")}, {k("delayMs"), 0},
            {k("editKey"), k("F")}, {k("selectKey"), k("P")}
        });
        MacroEngine engine(nullptr, true);
        engine.apply(rootConfig(macros, false));
        simTap(engine, "End");
        settle(25);
        runner.expectActions(k("paused ignores activation"), takeActions(engine), {});

        engine.apply(rootConfig(macros, true));
        engine.setCapturing(true);
        simTap(engine, "End");
        settle(25);
        runner.expectActions(k("capture mode blocks actions"), takeActions(engine), {});

        engine.setCapturing(false);
        simTap(engine, "End");
        settle(30);
        runner.expectActions(k("macro runs after capture ends"), takeActions(engine),
                             join({tapKey("F"), tapKey("P")}));
    }

    // ——— 4. F8 start and F12 stop-all releases ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "singleEdit", QVariantMap{
            {k("enabled"), true}, {k("activationKey"), k("End")}, {k("delayMs"), 0},
            {k("editKey"), k("F")}, {k("selectKey"), k("P")}
        });
        MacroEngine engine(nullptr, true);
        QList<bool> runningEvents;
        QObject::connect(&engine, &MacroEngine::runningChanged, &engine,
                         [&runningEvents](bool running) { runningEvents.append(running); });
        engine.apply(rootConfig(macros, false));

        simTap(engine, "End");
        settle(20);
        runner.expectActions(k("paused before F8"), takeActions(engine), {});

        simTap(engine, "F8");
        settle(15);
        runner.expect(k("F8 starts running"),
                      !runningEvents.isEmpty() && runningEvents.last(),
                      k("runningChanged(true) was not emitted"));

        simTap(engine, "End");
        settle(30);
        runner.expectActions(k("F8 then activation runs"), takeActions(engine),
                             join({tapKey("F"), tapKey("P")}));

        QVariantMap buildMacros = macros;
        setMacro(buildMacros, "instantBuild", QVariantMap{
            {k("enabled"), true}, {k("placeKey"), k("E")}
        });
        engine.apply(rootConfig(buildMacros, true));
        settle(35);
        runner.expectActions(k("instant build holds place"), takeActions(engine), downKey("E"));

        simTap(engine, "F12");
        settle(25);
        runner.expectActions(k("F12 releases held outputs"), takeActions(engine), upKey("E"));
        runner.expect(k("F12 stops running"),
                      !runningEvents.isEmpty() && !runningEvents.last(),
                      k("runningChanged(false) was not emitted"));

        simTap(engine, "End");
        settle(20);
        runner.expectActions(k("F12 stops macros"), takeActions(engine), {});
    }

    // ——— 5. Drag edit: style before ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "dragEdit", QVariantMap{
            {k("enabled"), true}, {k("activationKey"), k("CapsLock")},
            {k("delayMs"), 18}, {k("stylesEnabled"), true}, {k("styleKey"), k("Q")},
            {k("styleWhen"), k("before")}, {k("styleDelayMs"), 12},
            {k("editKey"), k("F")}, {k("selectKey"), k("P")}
        });
        MacroEngine engine(nullptr, true);
        engine.apply(rootConfig(macros, true));
        simDown(engine, "CapsLock");
        settle(90);
        runner.expectActions(k("drag edit before style"), takeActions(engine),
                             join({tapKey("Q"), tapKey("F"), downKey("P")}));
        settle(20);
        runner.expectActions(k("drag edit before holds select"), takeActions(engine), {});
        simUp(engine, "CapsLock");
        settle(25);
        runner.expectActions(k("drag edit releases select"), takeActions(engine), upKey("P"));
    }

    // ——— 6. Drag edit: style after ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "dragEdit", QVariantMap{
            {k("enabled"), true}, {k("activationKey"), k("CapsLock")},
            {k("delayMs"), 15}, {k("stylesEnabled"), true}, {k("styleKey"), k("Q")},
            {k("styleWhen"), k("after")}, {k("styleDelayMs"), 25},
            {k("editKey"), k("F")}, {k("selectKey"), k("P")}
        });
        MacroEngine engine(nullptr, true);
        engine.apply(rootConfig(macros, true));
        simDown(engine, "CapsLock");
        settle(90);
        runner.expectActions(k("drag edit after style"), takeActions(engine),
                             join({tapKey("F"), downKey("P")}));
        settle(20);
        runner.expectActions(k("drag edit after holds select"), takeActions(engine), {});
        simUp(engine, "CapsLock");
        settle(70);
        runner.expectActions(k("drag edit after releases and equips style"), takeActions(engine),
                             join({upKey("P"), tapKey("Q")}));
    }

    // ——— 7. Single edit ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "singleEdit", QVariantMap{
            {k("enabled"), true}, {k("activationKey"), k("CapsLock")}, {k("delayMs"), 12},
            {k("editKey"), k("F")}, {k("selectKey"), k("P")}
        });
        MacroEngine engine(nullptr, true);
        engine.apply(rootConfig(macros, true));
        simDown(engine, "CapsLock");
        settle(55);
        simUp(engine, "CapsLock");
        settle(10);
        runner.expectActions(k("single edit runs once per press"), takeActions(engine),
                             join({tapKey("F"), tapKey("P")}));
        settle(30);
        runner.expectActions(k("single edit does not repeat"), takeActions(engine), {});
    }

    // ——— 8. Rapid edit ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "doubleEdit", QVariantMap{
            {k("enabled"), true}, {k("activationKey"), k("CapsLock")},
            {k("delayMs"), 10}, {k("chainDelayMs"), 12},
            {k("editKey"), k("F")}, {k("selectKey"), k("P")}
        });
        MacroEngine engine(nullptr, true);
        engine.apply(rootConfig(macros, true));
        simDown(engine, "CapsLock");
        settle(120);
        simUp(engine, "CapsLock");
        settle(45);
        const QStringList actions = takeActions(engine);
        const int editDowns = actions.count(k("F:down"));
        const int selectDowns = actions.count(k("P:down"));
        const bool prefixOk = actions.size() >= 4
                && actions.at(0) == k("F:down") && actions.at(1) == k("F:up")
                && actions.at(2) == k("P:down") && actions.at(3) == k("P:up");
        runner.expect(k("rapid edit repeats single edit while held"),
                      editDowns >= 2 && selectDowns >= 2 && prefixOk,
                      k("F:down=") + QString::number(editDowns) + k(" P:down=")
                              + QString::number(selectDowns) + k(" actions=[") + formatList(actions) + k("]"));
        settle(55);
        runner.expectActions(k("rapid edit stops after release"), takeActions(engine), {});
    }

    // ——— 9. Simple edit ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "simpleEdit", QVariantMap{
            {k("enabled"), true}, {k("activationKey"), k("CapsLock")},
            {k("delayMs"), 12}, {k("editKey"), k("F")}
        });
        MacroEngine engine(nullptr, true);
        engine.apply(rootConfig(macros, true));
        simDown(engine, "CapsLock");
        settle(95);
        simUp(engine, "CapsLock");
        settle(35);
        const QStringList actions = takeActions(engine);
        const int taps = actions.count(k("F:down"));
        bool onlyEditKey = true;
        for (const QString &action : actions) {
            if (action != k("F:down") && action != k("F:up"))
                onlyEditKey = false;
        }
        runner.expect(k("simple edit spams building edit while held"),
                      taps >= 2 && onlyEditKey,
                      k("F:down=") + QString::number(taps) + k(" actions=[") + formatList(actions) + k("]"));
        settle(55);
        runner.expectActions(k("simple edit stops after release"), takeActions(engine), {});
    }

    // ——— 10. Instant build ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "instantBuild", QVariantMap{
            {k("enabled"), true}, {k("toggleKey"), k("F9")}, {k("placeKey"), k("E")}
        });
        MacroEngine engine(nullptr, true);
        engine.apply(rootConfig(macros, true));
        settle(35);
        runner.expectActions(k("instant build holds place building"), takeActions(engine), downKey("E"));

        simTap(engine, "F9");
        settle(25);
        runner.expectActions(k("instant build releases on toggle"), takeActions(engine), upKey("E"));

        simTap(engine, "F9");
        settle(25);
        runner.expectActions(k("instant build holds again"), takeActions(engine), downKey("E"));

        engine.apply(rootConfig(macros, false));
        settle(25);
        runner.expectActions(k("instant build releases on pause"), takeActions(engine), upKey("E"));

        QVariantMap mouseOnly = macros;
        setMacro(mouseOnly, "instantBuild", QVariantMap{
            {k("enabled"), true}, {k("placeKey"), QString()}
        });
        engine.apply(rootConfig(mouseOnly, true));
        settle(30);
        runner.expectActions(k("instant build without keyboard place does nothing"),
                             takeActions(engine), {});
    }

    // ——— 11. Prefire ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "prefire", QVariantMap{
            {k("enabled"), true}, {k("activationKey"), k("CapsLock")}, {k("delayMs"), 80},
            {k("shootKey"), k("LMB")}, {k("wallKey"), k("M4")}, {k("placeKey"), k("RMB")}
        });
        MacroEngine engine(nullptr, true);
        engine.apply(rootConfig(macros, true));
        simDown(engine, "CapsLock");
        settle(4);
        simUp(engine, "CapsLock");
        settle(12);
        const QStringList early = takeActions(engine);
        bool noWallYet = !early.contains(k("M4:down")) && !early.contains(k("RMB:down"));
        bool earlyAllowed = true;
        for (const QString &action : early) {
            if (action != k("LMB:down") && action != k("LMB:up"))
                earlyAllowed = false;
        }
        runner.expect(k("prefire waits for shoot-to-wall delay"), noWallYet && earlyAllowed,
                      k("early actions=[") + formatList(early) + k("]"));

        settle(130);
        const QStringList late = takeActions(engine);
        runner.expectActions(k("prefire shoots, then wall, then places"), early + late,
                             join({tapKey("LMB"), tapKey("M4"), tapKey("RMB")}));
    }

    // ——— 12. Wall retake ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "wallRetake", QVariantMap{
            {k("enabled"), true}, {k("activationKey"), k("CapsLock")},
            {k("shootKey"), k("LMB")}, {k("wallKey"), k("M4")}, {k("placeKey"), k("RMB")}
        });
        MacroEngine engine(nullptr, true);
        engine.apply(rootConfig(macros, true));

        simTap(engine, "CapsLock");
        settle(12);
        simDown(engine, "LMB");
        settle(30);
        runner.expectActions(k("wall retake holds place when shoot is pressed"),
                             takeActions(engine), downKey("RMB"));
        simUp(engine, "LMB");
        settle(30);
        runner.expectActions(k("wall retake taps wall and releases place on shoot up"),
                             takeActions(engine), join({tapKey("M4"), upKey("RMB")}));

        simDown(engine, "LMB");
        settle(10);
        simTap(engine, "CapsLock");
        settle(25);
        runner.expectActions(k("wall retake arms while shoot is already held"),
                             takeActions(engine), downKey("RMB"));
        simUp(engine, "LMB");
        settle(25);
        runner.expectActions(k("wall retake completes from pre-held shoot"),
                             takeActions(engine), join({tapKey("M4"), upKey("RMB")}));
    }

    // ——— 13. Click sprint ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "clickSprint", QVariantMap{
            {k("enabled"), true}, {k("delayMs"), 70},
            {k("shootKey"), k("LMB")}, {k("sprintKey"), k("LShift")}
        });
        MacroEngine engine(nullptr, true);
        engine.apply(rootConfig(macros, true));
        simDown(engine, "LMB");
        settle(15);
        runner.expectActions(k("click sprint waits before tapping sprint"), takeActions(engine), {});
        settle(95);
        runner.expectActions(k("click sprint taps sprint after shoot delay"),
                             takeActions(engine), tapKey("LShift"));
        simUp(engine, "LMB");
        settle(20);
        runner.expectActions(k("click sprint release is quiet"), takeActions(engine), {});
    }

    // ——— 14. Crouch peek ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "crouchPeek", QVariantMap{
            {k("enabled"), true}, {k("delayMs"), 65},
            {k("shootKey"), k("LMB")}, {k("crouchKey"), k("LeftCtrl")}
        });
        MacroEngine engine(nullptr, true);
        engine.apply(rootConfig(macros, true));
        simDown(engine, "LMB");
        settle(14);
        const QStringList early = takeActions(engine);
        bool earlyAllowed = true;
        for (const QString &action : early) {
            if (action != k("LeftCtrl:down") && action != k("LeftCtrl:up")
                    && action != k("LMB:down") && action != k("LMB:up"))
                earlyAllowed = false;
        }
        runner.expect(k("crouch peek crouches before shooting"),
                      earlyAllowed && !early.contains(k("LMB:down")),
                      k("early actions=[") + formatList(early) + k("]"));

        settle(95);
        const QStringList late = takeActions(engine);
        runner.expectActions(k("crouch peek shoots after crouch delay"), early + late,
                             join({tapKey("LeftCtrl"), downKey("LMB")}));
        simUp(engine, "LMB");
        settle(25);
        runner.expectActions(k("crouch peek releases shoot"), takeActions(engine), upKey("LMB"));
    }

    // ——— 15. Anti aim ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "antiAim", QVariantMap{
            {k("enabled"), true}, {k("activationKey"), k("CapsLock")}, {k("toggleKey"), k("F9")},
            {k("delayMs"), 15}, {k("crouchKey"), k("LeftCtrl")}
        });
        MacroEngine engine(nullptr, true);
        engine.apply(rootConfig(macros, true));

        simTap(engine, "CapsLock");
        settle(105);
        const QStringList actions = takeActions(engine);
        const int taps = actions.count(k("LeftCtrl:down"));
        bool onlyCrouch = true;
        for (const QString &action : actions) {
            if (action != k("LeftCtrl:down") && action != k("LeftCtrl:up"))
                onlyCrouch = false;
        }
        runner.expect(k("anti aim spams crouch while activation is on"),
                      taps >= 2 && onlyCrouch,
                      k("LeftCtrl:down=") + QString::number(taps) + k(" actions=[")
                              + formatList(actions) + k("]"));

        simTap(engine, "CapsLock");
        settle(35);
        takeActions(engine);
        settle(55);
        runner.expectActions(k("anti aim stops on second activation"), takeActions(engine), {});

        simTap(engine, "CapsLock");
        settle(55);
        takeActions(engine);
        simTap(engine, "F9");
        settle(35);
        takeActions(engine);
        settle(55);
        runner.expectActions(k("anti aim stops when macro is disabled"), takeActions(engine), {});
    }

    // ——— 16. Zenn mantle: stair ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "zennMantle", QVariantMap{
            {k("enabled"), true}, {k("activationKey"), k("CapsLock")}, {k("toggleKey"), k("F9")},
            {k("mode"), k("stair")}, {k("spaceDelayMs"), 15}, {k("floorDelayMs"), 20},
            {k("stairKey"), k("M5")}, {k("rotateKey"), k("T")}, {k("wallKey"), k("M4")},
            {k("floorKey"), k("X")}, {k("placeKey"), k("RMB")}, {k("jumpKey"), k("Space")}
        });
        MacroEngine engine(nullptr, true);
        engine.apply(rootConfig(macros, true));

        simTap(engine, "CapsLock");
        settle(110);
        const QStringList actions = takeActions(engine);
        const QStringList prefix = join({tapKey("M5"), tapKey("T"), downKey("RMB")});
        const bool prefixOk = actions.size() >= prefix.size() && actions.mid(0, prefix.size()) == prefix;
        const bool noWallOrFloor = !actions.contains(k("M4:down")) && !actions.contains(k("X:down"));
        const bool jumpsOk = actions.count(k("Space:down")) >= 2;
        const bool rotateOnce = actions.count(k("T:down")) == 1;
        const bool stillHoldingPlace = !actions.contains(k("RMB:up"));
        runner.expect(k("zenn mantle stair places stair, rotates once, holds place and spams jump"),
                      prefixOk && noWallOrFloor && jumpsOk && rotateOnce && stillHoldingPlace,
                      k("actions=[") + formatList(actions) + k("]"));

        simTap(engine, "CapsLock");
        settle(35);
        const QStringList stopActions = takeActions(engine);
        runner.expect(k("zenn mantle stair stops and releases place"),
                      stopActions.contains(k("RMB:up")),
                      k("stop actions=[") + formatList(stopActions) + k("]"));
        settle(45);
        runner.expectActions(k("zenn mantle stair stops jump spam"), takeActions(engine), {});
    }

    // ——— 17. Zenn mantle: wall / floor ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "zennMantle", QVariantMap{
            {k("enabled"), true}, {k("activationKey"), k("CapsLock")}, {k("toggleKey"), k("F9")},
            {k("mode"), k("wallFloor")}, {k("spaceDelayMs"), 15}, {k("floorDelayMs"), 20},
            {k("stairKey"), k("M5")}, {k("rotateKey"), k("T")}, {k("wallKey"), k("M4")},
            {k("floorKey"), k("X")}, {k("placeKey"), k("RMB")}, {k("jumpKey"), k("Space")}
        });
        MacroEngine engine(nullptr, true);
        engine.apply(rootConfig(macros, true));

        simTap(engine, "CapsLock");
        settle(145);
        const QStringList actions = takeActions(engine);
        const int placeIdx = actions.indexOf(k("RMB:down"));
        const int wallIdx = actions.indexOf(k("M4:down"));
        const int floorIdx = actions.indexOf(k("X:down"));
        const bool orderOk = placeIdx >= 0 && wallIdx > placeIdx && floorIdx > wallIdx;
        QStringList buildOrder;
        for (const QString &action : actions) {
            if (action == k("M4:down"))
                buildOrder << k("W");
            else if (action == k("X:down"))
                buildOrder << k("F");
        }
        bool alternates = buildOrder.size() >= 2;
        for (int i = 1; i < buildOrder.size(); ++i) {
            if (buildOrder.at(i) == buildOrder.at(i - 1))
                alternates = false;
        }
        const bool tapsOk = actions.count(k("M4:down")) >= 2
                && actions.count(k("X:down")) >= 2
                && actions.count(k("Space:down")) >= 2;
        const bool stillHoldingPlace = !actions.contains(k("RMB:up"));
        runner.expect(k("zenn mantle wall/floor runs build and jump timelines together"),
                      orderOk && alternates && tapsOk && stillHoldingPlace,
                      k("actions=[") + formatList(actions) + k("]"));

        simTap(engine, "CapsLock");
        settle(35);
        const QStringList stopActions = takeActions(engine);
        runner.expect(k("zenn mantle wall/floor stops and releases place"),
                      stopActions.contains(k("RMB:up")),
                      k("stop actions=[") + formatList(stopActions) + k("]"));
        settle(45);
        runner.expectActions(k("zenn mantle wall/floor stops both loops"), takeActions(engine), {});
    }

    // ——— 18. Weapon pullout: before ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "weaponPullout", QVariantMap{
            {k("enabled"), true}, {k("styleKey"), k("Q")}, {k("styleWhen"), k("before")},
            {k("delayMs"), 40}, {k("editKey"), k("F")}
        });
        MacroEngine engine(nullptr, true);
        engine.apply(rootConfig(macros, true));
        simDown(engine, "F");
        settle(10);
        const QStringList early = takeActions(engine);
        bool earlyAllowed = true;
        for (const QString &action : early) {
            if (action != k("Q:down") && action != k("Q:up"))
                earlyAllowed = false;
        }
        runner.expect(k("weapon pullout before waits before edit"),
                      earlyAllowed && !early.contains(k("F:down")) && !early.contains(k("F:up")),
                      k("early actions=[") + formatList(early) + k("]"));

        settle(85);
        const QStringList late = takeActions(engine);
        runner.expectActions(k("weapon pullout before equips then edits"), early + late,
                             join({tapKey("Q"), downKey("F")}));
        simUp(engine, "F");
        settle(25);
        runner.expectActions(k("weapon pullout releases edit"), takeActions(engine), upKey("F"));
    }

    // ——— 19. Weapon pullout: after ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "weaponPullout", QVariantMap{
            {k("enabled"), true}, {k("styleKey"), k("Q")}, {k("styleWhen"), k("after")},
            {k("delayMs"), 55}, {k("editKey"), k("F")}
        });
        MacroEngine engine(nullptr, true);
        engine.apply(rootConfig(macros, true));
        simDown(engine, "F");
        settle(14);
        runner.expectActions(k("weapon pullout after waits before style"), takeActions(engine), {});
        settle(85);
        runner.expectActions(k("weapon pullout after taps style after edit"),
                             takeActions(engine), tapKey("Q"));
        simUp(engine, "F");
        settle(20);
        runner.expectActions(k("weapon pullout after lets edit release pass"),
                             takeActions(engine), {});
    }

    // ——— 20. Fast heal ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "fastHeal", QVariantMap{
            {k("enabled"), true}, {k("activationKey"), k("CapsLock")}, {k("delayMs"), 75},
            {k("utilKey"), k("Z")}, {k("shootKey"), k("LMB")}
        });
        MacroEngine engine(nullptr, true);
        engine.apply(rootConfig(macros, true));
        simDown(engine, "CapsLock");
        settle(3);
        simUp(engine, "CapsLock");
        settle(12);
        const QStringList early = takeActions(engine);
        bool earlyAllowed = true;
        for (const QString &action : early) {
            if (action != k("Z:down") && action != k("Z:up"))
                earlyAllowed = false;
        }
        runner.expect(k("fast heal waits before shooting"),
                      earlyAllowed && !early.contains(k("LMB:down")),
                      k("early actions=[") + formatList(early) + k("]"));

        settle(110);
        const QStringList late = takeActions(engine);
        runner.expectActions(k("fast heal selects util then shoots"), early + late,
                             join({tapKey("Z"), tapKey("LMB")}));
    }

    // ——— 21. Pickup: hold ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "pickup", QVariantMap{
            {k("enabled"), true}, {k("activationKey"), k("CapsLock")}, {k("mode"), k("hold")},
            {k("delayMs"), 15}, {k("interactKey"), k("E")}
        });
        MacroEngine engine(nullptr, true);
        engine.apply(rootConfig(macros, true));
        simDown(engine, "CapsLock");
        settle(90);
        const QStringList actions = takeActions(engine);
        bool onlyInteract = true;
        for (const QString &action : actions) {
            if (action != k("E:down") && action != k("E:up"))
                onlyInteract = false;
        }
        runner.expect(k("pickup hold repeats interact while activation is held"),
                      actions.count(k("E:down")) >= 2 && onlyInteract,
                      k("actions=[") + formatList(actions) + k("]"));
        simUp(engine, "CapsLock");
        settle(35);
        takeActions(engine);
        settle(55);
        runner.expectActions(k("pickup hold stops after release"), takeActions(engine), {});
    }

    // ——— 22. Pickup: toggle ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "pickup", QVariantMap{
            {k("enabled"), true}, {k("activationKey"), k("CapsLock")}, {k("mode"), k("toggle")},
            {k("delayMs"), 15}, {k("interactKey"), k("E")}
        });
        MacroEngine engine(nullptr, true);
        engine.apply(rootConfig(macros, true));
        simTap(engine, "CapsLock");
        settle(90);
        const QStringList actions = takeActions(engine);
        runner.expect(k("pickup toggle repeats interact while latched"),
                      actions.count(k("E:down")) >= 2,
                      k("actions=[") + formatList(actions) + k("]"));
        simTap(engine, "CapsLock");
        settle(35);
        takeActions(engine);
        settle(55);
        runner.expectActions(k("pickup toggle stops on second press"), takeActions(engine), {});
    }

    // ——— 23. Own combos ———
    {
        QVariantMap macros = baseMacros();
        const QVariantList steps1{stepMap("Q", 40), stepMap("E", 10), stepMap("LMB", 0)};
        const QVariantList steps2{stepMap("Z", 0)};
        setMacro(macros, "ownCombo", QVariantMap{
            {k("combos"), QVariantList{
                comboMap("c1", "Combo One", true, "F6", "F7", steps1),
                comboMap("c2", "Combo Two", false, "F10", "F11", steps2)
            }}
        });
        MacroEngine engine(nullptr, true);
        QList<QPair<QString, bool>> events;
        QObject::connect(&engine, &MacroEngine::macroEnabledChanged, &engine,
                         [&events](const QString &id, bool enabled) {
                             events.append(qMakePair(id, enabled));
                         });
        engine.apply(rootConfig(macros, true));

        // Assert the final ordered sequence: Windows sleep granularity makes
        // intermediate time windows unreliable, but the step order is exact.
        simTap(engine, "F6");
        settle(200);
        runner.expectActions(k("own combo plays recorded sequence with step delays"),
                             takeActions(engine), join({tapKey("Q"), tapKey("E"), tapKey("LMB")}));

        simTap(engine, "F10");
        settle(30);
        runner.expectActions(k("disabled own combo does nothing"), takeActions(engine), {});

        simTap(engine, "F11");
        settle(15);
        runner.expect(k("own combo toggle key enables and reports combo:c2"),
                      hasEvent(events, "combo:c2", true),
                      k("no enabled event for combo:c2"));
        simTap(engine, "F10");
        settle(35);
        runner.expectActions(k("second own combo plays independently"), takeActions(engine),
                             tapKey("Z"));

        simTap(engine, "F7");
        settle(15);
        runner.expect(k("own combo toggle disables combo:c1"),
                      hasEvent(events, "combo:c1", false),
                      k("no disabled event for combo:c1"));
        simTap(engine, "F6");
        settle(35);
        runner.expectActions(k("disabled first own combo does nothing"), takeActions(engine), {});
    }

    // ——— 24. Pause releases held drag select ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "dragEdit", QVariantMap{
            {k("enabled"), true}, {k("activationKey"), k("CapsLock")},
            {k("delayMs"), 5}, {k("editKey"), k("F")}, {k("selectKey"), k("P")}
        });
        MacroEngine engine(nullptr, true);
        engine.apply(rootConfig(macros, true));
        simDown(engine, "CapsLock");
        settle(45);
        runner.expectActions(k("drag edit holds select before pause"), takeActions(engine),
                             join({tapKey("F"), downKey("P")}));
        engine.apply(rootConfig(macros, false));
        settle(30);
        runner.expectActions(k("pausing releases held select"), takeActions(engine), upKey("P"));
    }

    // ——— 25. Empty key bindings are safe ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "prefire", QVariantMap{
            {k("enabled"), true}, {k("activationKey"), k("End")}, {k("delayMs"), 0}
        });
        MacroEngine engine(nullptr, true);
        engine.apply(rootConfig(macros, true));
        simTap(engine, "End");
        settle(30);
        runner.expectActions(k("empty key bindings do nothing"), takeActions(engine), {});
    }

    // ——— 26. stopAll releases held outputs and ends repeated macros ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "instantBuild", QVariantMap{
            {k("enabled"), true}, {k("placeKey"), k("E")}
        });
        MacroEngine engine(nullptr, true);
        engine.apply(rootConfig(macros, true));
        settle(30);
        runner.expectActions(k("stopAll test holds place before stopping"), takeActions(engine), downKey("E"));
        engine.stopAll();
        settle(30);
        runner.expectActions(k("stopAll releases held keys"), takeActions(engine), upKey("E"));
    }

    // ——— 27. Weapon pullout before: quick tap still sends Building Edit ———
    // Uses the final ordered sequence instead of an intermediate time window:
    // hold or tap, the result must be style tap first, then edit tap.
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "weaponPullout", QVariantMap{
            {k("enabled"), true}, {k("styleKey"), k("Q")}, {k("styleWhen"), k("before")},
            {k("delayMs"), 60}, {k("editKey"), k("F")}
        });
        MacroEngine engine(nullptr, true);
        engine.apply(rootConfig(macros, true));
        simDown(engine, "F");
        settle(6);
        simUp(engine, "F");
        settle(180);
        runner.expectActions(k("weapon pullout quick tap equips style first"),
                             takeActions(engine), join({tapKey("Q"), tapKey("F")}));
    }

    // ——— 28. Crouch peek: quick click still sends the shot ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "crouchPeek", QVariantMap{
            {k("enabled"), true}, {k("delayMs"), 55},
            {k("shootKey"), k("LMB")}, {k("crouchKey"), k("LeftCtrl")}
        });
        MacroEngine engine(nullptr, true);
        engine.apply(rootConfig(macros, true));
        simDown(engine, "LMB");
        settle(6);
        simUp(engine, "LMB");
        settle(180);
        runner.expectActions(k("crouch peek quick click crouches first"),
                             takeActions(engine), join({tapKey("LeftCtrl"), tapKey("LMB")}));
    }

    // ——— 29. Wall retake: same-tick down/up still taps wall and releases place ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "wallRetake", QVariantMap{
            {k("enabled"), true}, {k("activationKey"), k("CapsLock")},
            {k("shootKey"), k("LMB")}, {k("wallKey"), k("M4")}, {k("placeKey"), k("RMB")}
        });
        MacroEngine engine(nullptr, true);
        engine.apply(rootConfig(macros, true));
        simTap(engine, "CapsLock");
        settle(10);
        takeActions(engine);
        simDown(engine, "LMB");
        simUp(engine, "LMB");
        settle(30);
        runner.expectActions(k("wall retake fast click holds place, taps wall, releases place"),
                             takeActions(engine), join({downKey("RMB"), tapKey("M4"), upKey("RMB")}));
    }

    // ——— 30. apply cancels in-flight combo playback when steps change ———
    {
        auto comboConfig = [](const QVariantList &steps) {
            QVariantMap macros = baseMacros();
            QVariantMap combo;
            combo.insert(k("id"), k("c1"));
            combo.insert(k("enabled"), true);
            combo.insert(k("activationKey"), k("F6"));
            combo.insert(k("toggleKey"), QString());
            combo.insert(k("steps"), steps);
            macros.insert(k("ownCombo"), QVariantMap{{k("combos"), QVariantList{combo}}});
            return rootConfig(macros, true);
        };
        MacroEngine engine(nullptr, true);
        engine.apply(comboConfig(QVariantList{stepMap("A", 70), stepMap("B", 70), stepMap("C", 70)}));
        simTap(engine, "F6");
        settle(25);
        runner.expectActions(k("combo starts before edit"), takeActions(engine), tapKey("A"));
        engine.apply(comboConfig(QVariantList{stepMap("X", 15)}));
        settle(180);
        runner.expectActions(k("apply cancels in-flight combo when steps change"),
                             takeActions(engine), {});
    }

    // ——— 31. apply turning running off reports runningChanged(false) ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "instantBuild", QVariantMap{
            {k("enabled"), true}, {k("placeKey"), k("E")}
        });
        MacroEngine engine(nullptr, true);
        QList<bool> runningEvents;
        QObject::connect(&engine, &MacroEngine::runningChanged, &engine,
                         [&runningEvents](bool running) { runningEvents.append(running); });
        engine.apply(rootConfig(macros, true));
        settle(25);
        takeActions(engine);
        engine.apply(rootConfig(macros, false));
        settle(25);
        runner.expect(k("apply pausing reports runningChanged(false)"),
                      !runningEvents.isEmpty() && !runningEvents.last(),
                      k("no runningChanged(false) event"));
        simTap(engine, "E");
        settle(15);
        runner.expectActions(k("apply pausing releases held place"), takeActions(engine), upKey("E"));
    }

    // ——— 32. Configured delays are respected: timing lower bounds ———
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "prefire", QVariantMap{
            {k("enabled"), true}, {k("activationKey"), k("CapsLock")}, {k("delayMs"), 80},
            {k("shootKey"), k("LMB")}, {k("wallKey"), k("M4")}, {k("placeKey"), k("RMB")}
        });
        MacroEngine engine(nullptr, true);
        engine.apply(rootConfig(macros, true));
        simTap(engine, "CapsLock");
        QElapsedTimer timer;
        timer.start();
        bool sawWall = false;
        QStringList all;
        while (timer.elapsed() < 400) {
            QThread::msleep(1);
            QCoreApplication::processEvents();
            const QStringList a = engine.takeTestActions();
            all += a;
            if (a.contains(k("M4:down"))) {
                sawWall = true;
                break;
            }
        }
        const qint64 wallAt = timer.elapsed();
        runner.expect(k("prefire 80ms delay timing lower bound"),
                      sawWall && wallAt >= 68,
                      k("wall after ") + QString::number(wallAt) + k("ms actions=[") + formatList(all) + k("]"));
    }
    {
        QVariantMap macros = baseMacros();
        setMacro(macros, "doubleEdit", QVariantMap{
            {k("enabled"), true}, {k("activationKey"), k("CapsLock")},
            {k("delayMs"), 0}, {k("chainDelayMs"), 60},
            {k("editKey"), k("F")}, {k("selectKey"), k("P")}
        });
        MacroEngine engine(nullptr, true);
        engine.apply(rootConfig(macros, true));
        simDown(engine, "CapsLock");
        QElapsedTimer timer;
        timer.start();
        int editDowns = 0;
        qint64 secondAt = -1;
        while (timer.elapsed() < 400) {
            QThread::msleep(1);
            QCoreApplication::processEvents();
            const QStringList a = engine.takeTestActions();
            for (const QString &action : a) {
                if (action == k("F:down")) {
                    ++editDowns;
                    if (editDowns == 2 && secondAt < 0)
                        secondAt = timer.elapsed();
                }
            }
            if (secondAt >= 0)
                break;
        }
        simUp(engine, "CapsLock");
        runner.expect(k("rapid edit chain delay timing lower bound"),
                      secondAt >= 50,
                      k("second edit at ") + QString::number(secondAt) + k("ms"));
        settle(35);
        takeActions(engine);
    }

    return runner.finish();
}
