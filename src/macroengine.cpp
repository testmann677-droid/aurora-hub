#include "macroengine.h"

#include <QDebug>
#include <QMetaObject>
#include <QStringList>
#include <QVariantList>

#include <algorithm>
#include <atomic>
#include <chrono>
#include <condition_variable>
#include <cstdint>
#include <deque>
#include <functional>
#include <map>
#include <memory>
#include <mutex>
#include <queue>
#include <string>
#include <thread>
#include <utility>
#include <vector>

#ifdef Q_OS_WIN
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#endif

namespace {

using Clock = std::chrono::steady_clock;

// Portable virtual-key values (identical to Win32 VK_* constants).
constexpr int KV_LBUTTON = 0x01;
constexpr int KV_RBUTTON = 0x02;
constexpr int KV_MBUTTON = 0x04;
constexpr int KV_XBUTTON1 = 0x05;
constexpr int KV_XBUTTON2 = 0x06;
constexpr int KV_BACK = 0x08;
constexpr int KV_TAB = 0x09;
constexpr int KV_RETURN = 0x0D;
constexpr int KV_SHIFT = 0x10;
constexpr int KV_CONTROL = 0x11;
constexpr int KV_MENU = 0x12;
constexpr int KV_PAUSE = 0x13;
constexpr int KV_CAPITAL = 0x14;
constexpr int KV_ESCAPE = 0x1B;
constexpr int KV_SPACE = 0x20;
constexpr int KV_PRIOR = 0x21;
constexpr int KV_NEXT = 0x22;
constexpr int KV_END = 0x23;
constexpr int KV_HOME = 0x24;
constexpr int KV_LEFT = 0x25;
constexpr int KV_UP = 0x26;
constexpr int KV_RIGHT = 0x27;
constexpr int KV_DOWN = 0x28;
constexpr int KV_SNAPSHOT = 0x2C;
constexpr int KV_INSERT = 0x2D;
constexpr int KV_DELETE = 0x2E;
constexpr int KV_LWIN = 0x5B;
constexpr int KV_APPS = 0x5D;
constexpr int KV_DIVIDE = 0x6F;
constexpr int KV_F1 = 0x70;
constexpr int KV_F24 = 0x87;
constexpr int KV_NUMLOCK = 0x90;
constexpr int KV_SCROLL = 0x91;
constexpr int KV_LSHIFT = 0xA0;
constexpr int KV_RSHIFT = 0xA1;
constexpr int KV_LCONTROL = 0xA2;
constexpr int KV_RCONTROL = 0xA3;
constexpr int KV_LMENU = 0xA4;
constexpr int KV_RMENU = 0xA5;
constexpr int KV_OEM_1 = 0xBA;      // ;
constexpr int KV_OEM_PLUS = 0xBB;   // =
constexpr int KV_OEM_COMMA = 0xBC;  // ,
constexpr int KV_OEM_MINUS = 0xBD;  // -
constexpr int KV_OEM_PERIOD = 0xBE; // .
constexpr int KV_OEM_2 = 0xBF;      // /
constexpr int KV_OEM_3 = 0xC0;      // `
constexpr int KV_OEM_4 = 0xDB;      // [
constexpr int KV_OEM_5 = 0xDC;      // backslash
constexpr int KV_OEM_6 = 0xDD;      // ]
constexpr int KV_OEM_7 = 0xDE;      // '

// Internal virtual keys for wheel steps (not real Win32 keys).
constexpr int kVkWheelUp = 0x0E01;
constexpr int kVkWheelDown = 0x0E02;

constexpr int KV_F8 = KV_F1 + 7;
constexpr int KV_F12 = KV_F1 + 11;

enum class KeyKind { None, Keyboard, MouseButton, Wheel };

struct Key {
    KeyKind kind = KeyKind::None;
    int vk = 0;
    int mouseData = 0;
};

bool validKey(const Key &k)
{
    return k.kind != KeyKind::None;
}

bool sameKey(const Key &a, const Key &b)
{
    if (a.kind == KeyKind::None || b.kind == KeyKind::None)
        return false;
    return a.kind == b.kind && a.vk == b.vk && a.mouseData == b.mouseData;
}

struct NamedKey {
    const char *name;
    int vk;
};

const NamedKey kNamedKeys[] = {
    { "Tab", KV_TAB }, { "Space", KV_SPACE },
    { "LShift", KV_LSHIFT }, { "RShift", KV_RSHIFT },
    { "LeftCtrl", KV_LCONTROL }, { "RightCtrl", KV_RCONTROL },
    { "L Alt", KV_LMENU }, { "R Alt", KV_RMENU },
    { "Insert", KV_INSERT }, { "Delete", KV_DELETE },
    { "End", KV_END }, { "Home", KV_HOME },
    { "PgUp", KV_PRIOR }, { "PgDn", KV_NEXT },
    { "Up", KV_UP }, { "Down", KV_DOWN }, { "Left", KV_LEFT }, { "Right", KV_RIGHT },
    { "CapsLock", KV_CAPITAL }, { "Enter", KV_RETURN }, { "Backspace", KV_BACK },
    { "Esc", KV_ESCAPE }, { "PrtSc", KV_SNAPSHOT }, { "ScrollLock", KV_SCROLL },
    { "Pause", KV_PAUSE }, { "Num", KV_NUMLOCK }, { "Win", KV_LWIN }, { "Menu", KV_APPS },
    { "-", KV_OEM_MINUS }, { "=", KV_OEM_PLUS }, { "[", KV_OEM_4 }, { "]", KV_OEM_6 },
    { "\\", KV_OEM_5 }, { ";", KV_OEM_1 }, { "'", KV_OEM_7 }, { ",", KV_OEM_COMMA },
    { ".", KV_OEM_PERIOD }, { "/", KV_OEM_2 }, { "`", KV_OEM_3 }
};

Key parseKey(const QString &raw)
{
    const QString trimmed = raw.trimmed();
    if (trimmed.isEmpty())
        return {};

    const QString low = trimmed.toLower();
    if (low == QStringLiteral("lmb") || low == QStringLiteral("leftclick") || low == QStringLiteral("mouse1"))
        return { KeyKind::MouseButton, KV_LBUTTON, 0 };
    if (low == QStringLiteral("rmb") || low == QStringLiteral("rightclick") || low == QStringLiteral("mouse2"))
        return { KeyKind::MouseButton, KV_RBUTTON, 0 };
    if (low == QStringLiteral("mmb") || low == QStringLiteral("middleclick") || low == QStringLiteral("mouse3"))
        return { KeyKind::MouseButton, KV_MBUTTON, 0 };
    if (low == QStringLiteral("m4") || low == QStringLiteral("mouse4") || low == QStringLiteral("xbutton1") || low == QStringLiteral("side1"))
        return { KeyKind::MouseButton, KV_XBUTTON1, 0 };
    if (low == QStringLiteral("m5") || low == QStringLiteral("mouse5") || low == QStringLiteral("xbutton2") || low == QStringLiteral("side2"))
        return { KeyKind::MouseButton, KV_XBUTTON2, 0 };
    if (low == QStringLiteral("wheel up") || low == QStringLiteral("wheelup") || low == QStringLiteral("scrollup"))
        return { KeyKind::Wheel, kVkWheelUp, 0 };
    if (low == QStringLiteral("wheel down") || low == QStringLiteral("wheeldown") || low == QStringLiteral("scrolldown"))
        return { KeyKind::Wheel, kVkWheelDown, 0 };

    QString s = trimmed;
    static const struct { const char *alias; const char *canonical; } kAliases[] = {
        { "escape", "Esc" }, { "return", "Enter" }, { "ent", "Enter" },
        { "back", "Backspace" }, { "caps", "CapsLock" }, { "capslock", "CapsLock" },
        { "ins", "Insert" }, { "del", "Delete" }, { "pgup", "PgUp" }, { "pageup", "PgUp" },
        { "pgdn", "PgDn" }, { "pagedown", "PgDn" }, { "shift", "LShift" }, { "lshift", "LShift" },
        { "rshift", "RShift" }, { "ctrl", "LeftCtrl" }, { "control", "LeftCtrl" },
        { "leftctrl", "LeftCtrl" }, { "lctrl", "LeftCtrl" }, { "left control", "LeftCtrl" },
        { "rctrl", "RightCtrl" }, { "rightctrl", "RightCtrl" }, { "right control", "RightCtrl" },
        { "alt", "L Alt" }, { "lalt", "L Alt" }, { "leftalt", "L Alt" }, { "left alt", "L Alt" },
        { "ralt", "R Alt" }, { "rightalt", "R Alt" }, { "right alt", "R Alt" },
        { "spacebar", "Space" }, { "win", "Win" }, { "windows", "Win" }, { "lwin", "Win" },
        { "prt", "PrtSc" }, { "prtsc", "PrtSc" }, { "printscreen", "PrtSc" },
        { "scr", "ScrollLock" }, { "scrolllock", "ScrollLock" }, { "num", "Num" },
        { "numlock", "Num" }, { "menu", "Menu" }
    };
    for (const auto &a : kAliases) {
        if (low == QLatin1String(a.alias)) {
            s = QString::fromLatin1(a.canonical);
            break;
        }
    }

    if (s.size() == 1) {
        const QChar c = s.at(0).toUpper();
        if ((c >= QLatin1Char('A') && c <= QLatin1Char('Z'))
                || (c >= QLatin1Char('0') && c <= QLatin1Char('9'))) {
            return { KeyKind::Keyboard, c.unicode(), 0 };
        }
        static const struct { QChar ch; int vk; } kPunct[] = {
            { QLatin1Char('-'), KV_OEM_MINUS }, { QLatin1Char('='), KV_OEM_PLUS },
            { QLatin1Char('['), KV_OEM_4 }, { QLatin1Char(']'), KV_OEM_6 },
            { QLatin1Char('\\'), KV_OEM_5 }, { QLatin1Char(';'), KV_OEM_1 },
            { QLatin1Char('\''), KV_OEM_7 }, { QLatin1Char(','), KV_OEM_COMMA },
            { QLatin1Char('.'), KV_OEM_PERIOD }, { QLatin1Char('/'), KV_OEM_2 },
            { QLatin1Char('`'), KV_OEM_3 }
        };
        for (const auto &p : kPunct) {
            if (s.at(0) == p.ch)
                return { KeyKind::Keyboard, p.vk, 0 };
        }
    }

    if (s.size() >= 2 && s.size() <= 3
            && (s.at(0) == QLatin1Char('F') || s.at(0) == QLatin1Char('f'))) {
        bool ok = false;
        const int n = s.mid(1).toInt(&ok);
        if (ok && n >= 1 && n <= 24)
            return { KeyKind::Keyboard, KV_F1 + (n - 1), 0 };
    }

    for (const auto &row : kNamedKeys) {
        if (s.compare(QLatin1String(row.name), Qt::CaseInsensitive) == 0)
            return { KeyKind::Keyboard, row.vk, 0 };
    }
    return {};
}

QString keyName(const Key &key)
{
    if (key.kind == KeyKind::None)
        return QString();
    if (key.kind == KeyKind::Wheel)
        return key.vk == kVkWheelUp ? QStringLiteral("Wheel Up") : QStringLiteral("Wheel Down");
    if (key.kind == KeyKind::MouseButton) {
        switch (key.vk) {
        case KV_LBUTTON: return QStringLiteral("LMB");
        case KV_RBUTTON: return QStringLiteral("RMB");
        case KV_MBUTTON: return QStringLiteral("MMB");
        case KV_XBUTTON1: return QStringLiteral("M4");
        case KV_XBUTTON2: return QStringLiteral("M5");
        default: break;
        }
    }
    if (key.kind == KeyKind::Keyboard) {
        if ((key.vk >= 'A' && key.vk <= 'Z') || (key.vk >= '0' && key.vk <= '9'))
            return QString(QChar(key.vk));
        if (key.vk >= KV_F1 && key.vk <= KV_F24)
            return QStringLiteral("F%1").arg(key.vk - KV_F1 + 1);
        for (const auto &row : kNamedKeys) {
            if (row.vk == key.vk)
                return QString::fromLatin1(row.name);
        }
        return QStringLiteral("VK_%1").arg(QString::number(key.vk, 16).toUpper());
    }
    return QString();
}

#ifdef Q_OS_WIN

bool isExtendedVk(int vk)
{
    switch (vk) {
    case KV_INSERT: case KV_DELETE: case KV_HOME: case KV_END:
    case KV_PRIOR: case KV_NEXT: case KV_LEFT: case KV_RIGHT:
    case KV_UP: case KV_DOWN: case KV_RCONTROL: case KV_RMENU:
    case KV_DIVIDE: case KV_NUMLOCK:
        return true;
    default:
        return false;
    }
}

void sendKeyWindows(const Key &key, bool down)
{
    if (key.kind == KeyKind::None)
        return;

    INPUT in{};
    if (key.kind == KeyKind::Keyboard) {
        const UINT scan = MapVirtualKeyW(static_cast<UINT>(key.vk), MAPVK_VK_TO_VSC);
        in.type = INPUT_KEYBOARD;
        in.ki.wVk = 0;
        in.ki.wScan = static_cast<WORD>(scan);
        in.ki.dwFlags = KEYEVENTF_SCANCODE;
        if (isExtendedVk(key.vk))
            in.ki.dwFlags |= KEYEVENTF_EXTENDEDKEY;
        if (!down)
            in.ki.dwFlags |= KEYEVENTF_KEYUP;
        SendInput(1, &in, sizeof(INPUT));
        return;
    }

    in.type = INPUT_MOUSE;
    if (key.kind == KeyKind::Wheel) {
        if (!down)
            return;
        in.mi.dwFlags = MOUSEEVENTF_WHEEL;
        in.mi.mouseData = key.vk == kVkWheelUp ? WHEEL_DELTA : static_cast<DWORD>(-WHEEL_DELTA);
        SendInput(1, &in, sizeof(INPUT));
        return;
    }

    switch (key.vk) {
    case KV_LBUTTON: in.mi.dwFlags = down ? MOUSEEVENTF_LEFTDOWN : MOUSEEVENTF_LEFTUP; break;
    case KV_RBUTTON: in.mi.dwFlags = down ? MOUSEEVENTF_RIGHTDOWN : MOUSEEVENTF_RIGHTUP; break;
    case KV_MBUTTON: in.mi.dwFlags = down ? MOUSEEVENTF_MIDDLEDOWN : MOUSEEVENTF_MIDDLEUP; break;
    case KV_XBUTTON1:
        in.mi.dwFlags = down ? MOUSEEVENTF_XDOWN : MOUSEEVENTF_XUP;
        in.mi.mouseData = XBUTTON1;
        break;
    case KV_XBUTTON2:
        in.mi.dwFlags = down ? MOUSEEVENTF_XDOWN : MOUSEEVENTF_XUP;
        in.mi.mouseData = XBUTTON2;
        break;
    default:
        return;
    }
    SendInput(1, &in, sizeof(INPUT));
}

#endif

} // namespace

struct MacroEngine::Impl
{
    struct DragCfg {
        bool enabled = false;
        Key activation, toggle;
        int delayMs = 15;
        bool stylesEnabled = false;
        Key styleKey;
        bool styleBefore = true;
        int styleDelayMs = 30;
        Key edit, select;
    };
    struct SingleCfg {
        bool enabled = false;
        Key activation, toggle;
        int delayMs = 18;
        Key edit, select;
    };
    struct DoubleCfg {
        bool enabled = false;
        Key activation, toggle;
        int delayMs = 24;
        int chainDelayMs = 40;
        Key edit, select;
    };
    struct SimpleCfg {
        bool enabled = false;
        Key activation, toggle;
        int delayMs = 12;
        Key edit;
    };
    struct InstantCfg {
        bool enabled = false;
        Key toggle, place;
    };
    struct PrefireCfg {
        bool enabled = false;
        Key activation, toggle;
        int delayMs = 14;
        Key shoot, wall, place;
    };
    struct WallRetakeCfg {
        bool enabled = false;
        Key activation, toggle;
        Key shoot, wall, place;
    };
    struct ClickSprintCfg {
        bool enabled = false;
        Key toggle;
        int delayMs = 10;
        Key shoot, sprint;
    };
    struct ZennCfg {
        bool enabled = false;
        Key activation, toggle;
        bool stairMode = true;
        int spaceDelayMs = 16;
        int floorDelayMs = 20;
        Key stair, rotate, wall, floor, place, jump;
    };
    struct CrouchPeekCfg {
        bool enabled = false;
        Key toggle;
        int delayMs = 10;
        Key shoot, crouch;
    };
    struct AntiAimCfg {
        bool enabled = false;
        Key activation, toggle;
        int delayMs = 20;
        Key crouch;
    };
    struct WeaponCfg {
        bool enabled = false;
        Key toggle;
        Key styleKey;
        bool styleBefore = true;
        int delayMs = 22;
        Key edit;
    };
    struct FastHealCfg {
        bool enabled = false;
        Key activation, toggle;
        int delayMs = 15;
        Key util, shoot;
    };
    struct PickupCfg {
        bool enabled = false;
        Key activation, toggle;
        bool toggleMode = false;
        int delayMs = 20;
        Key interact;
    };
    struct ComboStep {
        Key key;
        int delayMs = 15;
    };
    struct ComboCfg {
        std::string id;
        bool enabled = false;
        Key activation, toggle;
        std::vector<ComboStep> steps;
    };
    struct Cfg {
        DragCfg drag;
        SingleCfg singleEdit;
        DoubleCfg doubleEdit;
        SimpleCfg simpleEdit;
        InstantCfg instant;
        PrefireCfg prefire;
        WallRetakeCfg wallRetake;
        ClickSprintCfg clickSprint;
        ZennCfg zenn;
        CrouchPeekCfg crouchPeek;
        AntiAimCfg antiAim;
        WeaponCfg weapon;
        FastHealCfg fastHeal;
        PickupCfg pickup;
        std::vector<ComboCfg> combos;
        Key pauseKey;
        Key menuKey;
    };

    MacroEngine *engine = nullptr;

    mutable std::mutex mutex;
    std::condition_variable cv;

    Cfg cfg;
    bool running = false;

    std::atomic<bool> capturing{ false };
    std::atomic<bool> testMode{ false };
    std::atomic<bool> quit{ false };
    std::atomic<bool> enabledAny{ false };

    // ——— Scheduler ———
    struct Task {
        Clock::time_point due;
        uint64_t seq = 0;
        std::function<void()> fn;
    };
    struct TaskCmp {
        bool operator()(const Task &a, const Task &b) const
        {
            if (a.due != b.due)
                return a.due > b.due;
            return a.seq > b.seq;
        }
    };
    std::priority_queue<Task, std::vector<Task>, TaskCmp> tasks;
    uint64_t taskSeq = 0;
    bool shutdownReleased = false;

    // ——— Test actions ———
    QStringList testActions;

    // ——— Output injection queue ———
    // SendInput is slow and can synchronously wait on low-level hook dispatch.
    // Never call it while holding `mutex`: the hook thread needs that mutex to
    // process physical input. The worker enqueues actions here and a dedicated
    // sender thread injects them in FIFO order without any state lock held.
    struct OutAction {
        Key key;
        bool down = false;
    };
    std::mutex outMutex;
    std::condition_variable outCv;
    std::deque<OutAction> outQueue;
    std::atomic<bool> outQuit{ false };

    // ——— Output keys held by macros (ref-counted) ———
    struct HeldEntry {
        Key key;
        int count = 0;
    };
    std::vector<HeldEntry> held;

    // ——— Physical key state ———
    std::vector<Key> downPhys;
    std::vector<Key> suppressedPhys;

    // ——— Runtime state ———
    bool dragHeld = false;
    bool dragHoldingSelect = false;
    Key dragHeldSelectKey;
    uint64_t dragGen = 0;
    uint64_t dragAfterSerial = 0;

    uint64_t singleEpoch = 0;

    bool rapidHeld = false;
    bool rapidActive = false;
    uint64_t rapidGen = 0;

    bool simpleHeld = false;
    bool simpleActive = false;
    uint64_t simpleGen = 0;

    uint64_t prefireEpoch = 0;
    uint64_t fastHealEpoch = 0;
    uint64_t clickEpoch = 0;

    bool wallArmed = false;
    bool wallHoldingPlace = false;
    Key wallHeldPlaceKey;

    bool crouchEngaged = false;
    bool crouchHoldingShoot = false;
    bool crouchShootEarlyUp = false;
    Key crouchHeldShootKey;
    uint64_t crouchGen = 0;

    bool zennLatched = false;
    bool zennHoldingPlace = false;
    Key zennHeldPlaceKey;
    uint64_t zennGen = 0;

    bool antiLatched = false;
    uint64_t antiGen = 0;

    bool weaponBeforeSuppressing = false;
    bool weaponHoldingEdit = false;
    Key weaponHeldEditKey;
    bool weaponEditEarlyUp = false;
    uint64_t weaponGen = 0;
    uint64_t weaponAfterEpoch = 0;

    bool pickupHeld = false;
    bool pickupLatched = false;
    bool pickupActive = false;
    uint64_t pickupGen = 0;

    bool instantHolding = false;
    Key instantHeldKey;

    std::map<std::string, uint64_t> comboGen;

    std::thread worker;
    std::thread sender;

#ifdef Q_OS_WIN
    std::thread hookThread;
    std::atomic<DWORD> hookThreadId{ 0 };
#endif

    // ————————————————————————————————————————————————————————
    // Output helpers (always called from the worker thread, under mutex)
    // ————————————————————————————————————————————————————————
    void senderLoop()
    {
        for (;;) {
            std::deque<OutAction> batch;
            {
                std::unique_lock<std::mutex> lk(outMutex);
                outCv.wait(lk, [this]() { return outQuit.load() || !outQueue.empty(); });
                if (outQueue.empty() && outQuit.load())
                    break;
                batch.swap(outQueue);
            }
            for (const OutAction &a : batch) {
#ifdef Q_OS_WIN
                sendKeyWindows(a.key, a.down);
#else
                Q_UNUSED(a);
#endif
            }
        }
    }

    void outKey(const Key &key, bool down)
    {
        if (!validKey(key))
            return;
        if (testMode.load()) {
            // Test mode records synchronously so selftests observe actions
            // immediately; no real input is injected.
            testActions.append(keyName(key) + (down ? QStringLiteral(":down") : QStringLiteral(":up")));
            return;
        }
#ifdef Q_OS_WIN
        {
            std::lock_guard<std::mutex> lk(outMutex);
            outQueue.push_back({ key, down });
        }
        outCv.notify_one();
#else
        Q_UNUSED(down);
#endif
    }

    void tapKey(const Key &key)
    {
        if (!validKey(key))
            return;
        outKey(key, true);
        outKey(key, false);
    }

    void holdKey(const Key &key)
    {
        if (!validKey(key))
            return;
        for (auto &h : held) {
            if (sameKey(h.key, key)) {
                ++h.count;
                return;
            }
        }
        outKey(key, true);
        held.push_back({ key, 1 });
    }

    void releaseKey(const Key &key)
    {
        if (!validKey(key))
            return;
        for (auto it = held.begin(); it != held.end(); ++it) {
            if (sameKey(it->key, key)) {
                if (--it->count <= 0) {
                    outKey(it->key, false);
                    held.erase(it);
                }
                return;
            }
        }
    }

    void releaseAllHeld()
    {
        for (const auto &h : held)
            outKey(h.key, false);
        held.clear();
    }

    // ————————————————————————————————————————————————————————
    // Scheduling (under mutex)
    // ————————————————————————————————————————————————————————
    void scheduleLocked(int ms, std::function<void()> fn)
    {
        const int safeMs = std::max(0, ms);
        Task t;
        t.due = Clock::now() + std::chrono::milliseconds(safeMs);
        t.seq = ++taskSeq;
        t.fn = std::move(fn);
        tasks.push(std::move(t));
        cv.notify_all();
    }

    void workerLoop()
    {
        std::unique_lock<std::mutex> lk(mutex);
        while (!quit.load()) {
            if (tasks.empty()) {
                cv.wait(lk);
                continue;
            }
            const auto due = tasks.top().due;
            const auto now = Clock::now();
            if (due > now) {
                cv.wait_until(lk, due);
                continue;
            }
            Task t = tasks.top();
            tasks.pop();
            if (t.fn)
                t.fn();
        }
    }

    // ————————————————————————————————————————————————————————
    // Runtime cancellation helpers (under mutex)
    // ————————————————————————————————————————————————————————
    void bumpAllTokensLocked()
    {
        ++dragGen;
        ++dragAfterSerial;
        ++singleEpoch;
        ++rapidGen;
        ++simpleGen;
        ++prefireEpoch;
        ++fastHealEpoch;
        ++clickEpoch;
        ++crouchGen;
        ++zennGen;
        ++antiGen;
        ++weaponGen;
        ++weaponAfterEpoch;
        ++pickupGen;
        for (auto &c : cfg.combos)
            ++comboGen[c.id];
    }

    void cancelDragLocked()
    {
        dragHeld = false;
        ++dragGen;
        ++dragAfterSerial;
        if (dragHoldingSelect) {
            const Key k = dragHeldSelectKey;
            dragHoldingSelect = false;
            scheduleLocked(0, [this, k]() { releaseKey(k); });
        }
    }

    void cancelSingleLocked() { ++singleEpoch; }

    void cancelRapidLocked()
    {
        ++rapidGen;
        rapidHeld = false;
        rapidActive = false;
    }

    void cancelSimpleLocked()
    {
        ++simpleGen;
        simpleHeld = false;
        simpleActive = false;
    }

    void cancelPrefireLocked() { ++prefireEpoch; }
    void cancelFastHealLocked() { ++fastHealEpoch; }
    void cancelClickSprintLocked() { ++clickEpoch; }

    void cancelCrouchPeekLocked()
    {
        ++crouchGen;
        crouchEngaged = false;
        crouchShootEarlyUp = false;
        if (crouchHoldingShoot) {
            const Key k = crouchHeldShootKey;
            crouchHoldingShoot = false;
            scheduleLocked(0, [this, k]() { releaseKey(k); });
        }
    }

    void cancelWallRetakeLocked()
    {
        wallArmed = false;
        if (wallHoldingPlace) {
            const Key k = wallHeldPlaceKey;
            wallHoldingPlace = false;
            scheduleLocked(0, [this, k]() { releaseKey(k); });
        }
    }

    void cancelZennLocked()
    {
        zennLatched = false;
        ++zennGen;
        if (zennHoldingPlace) {
            const Key k = zennHeldPlaceKey;
            zennHoldingPlace = false;
            scheduleLocked(0, [this, k]() { releaseKey(k); });
        }
    }

    void cancelAntiAimLocked()
    {
        antiLatched = false;
        ++antiGen;
    }

    void cancelWeaponLocked()
    {
        weaponBeforeSuppressing = false;
        weaponEditEarlyUp = false;
        ++weaponGen;
        ++weaponAfterEpoch;
        if (weaponHoldingEdit) {
            const Key k = weaponHeldEditKey;
            weaponHoldingEdit = false;
            scheduleLocked(0, [this, k]() { releaseKey(k); });
        }
    }

    void cancelPickupLocked()
    {
        pickupHeld = false;
        pickupLatched = false;
        pickupActive = false;
        ++pickupGen;
    }

    void cancelInstantLocked()
    {
        if (instantHolding) {
            const Key k = instantHeldKey;
            instantHolding = false;
            scheduleLocked(0, [this, k]() { releaseKey(k); });
        }
    }

    void cancelComboLocked(const std::string &id)
    {
        auto it = comboGen.find(id);
        if (it == comboGen.end())
            comboGen.emplace(id, 1);
        else
            ++it->second;
    }

    void cancelAllRuntimeStateLocked()
    {
        dragHeld = false;
        dragHoldingSelect = false;
        rapidHeld = false;
        rapidActive = false;
        simpleHeld = false;
        simpleActive = false;
        pickupHeld = false;
        pickupLatched = false;
        pickupActive = false;
        antiLatched = false;
        zennLatched = false;
        zennHoldingPlace = false;
        wallArmed = false;
        wallHoldingPlace = false;
        crouchEngaged = false;
        crouchHoldingShoot = false;
        crouchShootEarlyUp = false;
        weaponBeforeSuppressing = false;
        weaponEditEarlyUp = false;
        weaponHoldingEdit = false;
        instantHolding = false;
        bumpAllTokensLocked();
    }

    void cancelAllRuntimeLocked()
    {
        cancelAllRuntimeStateLocked();
        // Drop every pending step; held keys are released by the fresh task.
        tasks = {};
        scheduleLocked(0, [this]() { releaseAllHeld(); });
    }

    // ————————————————————————————————————————————————————————
    // Instant build
    // ————————————————————————————————————————————————————————
    void syncInstantBuildTask()
    {
        const bool want = running && cfg.instant.enabled && validKey(cfg.instant.place);
        if (instantHolding && (!want || !sameKey(instantHeldKey, cfg.instant.place))) {
            const Key old = instantHeldKey;
            instantHolding = false;
            releaseKey(old);
        }
        if (want && !instantHolding) {
            instantHeldKey = cfg.instant.place;
            instantHolding = true;
            holdKey(instantHeldKey);
        }
    }

    // ————————————————————————————————————————————————————————
    // Drag edit
    // ————————————————————————————————————————————————————————
    void startDragLocked()
    {
        dragHeld = true;
        const uint64_t gen = ++dragGen;
        dragAfterSerial = gen;
        scheduleLocked(0, [this, gen]() { dragBegin(gen); });
    }

    void dragBegin(uint64_t gen)
    {
        if (gen != dragGen || !dragHeld || !running || !cfg.drag.enabled)
            return;
        const bool withStyle = cfg.drag.stylesEnabled && cfg.drag.styleBefore && validKey(cfg.drag.styleKey);
        if (withStyle)
            tapKey(cfg.drag.styleKey);
        const int wait = withStyle ? cfg.drag.styleDelayMs : 0;
        if (wait > 0)
            scheduleLocked(wait, [this, gen]() { dragEditStep(gen); });
        else
            dragEditStep(gen);
    }

    void dragEditStep(uint64_t gen)
    {
        if (gen != dragGen || !dragHeld || !running || !cfg.drag.enabled)
            return;
        if (validKey(cfg.drag.edit))
            tapKey(cfg.drag.edit);
        scheduleLocked(cfg.drag.delayMs, [this, gen]() { dragSelectStep(gen); });
    }

    void dragSelectStep(uint64_t gen)
    {
        if (gen != dragGen || !dragHeld || !running || !cfg.drag.enabled)
            return;
        if (!validKey(cfg.drag.select))
            return;
        holdKey(cfg.drag.select);
        dragHeldSelectKey = cfg.drag.select;
        dragHoldingSelect = true;
    }

    // ————————————————————————————————————————————————————————
    // Single edit
    // ————————————————————————————————————————————————————————
    void startSingleLocked()
    {
        const uint64_t epoch = singleEpoch;
        scheduleLocked(0, [this, epoch]() {
            if (epoch != singleEpoch || !running || !cfg.singleEdit.enabled)
                return;
            if (validKey(cfg.singleEdit.edit))
                tapKey(cfg.singleEdit.edit);
            const int delay = cfg.singleEdit.delayMs;
            scheduleLocked(delay, [this, epoch]() {
                if (epoch != singleEpoch || !running || !cfg.singleEdit.enabled)
                    return;
                if (validKey(cfg.singleEdit.select))
                    tapKey(cfg.singleEdit.select);
            });
        });
    }

    // ————————————————————————————————————————————————————————
    // Rapid edit (doubleEdit)
    // ————————————————————————————————————————————————————————
    void startRapidLocked()
    {
        rapidHeld = true;
        if (!rapidActive) {
            rapidActive = true;
            const uint64_t gen = ++rapidGen;
            scheduleLocked(0, [this, gen]() { rapidStepEdit(gen); });
        }
    }

    void rapidStepEdit(uint64_t gen)
    {
        if (gen != rapidGen || !rapidActive || !running || !cfg.doubleEdit.enabled) {
            rapidActive = false;
            return;
        }
        if (validKey(cfg.doubleEdit.edit))
            tapKey(cfg.doubleEdit.edit);
        scheduleLocked(cfg.doubleEdit.delayMs, [this, gen]() { rapidStepSelect(gen); });
    }

    void rapidStepSelect(uint64_t gen)
    {
        if (gen != rapidGen || !rapidActive || !running || !cfg.doubleEdit.enabled) {
            rapidActive = false;
            return;
        }
        if (validKey(cfg.doubleEdit.select))
            tapKey(cfg.doubleEdit.select);
        const int nextWait = rapidHeld ? std::max(1, cfg.doubleEdit.chainDelayMs) : cfg.doubleEdit.chainDelayMs;
        scheduleLocked(nextWait, [this, gen]() { rapidStepNext(gen); });
    }

    void rapidStepNext(uint64_t gen)
    {
        if (gen != rapidGen || !rapidActive || !running || !cfg.doubleEdit.enabled) {
            rapidActive = false;
            return;
        }
        if (rapidHeld)
            rapidStepEdit(gen);
        else
            rapidActive = false;
    }

    // ————————————————————————————————————————————————————————
    // Simple edit
    // ————————————————————————————————————————————————————————
    void startSimpleLocked()
    {
        simpleHeld = true;
        if (!simpleActive) {
            simpleActive = true;
            const uint64_t gen = ++simpleGen;
            scheduleLocked(0, [this, gen]() { simpleTick(gen); });
        }
    }

    void simpleTick(uint64_t gen)
    {
        if (gen != simpleGen || !simpleActive || !running || !cfg.simpleEdit.enabled) {
            if (gen == simpleGen)
                simpleActive = false;
            return;
        }
        if (validKey(cfg.simpleEdit.edit))
            tapKey(cfg.simpleEdit.edit);
        const int wait = std::max(1, cfg.simpleEdit.delayMs);
        scheduleLocked(wait, [this, gen]() {
            if (gen != simpleGen || !simpleActive || !running || !cfg.simpleEdit.enabled)
                return;
            if (!simpleHeld) {
                simpleActive = false;
                return;
            }
            simpleTick(gen);
        });
    }

    // ————————————————————————————————————————————————————————
    // Prefire / Fast heal / Click sprint / Weapon pullout
    // ————————————————————————————————————————————————————————
    void startPrefireLocked()
    {
        const uint64_t epoch = prefireEpoch;
        scheduleLocked(0, [this, epoch]() {
            if (epoch != prefireEpoch || !running || !cfg.prefire.enabled)
                return;
            if (validKey(cfg.prefire.shoot))
                tapKey(cfg.prefire.shoot);
            scheduleLocked(cfg.prefire.delayMs, [this, epoch]() {
                if (epoch != prefireEpoch || !running || !cfg.prefire.enabled)
                    return;
                if (validKey(cfg.prefire.wall))
                    tapKey(cfg.prefire.wall);
                if (validKey(cfg.prefire.place))
                    tapKey(cfg.prefire.place);
            });
        });
    }

    void startFastHealLocked()
    {
        const uint64_t epoch = fastHealEpoch;
        scheduleLocked(0, [this, epoch]() {
            if (epoch != fastHealEpoch || !running || !cfg.fastHeal.enabled)
                return;
            if (validKey(cfg.fastHeal.util))
                tapKey(cfg.fastHeal.util);
            scheduleLocked(cfg.fastHeal.delayMs, [this, epoch]() {
                if (epoch != fastHealEpoch || !running || !cfg.fastHeal.enabled)
                    return;
                if (validKey(cfg.fastHeal.shoot))
                    tapKey(cfg.fastHeal.shoot);
            });
        });
    }

    void triggerClickSprintLocked()
    {
        const uint64_t epoch = clickEpoch;
        scheduleLocked(cfg.clickSprint.delayMs, [this, epoch]() {
            if (epoch != clickEpoch || !running || !cfg.clickSprint.enabled)
                return;
            if (validKey(cfg.clickSprint.sprint))
                tapKey(cfg.clickSprint.sprint);
        });
    }

    bool triggerWeaponLocked()
    {
        if (!validKey(cfg.weapon.edit) || !validKey(cfg.weapon.styleKey))
            return false;
        if (!cfg.weapon.styleBefore) {
            const uint64_t epoch = weaponAfterEpoch;
            scheduleLocked(cfg.weapon.delayMs, [this, epoch]() {
                if (epoch != weaponAfterEpoch || !running || !cfg.weapon.enabled)
                    return;
                if (validKey(cfg.weapon.styleKey))
                    tapKey(cfg.weapon.styleKey);
            });
            return false;
        }
        weaponBeforeSuppressing = true;
        weaponEditEarlyUp = false;
        const uint64_t gen = ++weaponGen;
        scheduleLocked(0, [this, gen]() {
            if (gen != weaponGen || !running || !cfg.weapon.enabled)
                return;
            if (validKey(cfg.weapon.styleKey))
                tapKey(cfg.weapon.styleKey);
            scheduleLocked(cfg.weapon.delayMs, [this, gen]() {
                if (gen != weaponGen || !running || !cfg.weapon.enabled)
                    return;
                if (!validKey(cfg.weapon.edit))
                    return;
                const Key k = cfg.weapon.edit;
                if (weaponEditEarlyUp || !isPhysicallyDown(k)) {
                    // The user tapped edit faster than the style delay. Do not
                    // lose the edit: send a full Building Edit tap now.
                    weaponBeforeSuppressing = false;
                    weaponEditEarlyUp = false;
                    tapKey(k);
                    return;
                }
                holdKey(k);
                weaponHeldEditKey = k;
                weaponHoldingEdit = true;
            });
        });
        return true;
    }

    // ————————————————————————————————————————————————————————
    // Pickup
    // ————————————————————————————————————————————————————————
    void startPickupLoopLocked()
    {
        if (pickupActive)
            return;
        pickupActive = true;
        const uint64_t gen = ++pickupGen;
        scheduleLocked(0, [this, gen]() { pickupTick(gen); });
    }

    void pickupDownLocked()
    {
        if (cfg.pickup.toggleMode) {
            pickupLatched = !pickupLatched;
            if (pickupLatched) {
                startPickupLoopLocked();
            } else {
                pickupActive = false;
                ++pickupGen;
            }
        } else {
            pickupHeld = true;
            startPickupLoopLocked();
        }
    }

    void pickupTick(uint64_t gen)
    {
        if (gen != pickupGen || !pickupActive || !running || !cfg.pickup.enabled)
            return;
        const bool want = cfg.pickup.toggleMode ? pickupLatched : pickupHeld;
        if (!want || !validKey(cfg.pickup.interact)) {
            if (gen == pickupGen)
                pickupActive = false;
            return;
        }
        tapKey(cfg.pickup.interact);
        scheduleLocked(std::max(1, cfg.pickup.delayMs), [this, gen]() { pickupTick(gen); });
    }

    // ————————————————————————————————————————————————————————
    // Anti aim
    // ————————————————————————————————————————————————————————
    void toggleAntiAimLocked()
    {
        if (!antiLatched) {
            antiLatched = true;
            const uint64_t gen = ++antiGen;
            scheduleLocked(0, [this, gen]() { antiTick(gen); });
        } else {
            cancelAntiAimLocked();
        }
    }

    void antiTick(uint64_t gen)
    {
        if (gen != antiGen || !antiLatched || !running || !cfg.antiAim.enabled)
            return;
        // Keep ticking even when the crouch key is empty: filling the bind
        // while latched then resumes spamming without re-activation.
        if (validKey(cfg.antiAim.crouch))
            tapKey(cfg.antiAim.crouch);
        // 1 ms floor avoids a busy spin at slider value 0.
        scheduleLocked(std::max(1, cfg.antiAim.delayMs), [this, gen]() { antiTick(gen); });
    }

    // ————————————————————————————————————————————————————————
    // Zenn mantle
    // ————————————————————————————————————————————————————————
    void toggleZennLocked()
    {
        if (!zennLatched) {
            zennLatched = true;
            const uint64_t gen = ++zennGen;
            scheduleLocked(0, [this, gen]() { zennStart(gen); });
        } else {
            cancelZennLocked();
        }
    }

    void zennStart(uint64_t gen)
    {
        if (gen != zennGen || !zennLatched || !running || !cfg.zenn.enabled)
            return;
        const bool stairMode = cfg.zenn.stairMode;
        if (stairMode) {
            if (validKey(cfg.zenn.stair))
                tapKey(cfg.zenn.stair);
            if (validKey(cfg.zenn.rotate))
                tapKey(cfg.zenn.rotate);
        }
        if (validKey(cfg.zenn.place) && !zennHoldingPlace) {
            const Key k = cfg.zenn.place;
            holdKey(k);
            zennHeldPlaceKey = k;
            zennHoldingPlace = true;
        }
        if (validKey(cfg.zenn.jump))
            scheduleLocked(0, [this, gen]() { zennJumpTick(gen); });
        if (!stairMode && (validKey(cfg.zenn.wall) || validKey(cfg.zenn.floor)))
            scheduleLocked(0, [this, gen]() { zennBuildA(gen); });
    }

    void zennJumpTick(uint64_t gen)
    {
        if (gen != zennGen || !zennLatched || !running || !cfg.zenn.enabled)
            return;
        if (!validKey(cfg.zenn.jump))
            return;
        tapKey(cfg.zenn.jump);
        scheduleLocked(std::max(1, cfg.zenn.spaceDelayMs), [this, gen]() { zennJumpTick(gen); });
    }

    void zennBuildA(uint64_t gen)
    {
        if (gen != zennGen || !zennLatched || !running || !cfg.zenn.enabled || cfg.zenn.stairMode)
            return;
        if (validKey(cfg.zenn.wall))
            tapKey(cfg.zenn.wall);
        scheduleLocked(std::max(1, cfg.zenn.floorDelayMs), [this, gen]() { zennBuildB(gen); });
    }

    void zennBuildB(uint64_t gen)
    {
        if (gen != zennGen || !zennLatched || !running || !cfg.zenn.enabled || cfg.zenn.stairMode)
            return;
        if (validKey(cfg.zenn.floor))
            tapKey(cfg.zenn.floor);
        scheduleLocked(std::max(1, cfg.zenn.floorDelayMs), [this, gen]() { zennBuildA(gen); });
    }

    // ————————————————————————————————————————————————————————
    // Wall retake
    // ————————————————————————————————————————————————————————
    void toggleWallRetakeLocked()
    {
        if (!wallArmed) {
            wallArmed = true;
            if (validKey(cfg.wallRetake.shoot) && isPhysicallyDown(cfg.wallRetake.shoot))
                triggerWallShootDownLocked();
        } else {
            wallArmed = false;
            if (wallHoldingPlace) {
                const Key k = wallHeldPlaceKey;
                wallHoldingPlace = false;
                scheduleLocked(0, [this, k]() { releaseKey(k); });
            }
        }
    }

    void triggerWallShootDownLocked()
    {
        if (!wallArmed || wallHoldingPlace)
            return;
        if (!validKey(cfg.wallRetake.place))
            return;
        const Key place = cfg.wallRetake.place;
        wallHeldPlaceKey = place;
        wallHoldingPlace = true;
        scheduleLocked(0, [this, place]() {
            // The shoot-down was already accepted; do not abort just because a
            // very fast shoot-up disarmed wallArmed before this task ran. The
            // shoot-up handler schedules wall tap + place release after us.
            if (!running || !cfg.wallRetake.enabled) {
                releaseKey(place);
                return;
            }
            holdKey(place);
        });
    }

    // ————————————————————————————————————————————————————————
    // Crouch peek
    // ————————————————————————————————————————————————————————
    bool startCrouchPeekLocked()
    {
        if (!validKey(cfg.crouchPeek.shoot) || !validKey(cfg.crouchPeek.crouch))
            return false;
        crouchEngaged = true;
        crouchShootEarlyUp = false;
        const uint64_t gen = ++crouchGen;
        scheduleLocked(0, [this, gen]() {
            if (gen != crouchGen || !crouchEngaged || !running || !cfg.crouchPeek.enabled)
                return;
            if (validKey(cfg.crouchPeek.crouch))
                tapKey(cfg.crouchPeek.crouch);
            scheduleLocked(cfg.crouchPeek.delayMs, [this, gen]() {
                if (gen != crouchGen || !crouchEngaged || !running || !cfg.crouchPeek.enabled)
                    return;
                if (!validKey(cfg.crouchPeek.shoot))
                    return;
                const Key k = cfg.crouchPeek.shoot;
                if (crouchShootEarlyUp || !isPhysicallyDown(k)) {
                    // Fast click: the physical down/up were both swallowed
                    // before the delay. Emit the delayed shot as a full tap
                    // so the click is never lost.
                    crouchEngaged = false;
                    crouchShootEarlyUp = false;
                    tapKey(k);
                    return;
                }
                holdKey(k);
                crouchHeldShootKey = k;
                crouchHoldingShoot = true;
            });
        });
        return true;
    }

    // ————————————————————————————————————————————————————————
    // Own combos
    // ————————————————————————————————————————————————————————
    const ComboCfg *findCombo(const std::string &id) const
    {
        for (const auto &c : cfg.combos) {
            if (c.id == id)
                return &c;
        }
        return nullptr;
    }

    ComboCfg *findComboMutable(const std::string &id)
    {
        for (auto &c : cfg.combos) {
            if (c.id == id)
                return &c;
        }
        return nullptr;
    }

    void startComboLocked(const std::string &id)
    {
        auto it = comboGen.find(id);
        if (it == comboGen.end())
            it = comboGen.emplace(id, 0).first;
        const uint64_t gen = ++it->second;
        scheduleLocked(0, [this, id, gen]() { runComboStep(id, gen, 0); });
    }

    void runComboStep(const std::string &id, uint64_t gen, size_t idx)
    {
        auto git = comboGen.find(id);
        if (git == comboGen.end() || git->second != gen)
            return;
        if (!running)
            return;
        const ComboCfg *combo = findCombo(id);
        if (!combo || !combo->enabled)
            return;
        if (idx >= combo->steps.size())
            return;
        const ComboStep step = combo->steps[idx];
        if (validKey(step.key))
            tapKey(step.key);
        if (idx + 1 < combo->steps.size()) {
            scheduleLocked(step.delayMs, [this, id, gen, idx]() { runComboStep(id, gen, idx + 1); });
        }
    }

    // ————————————————————————————————————————————————————————
    // Physical key state helpers (under mutex)
    // ————————————————————————————————————————————————————————
    bool isPhysicallyDown(const Key &key) const
    {
        for (const Key &k : downPhys) {
            if (sameKey(k, key))
                return true;
        }
        return false;
    }

    bool isSuppressedPhys(const Key &key) const
    {
        for (const Key &k : suppressedPhys) {
            if (sameKey(k, key))
                return true;
        }
        return false;
    }

    static void eraseKey(std::vector<Key> &list, const Key &key)
    {
        for (auto it = list.begin(); it != list.end(); ++it) {
            if (sameKey(*it, key)) {
                list.erase(it);
                return;
            }
        }
    }

    // ————————————————————————————————————————————————————————
    // Signal helpers
    // ————————————————————————————————————————————————————————
    void queueEnabled(const QString &id, bool enabled)
    {
        QMetaObject::invokeMethod(engine, [e = engine, id, enabled]() {
            emit e->macroEnabledChanged(id, enabled);
            emit e->activeChanged();
        }, Qt::QueuedConnection);
    }

    void queueRunning(bool value)
    {
        QMetaObject::invokeMethod(engine, [e = engine, value]() {
            emit e->runningChanged(value);
            emit e->activeChanged();
        }, Qt::QueuedConnection);
    }

    void queueMenuToggle()
    {
        QMetaObject::invokeMethod(engine, [e = engine]() {
            emit e->menuToggleRequested();
        }, Qt::QueuedConnection);
    }

    void updateEnabledAnyLocked()
    {
        bool any = cfg.drag.enabled || cfg.singleEdit.enabled || cfg.doubleEdit.enabled
                   || cfg.simpleEdit.enabled || cfg.instant.enabled || cfg.prefire.enabled
                   || cfg.wallRetake.enabled || cfg.clickSprint.enabled || cfg.zenn.enabled
                   || cfg.crouchPeek.enabled || cfg.antiAim.enabled || cfg.weapon.enabled
                   || cfg.fastHeal.enabled || cfg.pickup.enabled;
        if (!any) {
            for (const auto &c : cfg.combos) {
                if (c.enabled) {
                    any = true;
                    break;
                }
            }
        }
        enabledAny.store(any);
    }

    // ————————————————————————————————————————————————————————
    // Key event processing (under mutex)
    // ————————————————————————————————————————————————————————
    bool handleDownLocked(const Key &key)
    {
        if (!validKey(key))
            return false;

        if (validKey(cfg.pauseKey) && sameKey(key, cfg.pauseKey)) {
            running = !running;
            if (!running) {
                cancelAllRuntimeLocked();
            } else {
                scheduleLocked(0, [this]() { syncInstantBuildTask(); });
            }
            queueRunning(running);
            return true;
        }
        if (validKey(cfg.menuKey) && sameKey(key, cfg.menuKey)) {
            queueMenuToggle();
            return true;
        }
        if (key.kind == KeyKind::Keyboard && key.vk == KV_F12) {
            running = false;
            cancelAllRuntimeLocked();
            queueRunning(false);
            return true;
        }

        // ——— Macro toggle keys (work even while paused) ———
        bool toggled = false;
        auto hitToggle = [&](const Key &tk, bool &enabled, const QString &id, auto &&cancelFn, bool instant) {
            if (!sameKey(key, tk))
                return false;
            enabled = !enabled;
            if (!enabled)
                cancelFn();
            else if (instant)
                scheduleLocked(0, [this]() { syncInstantBuildTask(); });
            queueEnabled(id, enabled);
            return true;
        };

        if (hitToggle(cfg.drag.toggle, cfg.drag.enabled, QStringLiteral("dragEdit"), [this]() { cancelDragLocked(); }, false))
            toggled = true;
        if (hitToggle(cfg.singleEdit.toggle, cfg.singleEdit.enabled, QStringLiteral("singleEdit"), [this]() { cancelSingleLocked(); }, false))
            toggled = true;
        if (hitToggle(cfg.doubleEdit.toggle, cfg.doubleEdit.enabled, QStringLiteral("doubleEdit"), [this]() { cancelRapidLocked(); }, false))
            toggled = true;
        if (hitToggle(cfg.simpleEdit.toggle, cfg.simpleEdit.enabled, QStringLiteral("simpleEdit"), [this]() { cancelSimpleLocked(); }, false))
            toggled = true;
        if (hitToggle(cfg.instant.toggle, cfg.instant.enabled, QStringLiteral("instantBuild"), [this]() { cancelInstantLocked(); }, true))
            toggled = true;
        if (hitToggle(cfg.prefire.toggle, cfg.prefire.enabled, QStringLiteral("prefire"), [this]() { cancelPrefireLocked(); }, false))
            toggled = true;
        if (hitToggle(cfg.wallRetake.toggle, cfg.wallRetake.enabled, QStringLiteral("wallRetake"), [this]() { cancelWallRetakeLocked(); }, false))
            toggled = true;
        if (hitToggle(cfg.clickSprint.toggle, cfg.clickSprint.enabled, QStringLiteral("clickSprint"), [this]() { cancelClickSprintLocked(); }, false))
            toggled = true;
        if (hitToggle(cfg.zenn.toggle, cfg.zenn.enabled, QStringLiteral("zennMantle"), [this]() { cancelZennLocked(); }, false))
            toggled = true;
        if (hitToggle(cfg.crouchPeek.toggle, cfg.crouchPeek.enabled, QStringLiteral("crouchPeek"), [this]() { cancelCrouchPeekLocked(); }, false))
            toggled = true;
        if (hitToggle(cfg.antiAim.toggle, cfg.antiAim.enabled, QStringLiteral("antiAim"), [this]() { cancelAntiAimLocked(); }, false))
            toggled = true;
        if (hitToggle(cfg.weapon.toggle, cfg.weapon.enabled, QStringLiteral("weaponPullout"), [this]() { cancelWeaponLocked(); }, false))
            toggled = true;
        if (hitToggle(cfg.fastHeal.toggle, cfg.fastHeal.enabled, QStringLiteral("fastHeal"), [this]() { cancelFastHealLocked(); }, false))
            toggled = true;
        if (hitToggle(cfg.pickup.toggle, cfg.pickup.enabled, QStringLiteral("pickup"), [this]() { cancelPickupLocked(); }, false))
            toggled = true;

        for (auto &c : cfg.combos) {
            if (!sameKey(key, c.toggle))
                continue;
            c.enabled = !c.enabled;
            if (!c.enabled)
                cancelComboLocked(c.id);
            queueEnabled(QStringLiteral("combo:") + QString::fromStdString(c.id), c.enabled);
            toggled = true;
        }
        if (toggled) {
            updateEnabledAnyLocked();
            return true;
        }

        if (!running)
            return false;

        bool swallow = false;

        // ——— Activations ———
        if (cfg.drag.enabled && sameKey(key, cfg.drag.activation)) {
            swallow = true;
            startDragLocked();
        }
        if (cfg.singleEdit.enabled && sameKey(key, cfg.singleEdit.activation)) {
            swallow = true;
            startSingleLocked();
        }
        if (cfg.doubleEdit.enabled && sameKey(key, cfg.doubleEdit.activation)) {
            swallow = true;
            startRapidLocked();
        }
        if (cfg.simpleEdit.enabled && sameKey(key, cfg.simpleEdit.activation)) {
            swallow = true;
            startSimpleLocked();
        }
        if (cfg.prefire.enabled && sameKey(key, cfg.prefire.activation)) {
            swallow = true;
            startPrefireLocked();
        }
        if (cfg.wallRetake.enabled && sameKey(key, cfg.wallRetake.activation)) {
            swallow = true;
            toggleWallRetakeLocked();
        }
        if (cfg.zenn.enabled && sameKey(key, cfg.zenn.activation)) {
            swallow = true;
            toggleZennLocked();
        }
        if (cfg.antiAim.enabled && sameKey(key, cfg.antiAim.activation)) {
            swallow = true;
            toggleAntiAimLocked();
        }
        if (cfg.fastHeal.enabled && sameKey(key, cfg.fastHeal.activation)) {
            swallow = true;
            startFastHealLocked();
        }
        if (cfg.pickup.enabled && sameKey(key, cfg.pickup.activation)) {
            swallow = true;
            pickupDownLocked();
        }
        for (const auto &c : cfg.combos) {
            if (c.enabled && sameKey(key, c.activation)) {
                swallow = true;
                startComboLocked(c.id);
            }
        }

        // ——— Toggle-only triggers (not swallowed unless noted) ———
        if (cfg.clickSprint.enabled && sameKey(key, cfg.clickSprint.shoot))
            triggerClickSprintLocked();

        if (cfg.wallRetake.enabled && sameKey(key, cfg.wallRetake.shoot))
            triggerWallShootDownLocked();

        if (cfg.crouchPeek.enabled && sameKey(key, cfg.crouchPeek.shoot)) {
            if (startCrouchPeekLocked())
                swallow = true;
        }

        if (cfg.weapon.enabled && sameKey(key, cfg.weapon.edit)) {
            if (triggerWeaponLocked())
                swallow = true;
        }

        return swallow;
    }

    void handleUpLocked(const Key &key)
    {
        if (!validKey(key))
            return;

        // Drag activation release.
        if (sameKey(key, cfg.drag.activation) && (dragHeld || dragHoldingSelect)) {
            const bool hadSelect = dragHoldingSelect;
            const Key selKey = dragHeldSelectKey;
            const bool after = hadSelect && cfg.drag.stylesEnabled && validKey(cfg.drag.styleKey)
                               && !cfg.drag.styleBefore;
            const Key styleKey = cfg.drag.styleKey;
            const int styleDelay = cfg.drag.styleDelayMs;
            dragHeld = false;
            dragHoldingSelect = false;
            const uint64_t serial = ++dragGen;
            dragAfterSerial = serial;
            scheduleLocked(0, [this, hadSelect, selKey, after, styleKey, styleDelay, serial]() {
                if (hadSelect)
                    releaseKey(selKey);
                if (after && dragAfterSerial == serial) {
                    scheduleLocked(styleDelay, [this, styleKey, serial]() {
                        if (dragAfterSerial == serial)
                            tapKey(styleKey);
                    });
                }
            });
        }

        if (sameKey(key, cfg.doubleEdit.activation))
            rapidHeld = false;

        if (sameKey(key, cfg.simpleEdit.activation))
            simpleHeld = false;

        if (sameKey(key, cfg.pickup.activation) && !cfg.pickup.toggleMode && pickupHeld) {
            pickupHeld = false;
            pickupActive = false;
            ++pickupGen;
        }

        // Wall retake: shoot released -> wall tap, then release place.
        if (sameKey(key, cfg.wallRetake.shoot) && wallArmed && running && cfg.wallRetake.enabled) {
            wallArmed = false;
            const bool hadPlace = wallHoldingPlace;
            const Key placeKey = wallHeldPlaceKey;
            wallHoldingPlace = false;
            const Key wallKey = cfg.wallRetake.wall;
            scheduleLocked(0, [this, hadPlace, placeKey, wallKey]() {
                if (validKey(wallKey))
                    tapKey(wallKey);
                if (hadPlace)
                    releaseKey(placeKey);
            });
        }

        // Crouch peek: shoot released -> release held shoot, or remember an
        // early click so the delayed shot is still emitted as a full tap.
        if (sameKey(key, cfg.crouchPeek.shoot) && crouchEngaged) {
            if (crouchHoldingShoot) {
                crouchEngaged = false;
                const Key k = crouchHeldShootKey;
                crouchHoldingShoot = false;
                scheduleLocked(0, [this, k]() { releaseKey(k); });
            } else {
                crouchShootEarlyUp = true;
            }
        }

        // Weapon pullout (before): edit released -> release held edit, or
        // remember an early tap so Building Edit is still sent after the delay.
        if (sameKey(key, cfg.weapon.edit) && weaponBeforeSuppressing) {
            if (weaponHoldingEdit) {
                weaponBeforeSuppressing = false;
                const Key k = weaponHeldEditKey;
                weaponHoldingEdit = false;
                scheduleLocked(0, [this, k]() { releaseKey(k); });
            } else {
                weaponEditEarlyUp = true;
            }
        }
    }

    // Returns true when the physical event must be swallowed.
    bool handlePhysical(const Key &key, bool down)
    {
        if (!validKey(key))
            return false;

        if (capturing.load()) {
            std::lock_guard<std::mutex> lock(mutex);
            if (key.kind == KeyKind::Wheel)
                return false;
            if (down) {
                if (!isPhysicallyDown(key))
                    downPhys.push_back(key);
                return false;
            }
            const bool wasSupp = isSuppressedPhys(key);
            eraseKey(downPhys, key);
            if (wasSupp) {
                eraseKey(suppressedPhys, key);
                handleUpLocked(key);
            }
            return false;
        }

        std::lock_guard<std::mutex> lock(mutex);

        if (key.kind == KeyKind::Wheel) {
            if (!down)
                return false;
            const bool sw = handleDownLocked(key);
            handleUpLocked(key);
            return sw;
        }

        if (down) {
            if (isPhysicallyDown(key))
                return isSuppressedPhys(key);
            downPhys.push_back(key);
            const bool sw = handleDownLocked(key);
            if (sw)
                suppressedPhys.push_back(key);
            return sw;
        }

        const bool wasSupp = isSuppressedPhys(key);
        eraseKey(downPhys, key);
        if (wasSupp)
            eraseKey(suppressedPhys, key);
        handleUpLocked(key);
        return wasSupp;
    }

    // ————————————————————————————————————————————————————————
    // Config parsing
    // ————————————————————————————————————————————————————————
    static QVariantMap mapOf(const QVariantMap &m, const char *key)
    {
        return m.value(QString::fromLatin1(key)).toMap();
    }
    static Key keyOf(const QVariantMap &m, const char *key)
    {
        return parseKey(m.value(QString::fromLatin1(key)).toString());
    }
    static int msOf(const QVariantMap &m, const char *key, int fallback)
    {
        const QVariant v = m.value(QString::fromLatin1(key));
        return qBound(0, v.isValid() ? v.toInt() : fallback, 100);
    }
    static bool boolOf(const QVariantMap &m, const char *key)
    {
        return m.value(QString::fromLatin1(key)).toBool();
    }
    static QString stringOf(const QVariantMap &m, const char *key)
    {
        return m.value(QString::fromLatin1(key)).toString();
    }

    Cfg parseConfig(const QVariantMap &config, bool &runningOut) const
    {
        Cfg nc;
        runningOut = config.value(QStringLiteral("running")).toBool();
        const QVariantMap macros = config.value(QStringLiteral("macros")).toMap();
        const QVariantMap hotkeys = config.value(QStringLiteral("hotkeys")).toMap();
        // Pause defaults to F8 for older configs. An explicit empty value turns it off.
        if (hotkeys.contains(QStringLiteral("pauseKey")))
            nc.pauseKey = parseKey(hotkeys.value(QStringLiteral("pauseKey")).toString());
        else
            nc.pauseKey = { KeyKind::Keyboard, KV_F8, 0 };
        nc.menuKey = parseKey(hotkeys.value(QStringLiteral("menuKey")).toString());

        {
            const QVariantMap m = mapOf(macros, "dragEdit");
            auto &c = nc.drag;
            c.enabled = boolOf(m, "enabled");
            c.activation = keyOf(m, "activationKey");
            c.toggle = keyOf(m, "toggleKey");
            c.delayMs = msOf(m, "delayMs", 15);
            c.stylesEnabled = boolOf(m, "stylesEnabled");
            c.styleKey = keyOf(m, "styleKey");
            c.styleBefore = stringOf(m, "styleWhen") != QStringLiteral("after");
            c.styleDelayMs = msOf(m, "styleDelayMs", 30);
            c.edit = keyOf(m, "editKey");
            c.select = keyOf(m, "selectKey");
        }
        {
            const QVariantMap m = mapOf(macros, "singleEdit");
            auto &c = nc.singleEdit;
            c.enabled = boolOf(m, "enabled");
            c.activation = keyOf(m, "activationKey");
            c.toggle = keyOf(m, "toggleKey");
            c.delayMs = msOf(m, "delayMs", 18);
            c.edit = keyOf(m, "editKey");
            c.select = keyOf(m, "selectKey");
        }
        {
            const QVariantMap m = mapOf(macros, "doubleEdit");
            auto &c = nc.doubleEdit;
            c.enabled = boolOf(m, "enabled");
            c.activation = keyOf(m, "activationKey");
            c.toggle = keyOf(m, "toggleKey");
            c.delayMs = msOf(m, "delayMs", 24);
            c.chainDelayMs = msOf(m, "chainDelayMs", 40);
            c.edit = keyOf(m, "editKey");
            c.select = keyOf(m, "selectKey");
        }
        {
            const QVariantMap m = mapOf(macros, "simpleEdit");
            auto &c = nc.simpleEdit;
            c.enabled = boolOf(m, "enabled");
            c.activation = keyOf(m, "activationKey");
            c.toggle = keyOf(m, "toggleKey");
            c.delayMs = msOf(m, "delayMs", 12);
            c.edit = keyOf(m, "editKey");
        }
        {
            const QVariantMap m = mapOf(macros, "instantBuild");
            auto &c = nc.instant;
            c.enabled = boolOf(m, "enabled");
            c.toggle = keyOf(m, "toggleKey");
            c.place = keyOf(m, "placeKey");
        }
        {
            const QVariantMap m = mapOf(macros, "prefire");
            auto &c = nc.prefire;
            c.enabled = boolOf(m, "enabled");
            c.activation = keyOf(m, "activationKey");
            c.toggle = keyOf(m, "toggleKey");
            c.delayMs = msOf(m, "delayMs", 14);
            c.shoot = keyOf(m, "shootKey");
            c.wall = keyOf(m, "wallKey");
            c.place = keyOf(m, "placeKey");
        }
        {
            const QVariantMap m = mapOf(macros, "wallRetake");
            auto &c = nc.wallRetake;
            c.enabled = boolOf(m, "enabled");
            c.activation = keyOf(m, "activationKey");
            c.toggle = keyOf(m, "toggleKey");
            c.shoot = keyOf(m, "shootKey");
            c.wall = keyOf(m, "wallKey");
            c.place = keyOf(m, "placeKey");
        }
        {
            const QVariantMap m = mapOf(macros, "clickSprint");
            auto &c = nc.clickSprint;
            c.enabled = boolOf(m, "enabled");
            c.toggle = keyOf(m, "toggleKey");
            c.delayMs = msOf(m, "delayMs", 10);
            c.shoot = keyOf(m, "shootKey");
            c.sprint = keyOf(m, "sprintKey");
        }
        {
            const QVariantMap m = mapOf(macros, "zennMantle");
            auto &c = nc.zenn;
            c.enabled = boolOf(m, "enabled");
            c.activation = keyOf(m, "activationKey");
            c.toggle = keyOf(m, "toggleKey");
            c.stairMode = stringOf(m, "mode") != QStringLiteral("wallFloor");
            c.spaceDelayMs = msOf(m, "spaceDelayMs", 16);
            c.floorDelayMs = msOf(m, "floorDelayMs", 20);
            c.stair = keyOf(m, "stairKey");
            c.rotate = keyOf(m, "rotateKey");
            c.wall = keyOf(m, "wallKey");
            c.floor = keyOf(m, "floorKey");
            c.place = keyOf(m, "placeKey");
            c.jump = keyOf(m, "jumpKey");
        }
        {
            const QVariantMap m = mapOf(macros, "crouchPeek");
            auto &c = nc.crouchPeek;
            c.enabled = boolOf(m, "enabled");
            c.toggle = keyOf(m, "toggleKey");
            c.delayMs = msOf(m, "delayMs", 10);
            c.shoot = keyOf(m, "shootKey");
            c.crouch = keyOf(m, "crouchKey");
        }
        {
            const QVariantMap m = mapOf(macros, "antiAim");
            auto &c = nc.antiAim;
            c.enabled = boolOf(m, "enabled");
            c.activation = keyOf(m, "activationKey");
            c.toggle = keyOf(m, "toggleKey");
            c.delayMs = msOf(m, "delayMs", 20);
            c.crouch = keyOf(m, "crouchKey");
        }
        {
            const QVariantMap m = mapOf(macros, "weaponPullout");
            auto &c = nc.weapon;
            c.enabled = boolOf(m, "enabled");
            c.toggle = keyOf(m, "toggleKey");
            c.styleKey = keyOf(m, "styleKey");
            c.styleBefore = stringOf(m, "styleWhen") != QStringLiteral("after");
            c.delayMs = msOf(m, "delayMs", 22);
            c.edit = keyOf(m, "editKey");
        }
        {
            const QVariantMap m = mapOf(macros, "fastHeal");
            auto &c = nc.fastHeal;
            c.enabled = boolOf(m, "enabled");
            c.activation = keyOf(m, "activationKey");
            c.toggle = keyOf(m, "toggleKey");
            c.delayMs = msOf(m, "delayMs", 15);
            c.util = keyOf(m, "utilKey");
            c.shoot = keyOf(m, "shootKey");
        }
        {
            const QVariantMap m = mapOf(macros, "pickup");
            auto &c = nc.pickup;
            c.enabled = boolOf(m, "enabled");
            c.activation = keyOf(m, "activationKey");
            c.toggle = keyOf(m, "toggleKey");
            c.toggleMode = stringOf(m, "mode") == QStringLiteral("toggle");
            c.delayMs = msOf(m, "delayMs", 20);
            c.interact = keyOf(m, "interactKey");
        }
        {
            const QVariantMap own = mapOf(macros, "ownCombo");
            const QVariantList list = own.value(QStringLiteral("combos")).toList();
            for (const QVariant &v : list) {
                const QVariantMap m = v.toMap();
                ComboCfg c;
                c.id = stringOf(m, "id").toStdString();
                if (c.id.empty())
                    continue;
                bool duplicate = false;
                for (const auto &existing : nc.combos) {
                    if (existing.id == c.id) {
                        duplicate = true;
                        break;
                    }
                }
                if (duplicate)
                    continue;
                c.enabled = boolOf(m, "enabled");
                c.activation = keyOf(m, "activationKey");
                c.toggle = keyOf(m, "toggleKey");
                const QVariantList steps = m.value(QStringLiteral("steps")).toList();
                for (const QVariant &sv : steps) {
                    const QVariantMap sm = sv.toMap();
                    ComboStep step;
                    step.key = parseKey(stringOf(sm, "key"));
                    step.delayMs = msOf(sm, "delayMs", 15);
                    c.steps.push_back(step);
                }
                nc.combos.push_back(std::move(c));
            }
        }
        return nc;
    }

    // ————————————————————————————————————————————————————————
    // Windows hooks
    // ————————————————————————————————————————————————————————
#ifdef Q_OS_WIN
    void startHooks()
    {
        if (hookThread.joinable())
            return;
        g_engine = engine;
        hookThreadId.store(0);
        hookThread = std::thread(hookLoop, &hookThreadId);
        while (hookThreadId.load() == 0)
            std::this_thread::sleep_for(std::chrono::milliseconds(1));
    }

    void stopHooks()
    {
        if (hookThreadId.load() != 0)
            PostThreadMessageW(hookThreadId.load(), WM_QUIT, 0, 0);
        if (hookThread.joinable())
            hookThread.join();
        hookThreadId.store(0);
        if (g_engine == engine)
            g_engine = nullptr;
    }

    static MacroEngine *g_engine;

    static LRESULT CALLBACK keyboardProc(int nCode, WPARAM wParam, LPARAM lParam)
    {
        if (nCode == HC_ACTION && g_engine) {
            const auto *kb = reinterpret_cast<KBDLLHOOKSTRUCT *>(lParam);
            const bool injected = (kb->flags & LLKHF_INJECTED) != 0;
            if (!injected) {
                const bool down = (wParam == WM_KEYDOWN || wParam == WM_SYSKEYDOWN);
                const bool up = (wParam == WM_KEYUP || wParam == WM_SYSKEYUP);
                if ((down || up) && g_engine->hookKey(static_cast<int>(kb->vkCode), down))
                    return 1;
            }
        }
        return CallNextHookEx(nullptr, nCode, wParam, lParam);
    }

    static LRESULT CALLBACK mouseProc(int nCode, WPARAM wParam, LPARAM lParam)
    {
        if (nCode == HC_ACTION && g_engine) {
            const auto *ms = reinterpret_cast<MSLLHOOKSTRUCT *>(lParam);
            const bool injected = (ms->flags & LLMHF_INJECTED) != 0;
            if (!injected) {
                int vk = 0;
                bool down = false;
                bool up = false;
                switch (wParam) {
                case WM_LBUTTONDOWN: vk = KV_LBUTTON; down = true; break;
                case WM_LBUTTONUP: vk = KV_LBUTTON; up = true; break;
                case WM_RBUTTONDOWN: vk = KV_RBUTTON; down = true; break;
                case WM_RBUTTONUP: vk = KV_RBUTTON; up = true; break;
                case WM_MBUTTONDOWN: vk = KV_MBUTTON; down = true; break;
                case WM_MBUTTONUP: vk = KV_MBUTTON; up = true; break;
                case WM_XBUTTONDOWN:
                case WM_XBUTTONUP: {
                    const WORD xb = HIWORD(ms->mouseData);
                    vk = (xb == XBUTTON1 ? KV_XBUTTON1 : KV_XBUTTON2);
                    down = (wParam == WM_XBUTTONDOWN);
                    up = !down;
                    break;
                }
                case WM_MOUSEWHEEL: {
                    const short delta = static_cast<short>(HIWORD(ms->mouseData));
                    vk = delta > 0 ? kVkWheelUp : kVkWheelDown;
                    down = true;
                    break;
                }
                default:
                    break;
                }
                if (vk != 0 && (down || up) && g_engine->hookKey(vk, down))
                    return 1;
            }
        }
        return CallNextHookEx(nullptr, nCode, wParam, lParam);
    }

    static void hookLoop(std::atomic<DWORD> *threadIdOut)
    {
        // Create the thread message queue before publishing the thread id so
        // an early PostThreadMessageW(WM_QUIT) from stopHooks() cannot be lost.
        MSG msg;
        PeekMessageW(&msg, nullptr, WM_USER, WM_USER, PM_NOREMOVE);
        *threadIdOut = GetCurrentThreadId();
        HHOOK kbHook = SetWindowsHookExW(WH_KEYBOARD_LL, keyboardProc, GetModuleHandleW(nullptr), 0);
        if (!kbHook)
            qWarning("Aurora Hub: keyboard hook failed (%lu)", GetLastError());
        HHOOK msHook = SetWindowsHookExW(WH_MOUSE_LL, mouseProc, GetModuleHandleW(nullptr), 0);
        if (!msHook)
            qWarning("Aurora Hub: mouse hook failed (%lu)", GetLastError());
        if (!kbHook && !msHook) {
            // Nothing can be captured; leave the loop immediately instead of
            // waiting forever for a message that will never arrive.
            if (kbHook)
                UnhookWindowsHookEx(kbHook);
            if (msHook)
                UnhookWindowsHookEx(msHook);
            return;
        }
        while (GetMessageW(&msg, nullptr, 0, 0) > 0) {
            TranslateMessage(&msg);
            DispatchMessageW(&msg);
        }
        if (kbHook)
            UnhookWindowsHookEx(kbHook);
        if (msHook)
            UnhookWindowsHookEx(msHook);
    }
#endif
};

#ifdef Q_OS_WIN
MacroEngine *MacroEngine::Impl::g_engine = nullptr;
#endif

MacroEngine::MacroEngine(QObject *parent, bool testMode)
    : QObject(parent)
    , d(std::make_unique<Impl>())
{
    d->engine = this;
    d->testMode.store(testMode);
#ifdef Q_OS_WIN
    if (!testMode)
        d->startHooks();
#else
    Q_UNUSED(testMode);
#endif
    d->sender = std::thread([this]() { d->senderLoop(); });
    d->worker = std::thread([this]() { d->workerLoop(); });
}

MacroEngine::~MacroEngine()
{
#ifdef Q_OS_WIN
    d->stopHooks();
#endif
    if (d->worker.joinable()) {
        {
            std::lock_guard<std::mutex> lk(d->mutex);
            d->running = false;
            d->cancelAllRuntimeStateLocked();
            d->tasks = {};
            d->shutdownReleased = false;
            d->scheduleLocked(0, [di = d.get()]() {
                di->releaseAllHeld();
                di->shutdownReleased = true;
            });
        }
        d->cv.notify_all();
        {
            std::unique_lock<std::mutex> lk(d->mutex);
            d->cv.wait_for(lk, std::chrono::milliseconds(500), [di = d.get()]() { return di->shutdownReleased; });
            d->quit.store(true);
        }
        d->cv.notify_all();
        d->worker.join();
    }
    // Drain any queued output (including held-key releases) before stopping.
    {
        std::lock_guard<std::mutex> lk(d->outMutex);
        d->outQuit.store(true);
    }
    d->outCv.notify_all();
    if (d->sender.joinable())
        d->sender.join();
}

bool MacroEngine::active() const
{
    return d->enabledAny.load();
}

void MacroEngine::apply(const QVariantMap &config)
{
    const bool activeBefore = d->enabledAny.load();
    bool stoppedRunning = false;
    {
        std::lock_guard<std::mutex> lk(d->mutex);

        const bool wasRunning = d->running;
        std::vector<std::pair<std::string, bool>> oldCombos;
        oldCombos.reserve(d->cfg.combos.size());
        for (const auto &c : d->cfg.combos)
            oldCombos.emplace_back(c.id, c.enabled);
        const Impl::Cfg oldCfg = d->cfg;

        bool newRunning = false;
        Impl::Cfg nc = d->parseConfig(config, newRunning);
        d->cfg = std::move(nc);
        d->running = newRunning;

        auto keyChanged = [](const Key &a, const Key &b) { return !sameKey(a, b); };

        if (!newRunning) {
            d->cancelAllRuntimeLocked();
            stoppedRunning = wasRunning;
        } else {
            // Transient chains are safe to cancel on every apply: re-triggering
            // replays them with the new settings.
            d->cancelDragLocked();
            d->cancelSingleLocked();
            d->cancelRapidLocked();
            d->cancelSimpleLocked();
            d->cancelPrefireLocked();
            d->cancelFastHealLocked();
            d->cancelClickSprintLocked();
            if (!d->cfg.instant.enabled)
                d->cancelInstantLocked();

            // Latches/loops only stop when their keys or mode change, so live
            // delay edits keep an active latch running with the new timing.
            const auto &ow = oldCfg.wallRetake;
            const auto &nw = d->cfg.wallRetake;
            if (!nw.enabled || keyChanged(ow.activation, nw.activation) || keyChanged(ow.toggle, nw.toggle)
                    || keyChanged(ow.shoot, nw.shoot) || keyChanged(ow.wall, nw.wall)
                    || keyChanged(ow.place, nw.place))
                d->cancelWallRetakeLocked();

            const auto &oz = oldCfg.zenn;
            const auto &nz = d->cfg.zenn;
            if (!nz.enabled || oz.stairMode != nz.stairMode || keyChanged(oz.activation, nz.activation)
                    || keyChanged(oz.toggle, nz.toggle) || keyChanged(oz.stair, nz.stair)
                    || keyChanged(oz.rotate, nz.rotate) || keyChanged(oz.wall, nz.wall)
                    || keyChanged(oz.floor, nz.floor) || keyChanged(oz.place, nz.place)
                    || keyChanged(oz.jump, nz.jump))
                d->cancelZennLocked();

            const auto &oa = oldCfg.antiAim;
            const auto &na = d->cfg.antiAim;
            if (!na.enabled || keyChanged(oa.activation, na.activation) || keyChanged(oa.toggle, na.toggle)
                    || keyChanged(oa.crouch, na.crouch))
                d->cancelAntiAimLocked();

            const auto &op = oldCfg.pickup;
            const auto &np = d->cfg.pickup;
            if (!np.enabled || op.toggleMode != np.toggleMode || keyChanged(op.activation, np.activation)
                    || keyChanged(op.toggle, np.toggle) || keyChanged(op.interact, np.interact))
                d->cancelPickupLocked();

            const auto &oc = oldCfg.crouchPeek;
            const auto &ncp = d->cfg.crouchPeek;
            if (!ncp.enabled || keyChanged(oc.toggle, ncp.toggle) || keyChanged(oc.shoot, ncp.shoot)
                    || keyChanged(oc.crouch, ncp.crouch))
                d->cancelCrouchPeekLocked();

            const auto &owp = oldCfg.weapon;
            const auto &nwp = d->cfg.weapon;
            if (!nwp.enabled || owp.styleBefore != nwp.styleBefore || keyChanged(owp.toggle, nwp.toggle)
                    || keyChanged(owp.styleKey, nwp.styleKey) || keyChanged(owp.edit, nwp.edit))
                d->cancelWeaponLocked();

            // Any combo edit (steps, delays, keys, enable flag) cancels an
            // in-flight playback so old and new step lists cannot mix.
            for (const auto &c : d->cfg.combos)
                d->cancelComboLocked(c.id);
            for (const auto &ocmb : oldCombos) {
                const Impl::ComboCfg *existing = d->findCombo(ocmb.first);
                if (!existing) {
                    auto git = d->comboGen.find(ocmb.first);
                    if (git != d->comboGen.end())
                        d->comboGen.erase(git);
                }
            }
            d->scheduleLocked(0, [di = d.get()]() { di->syncInstantBuildTask(); });
        }
        d->updateEnabledAnyLocked();
    }
    if (stoppedRunning)
        emit runningChanged(false);
    if ((d->enabledAny.load()) != activeBefore)
        emit activeChanged();
}

void MacroEngine::stopAll()
{
    {
        std::lock_guard<std::mutex> lk(d->mutex);
        d->running = false;
        d->cancelAllRuntimeLocked();
    }
    emit runningChanged(false);
}

void MacroEngine::setCapturing(bool on)
{
    d->capturing.store(on);
}

void MacroEngine::setTestMode(bool on)
{
    if (d->testMode.load() == on)
        return;
    d->testMode.store(on);
#ifdef Q_OS_WIN
    if (on)
        d->stopHooks();
    else
        d->startHooks();
#endif
}

void MacroEngine::simulateKey(const QString &name, bool down)
{
    const Key key = parseKey(name);
    if (!validKey(key))
        return;
    d->handlePhysical(key, down);
}

QStringList MacroEngine::takeTestActions()
{
    std::lock_guard<std::mutex> lk(d->mutex);
    const QStringList out = d->testActions;
    d->testActions.clear();
    return out;
}

void MacroEngine::clearTestActions()
{
    std::lock_guard<std::mutex> lk(d->mutex);
    d->testActions.clear();
}

bool MacroEngine::macroEnabled(const QString &id) const
{
    std::lock_guard<std::mutex> lk(d->mutex);
    if (id.startsWith(QStringLiteral("combo:"))) {
        const std::string cid = id.mid(6).toStdString();
        const auto *c = d->findCombo(cid);
        return c && c->enabled;
    }
    if (id == QStringLiteral("dragEdit")) return d->cfg.drag.enabled;
    if (id == QStringLiteral("singleEdit")) return d->cfg.singleEdit.enabled;
    if (id == QStringLiteral("doubleEdit")) return d->cfg.doubleEdit.enabled;
    if (id == QStringLiteral("simpleEdit")) return d->cfg.simpleEdit.enabled;
    if (id == QStringLiteral("instantBuild")) return d->cfg.instant.enabled;
    if (id == QStringLiteral("prefire")) return d->cfg.prefire.enabled;
    if (id == QStringLiteral("wallRetake")) return d->cfg.wallRetake.enabled;
    if (id == QStringLiteral("clickSprint")) return d->cfg.clickSprint.enabled;
    if (id == QStringLiteral("zennMantle")) return d->cfg.zenn.enabled;
    if (id == QStringLiteral("crouchPeek")) return d->cfg.crouchPeek.enabled;
    if (id == QStringLiteral("antiAim")) return d->cfg.antiAim.enabled;
    if (id == QStringLiteral("weaponPullout")) return d->cfg.weapon.enabled;
    if (id == QStringLiteral("fastHeal")) return d->cfg.fastHeal.enabled;
    if (id == QStringLiteral("pickup")) return d->cfg.pickup.enabled;
    return false;
}

bool MacroEngine::hookKey(int vk, bool down)
{
#ifdef Q_OS_WIN
    Key key;
    if (vk == KV_LBUTTON || vk == KV_RBUTTON || vk == KV_MBUTTON
            || vk == KV_XBUTTON1 || vk == KV_XBUTTON2) {
        key.kind = KeyKind::MouseButton;
        key.vk = vk;
    } else if (vk == kVkWheelUp || vk == kVkWheelDown) {
        key.kind = KeyKind::Wheel;
        key.vk = vk;
    } else {
        key.kind = KeyKind::Keyboard;
        key.vk = vk;
    }
    return d->handlePhysical(key, down);
#else
    Q_UNUSED(vk);
    Q_UNUSED(down);
    return false;
#endif
}
