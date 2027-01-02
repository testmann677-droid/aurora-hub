import QtQuick
import AuroraHub
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Effects
import "MacroData.js" as Data
import "KeybindsData.js" as Keybinds

Window {
    id: win

    visible: true
    width: 1200
    height: 780
    minimumWidth: 1040
    minimumHeight: 680
    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"
    title: "Aurora Hub"

    readonly property real outer: 0

    // ——————————————— Persisted state ———————————————
    property var toggles: Data.defaultToggles()
    property int stateRev: 0
    property string backgroundMode: "tame"    // "tame" | "vivid" | "fade" | "waves" | "plain"
    property color topoColor: "#E4E4E4"
    property bool glassSheen: true
    property bool cursorLight: true
    property real cursorStrength: 1.0
    property real tabFrost: 0.65
    property string keyboardLayout: "75"
    property real motionSpeed: 1.0
    property var tuneSpeeds: ({})            // "tab.row": percent (50..200)
    property var keybinds: Keybinds.defaultKeybinds()
    property var macroSettings: win.defaultMacroSettings()
    property var hotkeySettings: ({ pauseKey: "F8", menuKey: "" })
    property string currentTab: "editing"
    property string view: "tabs"
    property bool running: false
    property bool hydrated: false

    // ——————————————— Transient UI state ———————————————
    property bool captureOpen: false
    property var captureTarget: null
    property bool searchOpen: false
    property bool settingsOpen: false
    property bool tuneOpen: false
    property string tuneTabId: "editing"
    property string tuneRowId: "dragEdit"
    property string tuneComboId: ""
    property string utilitySubTab: "macros"
    property string qaSearchText: ""

    // Lazy-load flags: heavy sheets and pages exist only after first use.
    property bool tuneEverOpened: false
    property bool settingsEverOpened: false
    property bool keysEverOpened: false
    property string keysQaAction: ""
    property bool pendingSlotPicker: false
    property bool pendingColorPicker: false

    property var searchIndex: Data.buildSearchIndex()

    readonly property var tuningRow: win.tuneRowId === "ownCombo" ? Data.comboRow : Data.findRow(win.tuneTabId, win.tuneRowId)
    readonly property bool tuningChecked: {
        win.stateRev
        win.macroSettings
        if (win.tuneRowId === "ownCombo") {
            var cb = win.findComboObj(win.macroSettings, win.tuneComboId)
            return cb ? cb.enabled === true : false
        }
        return win.isOnAt(win.tuneTabId, win.tuneRowId)
    }

    // ——————————————— Macro settings helpers ———————————————
    function defaultMacroSettings() {
        return {
            dragEdit: {
                activationKey: "", toggleKey: "", delayMs: 15,
                stylesEnabled: false, styleChoice: "",
                styleWhen: "before", styleDelayMs: 30,
                slots: { edit: 0, selectEdit: 0, shotgun: 0, pickaxe: 0, sprint: 0 }
            },
            singleEdit: {
                activationKey: "", toggleKey: "", delayMs: 18,
                slots: { edit: 0, selectEdit: 0 }
            },
            doubleEdit: {
                activationKey: "", toggleKey: "", delayMs: 24, chainDelayMs: 40,
                slots: { edit: 0, selectEdit: 0 }
            },
            simpleEdit: {
                activationKey: "", toggleKey: "", delayMs: 12,
                slots: { edit: 0 }
            },
            instantBuild: {
                toggleKey: "",
                slots: { placeBuilding: 0 }
            },
            prefire: {
                activationKey: "", toggleKey: "", delayMs: 14,
                slots: { shoot: 0, wall: 0, placeBuilding: 0 }
            },
            wallRetake: {
                activationKey: "", toggleKey: "",
                slots: { shoot: 0, wall: 0, placeBuilding: 0 }
            },
            clickSprint: {
                toggleKey: "", delayMs: 10,
                slots: { shoot: 0, sprint: 0 }
            },
            zennMantle: {
                activationKey: "", toggleKey: "", mode: "stair",
                spaceDelayMs: 16, floorDelayMs: 20,
                slots: { stair: 0, rotate: 0, wall: 0, floor: 0, placeBuilding: 0, jump: 0 }
            },
            crouchPeek: {
                toggleKey: "", delayMs: 10,
                slots: { shoot: 0, crouch: 0 }
            },
            antiAim: {
                activationKey: "", toggleKey: "", delayMs: 20,
                slots: { crouch: 0 }
            },
            weaponPullout: {
                toggleKey: "", styleChoice: "shotgun", styleWhen: "before", delayMs: 22,
                slots: { edit: 0, shotgun: 0, pickaxe: 0, sprint: 0 }
            },
            fastHeal: {
                activationKey: "", toggleKey: "", delayMs: 15,
                slots: { util: 0, shoot: 0 }
            },
            pickup: {
                activationKey: "", toggleKey: "", mode: "hold", delayMs: 20,
                slots: { interact: 0 }
            },
            ownCombo: { combos: [] }
        }
    }
    function clampMs(v) {
        var n = Number(v)
        if (!(n >= 0))
            n = 0
        return Math.max(0, Math.min(100, Math.round(n)))
    }
    function isPlainObject(v) {
        return !!v && typeof v === "object" && !Array.isArray(v)
    }
    function cleanSteps(steps) {
        var out = []
        if (!Array.isArray(steps))
            return out
        for (var i = 0; i < steps.length && i < 32; i++) {
            var s = steps[i]
            if (!s || typeof s !== "object")
                continue
            var key = typeof s.key === "string" ? s.key : ""
            if (key === "")
                continue
            out.push({ key: key, delayMs: win.clampMs(s.delayMs !== undefined ? s.delayMs : 15) })
        }
        return out
    }
    function cleanMacroSettings(src) {
        var d = win.defaultMacroSettings()
        if (!win.isPlainObject(src))
            return d
        var ids = ["dragEdit", "singleEdit", "doubleEdit", "simpleEdit", "instantBuild",
                   "prefire", "wallRetake", "clickSprint", "zennMantle", "crouchPeek",
                   "antiAim", "weaponPullout", "fastHeal", "pickup"]
        for (var i = 0; i < ids.length; i++) {
            var id = ids[i]
            var raw = src[id]
            if (!win.isPlainObject(raw))
                continue
            var m = d[id]
            if (typeof raw.activationKey === "string")
                m.activationKey = raw.activationKey
            if (typeof raw.toggleKey === "string")
                m.toggleKey = raw.toggleKey
            if (typeof raw.stylesEnabled === "boolean")
                m.stylesEnabled = raw.stylesEnabled
            if (typeof raw.styleWhen === "string")
                m.styleWhen = raw.styleWhen === "after" ? "after" : "before"
            if (typeof raw.styleChoice === "string" && (raw.styleChoice === "" || raw.styleChoice === "shotgun" || raw.styleChoice === "pickaxe" || raw.styleChoice === "sprint"))
                m.styleChoice = raw.styleChoice
            if (id === "weaponPullout" && m.styleChoice === "")
                m.styleChoice = "shotgun"
            if (id === "dragEdit" && m.styleChoice === "" && win.isPlainObject(raw.styles)) {
                if (raw.styles.shotgun === true)
                    m.styleChoice = "shotgun"
                else if (raw.styles.pickaxe === true)
                    m.styleChoice = "pickaxe"
                else if (raw.styles.sprint === true)
                    m.styleChoice = "sprint"
            }
            if (id === "zennMantle")
                m.mode = raw.mode === "wallFloor" ? "wallFloor" : "stair"
            else if (id === "pickup")
                m.mode = raw.mode === "toggle" ? "toggle" : "hold"
            var numKeys = ["delayMs", "styleDelayMs", "chainDelayMs", "spaceDelayMs", "floorDelayMs"]
            for (var n = 0; n < numKeys.length; n++) {
                var nk = numKeys[n]
                if (typeof m[nk] === "number" && typeof raw[nk] === "number")
                    m[nk] = win.clampMs(raw[nk])
            }
            if (win.isPlainObject(raw.slots)) {
                for (var sk in m.slots) {
                    if (raw.slots[sk] === 0 || raw.slots[sk] === 1)
                        m.slots[sk] = raw.slots[sk]
                }
            }
            if (id === "pickup" && raw.slot === 1)
                m.slots.interact = 1
            if (typeof m.activationKey === "string" && m.activationKey !== "" && Keybinds.keyMatches(m.activationKey, m.toggleKey))
                m.toggleKey = ""
        }
        if (win.isPlainObject(src.ownCombo) && Array.isArray(src.ownCombo.combos)) {
            var combos = []
            var seen = {}
            for (var c = 0; c < src.ownCombo.combos.length && c < 32; c++) {
                var rc = src.ownCombo.combos[c]
                if (!win.isPlainObject(rc))
                    continue
                var cid = String(rc.id || ("c" + (combos.length + 1))).trim()
                if (cid === "" || seen[cid] || cid.indexOf(":") >= 0)
                    continue
                seen[cid] = true
                var nm = String(rc.name || ("Combo " + (combos.length + 1))).trim()
                if (nm === "")
                    nm = "Combo " + (combos.length + 1)
                if (nm.length > 28)
                    nm = nm.substring(0, 28)
                var combo = {
                    id: cid, name: nm,
                    activationKey: typeof rc.activationKey === "string" ? rc.activationKey : "",
                    toggleKey: typeof rc.toggleKey === "string" ? rc.toggleKey : "",
                    enabled: rc.enabled === true,
                    steps: win.cleanSteps(rc.steps)
                }
                if (combo.activationKey !== "" && Keybinds.keyMatches(combo.activationKey, combo.toggleKey))
                    combo.toggleKey = ""
                combos.push(combo)
            }
            d.ownCombo.combos = combos
        }
        return d
    }
    function cloneMacroSettings() {
        var s = win.macroSettings || win.defaultMacroSettings()
        return JSON.parse(JSON.stringify(s))
    }
    function findComboObj(settings, comboId) {
        var s = settings || win.macroSettings
        if (!s || !s.ownCombo || !Array.isArray(s.ownCombo.combos))
            return null
        for (var i = 0; i < s.ownCombo.combos.length; i++) {
            if (s.ownCombo.combos[i].id === comboId)
                return s.ownCombo.combos[i]
        }
        return null
    }
    function tabForMacro(macroId) {
        if (["dragEdit", "singleEdit", "doubleEdit", "simpleEdit"].indexOf(macroId) >= 0)
            return "editing"
        if (["instantBuild", "prefire", "wallRetake"].indexOf(macroId) >= 0)
            return "building"
        if (["clickSprint", "zennMantle", "crouchPeek", "antiAim"].indexOf(macroId) >= 0)
            return "movement"
        if (["weaponPullout", "fastHeal", "pickup"].indexOf(macroId) >= 0)
            return "utility"
        return ""
    }
    function noActivationMacro(rowId) {
        return rowId === "instantBuild" || rowId === "clickSprint" || rowId === "crouchPeek" || rowId === "weaponPullout" || rowId === "ownCombo"
    }
    function resolvedKey(action, slot) {
        var arr = win.keybinds && win.keybinds[action] ? win.keybinds[action] : []
        var s = slot === 1 ? 1 : 0
        if (arr[s] && arr[s] !== "")
            return arr[s]
        var other = s === 0 ? 1 : 0
        if (arr[other] && arr[other] !== "")
            return arr[other]
        return ""
    }
    function setKeybind(bindId, slot, key) {
        var next = {}
        for (var id in win.keybinds)
            next[id] = win.keybinds[id].slice()
        if (!next[bindId])
            next[bindId] = ["", ""]
        var s = slot === 1 ? 1 : 0
        next[bindId][s] = key
        if (key !== "" && Keybinds.keyMatches(next[bindId][1 - s], key))
            next[bindId][1 - s] = ""
        win.keybinds = next
        if (bindId === "placeBuilding" && key !== "" && Keybinds.isMouseKey(key) !== true) {
            var msNext = win.cloneMacroSettings()
            if (msNext.instantBuild && msNext.instantBuild.slots)
                msNext.instantBuild.slots.placeBuilding = s
            win.macroSettings = msNext
        }
        win.scheduleSave()
        win.syncMacros()
        toast.show(key === "" ? Keybinds.bindLabel(bindId) + " key cleared" : Keybinds.bindLabel(bindId) + " set to " + key)
    }
    function clearKeybind(bindId) {
        var next = {}
        for (var id in win.keybinds)
            next[id] = win.keybinds[id].slice()
        next[bindId] = ["", ""]
        win.keybinds = next
        win.scheduleSave()
        win.syncMacros()
        toast.show(Keybinds.bindLabel(bindId) + " keys removed")
    }
    function clearKeybindSlot(bindId, slot) {
        var next = {}
        for (var id in win.keybinds)
            next[id] = win.keybinds[id].slice()
        if (!next[bindId])
            next[bindId] = ["", ""]
        var s = slot === 1 ? 1 : 0
        next[bindId][s] = ""
        win.keybinds = next
        win.scheduleSave()
        win.syncMacros()
        toast.show(Keybinds.bindLabel(bindId) + " key removed")
    }
    function clearMacroKey(macroId, field) {
        win.setMacroField(macroId, field, "")
        toast.show("Macro key removed")
    }
    function setMacroField(macroId, field, value) {
        var next = win.cloneMacroSettings()
        if (String(macroId).indexOf("combo:") === 0) {
            var cid = String(macroId).substring(6)
            var combo = win.findComboObj(next, cid)
            if (!combo)
                return
            if (field === "name") {
                var nm = String(value === undefined || value === null ? "" : value).trim()
                if (nm === "")
                    return
                combo.name = nm.substring(0, 28)
            } else if (field === "enabled") {
                combo.enabled = value === true
            } else if (field === "activationKey" || field === "toggleKey") {
                var ck = String(value || "")
                combo[field] = ck
                if (field === "activationKey" && ck !== "" && Keybinds.keyMatches(ck, combo.toggleKey))
                    combo.toggleKey = ""
                else if (field === "toggleKey" && ck !== "" && Keybinds.keyMatches(ck, combo.activationKey))
                    combo.activationKey = ""
            } else if (field === "steps") {
                combo.steps = win.cleanSteps(value)
            }
            win.macroSettings = next
            win.stateRev += 1
            win.scheduleSave()
            win.syncMacros()
            return
        }
        var m = next[macroId]
        if (!m)
            return
        if (field === "delayMs" || field === "styleDelayMs" || field === "chainDelayMs" || field === "spaceDelayMs" || field === "floorDelayMs") {
            value = win.clampMs(value)
        } else if (field === "activationKey" || field === "toggleKey") {
            var k = String(value || "")
            if (field === "activationKey") {
                m.activationKey = k
                if (k !== "" && Keybinds.keyMatches(k, m.toggleKey))
                    m.toggleKey = ""
            } else {
                m.toggleKey = k
                if (k !== "" && Keybinds.keyMatches(k, m.activationKey))
                    m.activationKey = ""
            }
            win.macroSettings = next
            win.stateRev += 1
            win.scheduleSave()
            win.syncMacros()
            return
        } else if (field === "styleChoice") {
            value = (value === "shotgun" || value === "pickaxe" || value === "sprint") ? value : ""
        } else if (field === "styleWhen") {
            value = value === "after" ? "after" : "before"
        } else if (field === "mode") {
            if (macroId === "zennMantle")
                value = value === "wallFloor" ? "wallFloor" : "stair"
            else if (macroId === "pickup")
                value = value === "toggle" ? "toggle" : "hold"
        } else if (field === "stylesEnabled") {
            value = value === true
        }
        m[field] = value
        win.macroSettings = next
        win.stateRev += 1
        win.scheduleSave()
        win.syncMacros()
    }
    function chooseMacroStyle(macroId, styleId) {
        if (macroId !== "dragEdit" && macroId !== "weaponPullout")
            return
        if (styleId !== "shotgun" && styleId !== "pickaxe" && styleId !== "sprint")
            return
        var next = win.cloneMacroSettings()
        var m = next[macroId]
        if (!m)
            return
        m.styleChoice = (macroId === "weaponPullout" || m.styleChoice !== styleId) ? styleId : ""
        win.macroSettings = next
        win.stateRev += 1
        win.scheduleSave()
        win.syncMacros()
    }
    function setMacroSlot(macroId, slotKey, slot) {
        var next = win.cloneMacroSettings()
        var s = slot === 1 ? 1 : 0
        if (macroId === "pickup") {
            next.pickup.slots.interact = s
        } else if (next[macroId] && next[macroId].slots && next[macroId].slots[slotKey] !== undefined) {
            next[macroId].slots[slotKey] = s
        }
        win.macroSettings = next
        win.stateRev += 1
        win.scheduleSave()
        win.syncMacros()
    }
    function resetMacro(macroId) {
        var next = win.cloneMacroSettings()
        var d = win.defaultMacroSettings()
        if (next[macroId] && d[macroId])
            next[macroId] = d[macroId]
        win.macroSettings = next
        win.stateRev += 1
        win.scheduleSave()
        win.syncMacros()
        toast.show("Defaults restored")
    }
    function resolvedSlotKey(macro, bindKey) {
        if (!macro || !macro.slots)
            return ""
        return win.resolvedKey(bindKey, macro.slots[bindKey] !== undefined ? macro.slots[bindKey] : 0)
    }
    function styleKeyFor(macro) {
        if (!macro || !macro.styleChoice)
            return ""
        var slot = macro.slots && macro.slots[macro.styleChoice] !== undefined ? macro.slots[macro.styleChoice] : 0
        return win.resolvedKey(macro.styleChoice, slot)
    }
    function macroConfig() {
        var s = win.macroSettings
        var drag = s.dragEdit, single = s.singleEdit, rapid = s.doubleEdit, simple = s.simpleEdit
        var inst = s.instantBuild, pre = s.prefire, wr = s.wallRetake, cs = s.clickSprint
        var zenn = s.zennMantle, cp = s.crouchPeek, aa = s.antiAim, wp = s.weaponPullout
        var fh = s.fastHeal, pk = s.pickup
        var placeKb = Keybinds.keyboardKey(win.keybinds, "placeBuilding")
        var combos = []
        var list = s.ownCombo && Array.isArray(s.ownCombo.combos) ? s.ownCombo.combos : []
        for (var i = 0; i < list.length; i++) {
            var cb = list[i]
            var steps = []
            for (var j = 0; j < cb.steps.length; j++)
                steps.push({ key: cb.steps[j].key, delayMs: win.clampMs(cb.steps[j].delayMs) })
            combos.push({
                id: cb.id, enabled: cb.enabled === true,
                activationKey: cb.activationKey || "", toggleKey: cb.toggleKey || "",
                steps: steps
            })
        }
        return {
            running: win.running,
            hotkeys: {
                pauseKey: win.hotkeySettings ? String(win.hotkeySettings.pauseKey || "") : "F8",
                menuKey: win.hotkeySettings ? String(win.hotkeySettings.menuKey || "") : ""
            },
            macros: {
                dragEdit: {
                    enabled: win.isOnAt("editing", "dragEdit"),
                    activationKey: drag.activationKey || "", toggleKey: drag.toggleKey || "",
                    delayMs: win.clampMs(drag.delayMs),
                    stylesEnabled: drag.stylesEnabled === true,
                    styleKey: drag.stylesEnabled ? win.styleKeyFor(drag) : "",
                    styleWhen: drag.styleWhen === "after" ? "after" : "before",
                    styleDelayMs: win.clampMs(drag.styleDelayMs),
                    editKey: win.resolvedSlotKey(drag, "edit"),
                    selectKey: win.resolvedSlotKey(drag, "selectEdit")
                },
                singleEdit: {
                    enabled: win.isOnAt("editing", "singleEdit"),
                    activationKey: single.activationKey || "", toggleKey: single.toggleKey || "",
                    delayMs: win.clampMs(single.delayMs),
                    editKey: win.resolvedSlotKey(single, "edit"),
                    selectKey: win.resolvedSlotKey(single, "selectEdit")
                },
                doubleEdit: {
                    enabled: win.isOnAt("editing", "doubleEdit"),
                    activationKey: rapid.activationKey || "", toggleKey: rapid.toggleKey || "",
                    delayMs: win.clampMs(rapid.delayMs),
                    chainDelayMs: win.clampMs(rapid.chainDelayMs),
                    editKey: win.resolvedSlotKey(rapid, "edit"),
                    selectKey: win.resolvedSlotKey(rapid, "selectEdit")
                },
                simpleEdit: {
                    enabled: win.isOnAt("editing", "simpleEdit"),
                    activationKey: simple.activationKey || "", toggleKey: simple.toggleKey || "",
                    delayMs: win.clampMs(simple.delayMs),
                    editKey: win.resolvedSlotKey(simple, "edit")
                },
                instantBuild: {
                    enabled: win.isOnAt("building", "instantBuild"),
                    toggleKey: inst.toggleKey || "",
                    placeKey: Keybinds.isMouseOnly(win.keybinds, "placeBuilding") === true
                        ? "" : win.resolvedSlotKey(inst, "placeBuilding")
                },
                prefire: {
                    enabled: win.isOnAt("building", "prefire"),
                    activationKey: pre.activationKey || "", toggleKey: pre.toggleKey || "",
                    delayMs: win.clampMs(pre.delayMs),
                    shootKey: win.resolvedSlotKey(pre, "shoot"),
                    wallKey: win.resolvedSlotKey(pre, "wall"),
                    placeKey: win.resolvedSlotKey(pre, "placeBuilding")
                },
                wallRetake: {
                    enabled: win.isOnAt("building", "wallRetake"),
                    activationKey: wr.activationKey || "", toggleKey: wr.toggleKey || "",
                    shootKey: win.resolvedSlotKey(wr, "shoot"),
                    wallKey: win.resolvedSlotKey(wr, "wall"),
                    placeKey: win.resolvedSlotKey(wr, "placeBuilding")
                },
                clickSprint: {
                    enabled: win.isOnAt("movement", "clickSprint"),
                    toggleKey: cs.toggleKey || "",
                    delayMs: win.clampMs(cs.delayMs),
                    shootKey: win.resolvedSlotKey(cs, "shoot"),
                    sprintKey: win.resolvedSlotKey(cs, "sprint")
                },
                zennMantle: {
                    enabled: win.isOnAt("movement", "zennMantle"),
                    activationKey: zenn.activationKey || "", toggleKey: zenn.toggleKey || "",
                    mode: zenn.mode === "wallFloor" ? "wallFloor" : "stair",
                    spaceDelayMs: win.clampMs(zenn.spaceDelayMs),
                    floorDelayMs: win.clampMs(zenn.floorDelayMs),
                    stairKey: win.resolvedSlotKey(zenn, "stair"),
                    rotateKey: win.resolvedSlotKey(zenn, "rotate"),
                    wallKey: win.resolvedSlotKey(zenn, "wall"),
                    floorKey: win.resolvedSlotKey(zenn, "floor"),
                    placeKey: win.resolvedSlotKey(zenn, "placeBuilding"),
                    jumpKey: win.resolvedSlotKey(zenn, "jump")
                },
                crouchPeek: {
                    enabled: win.isOnAt("movement", "crouchPeek"),
                    toggleKey: cp.toggleKey || "",
                    delayMs: win.clampMs(cp.delayMs),
                    shootKey: win.resolvedSlotKey(cp, "shoot"),
                    crouchKey: win.resolvedSlotKey(cp, "crouch")
                },
                antiAim: {
                    enabled: win.isOnAt("movement", "antiAim"),
                    activationKey: aa.activationKey || "", toggleKey: aa.toggleKey || "",
                    delayMs: win.clampMs(aa.delayMs),
                    crouchKey: win.resolvedSlotKey(aa, "crouch")
                },
                weaponPullout: {
                    enabled: win.isOnAt("utility", "weaponPullout"),
                    toggleKey: wp.toggleKey || "",
                    styleKey: win.styleKeyFor(wp),
                    styleWhen: wp.styleWhen === "after" ? "after" : "before",
                    delayMs: win.clampMs(wp.delayMs),
                    editKey: win.resolvedSlotKey(wp, "edit")
                },
                fastHeal: {
                    enabled: win.isOnAt("utility", "fastHeal"),
                    activationKey: fh.activationKey || "", toggleKey: fh.toggleKey || "",
                    delayMs: win.clampMs(fh.delayMs),
                    utilKey: win.resolvedSlotKey(fh, "util"),
                    shootKey: win.resolvedSlotKey(fh, "shoot")
                },
                pickup: {
                    enabled: win.isOnAt("utility", "pickup"),
                    activationKey: pk.activationKey || "", toggleKey: pk.toggleKey || "",
                    mode: pk.mode === "toggle" ? "toggle" : "hold",
                    delayMs: win.clampMs(pk.delayMs),
                    interactKey: win.resolvedSlotKey(pk, "interact")
                },
                ownCombo: { combos: combos }
            }
        }
    }
    function syncMacros() {
        if (!win.hydrated)
            return
        Macros.apply(win.macroConfig())
    }

    // ——————————————— Global hotkeys ———————————————
    function hotkeySequence(key) {
        var k = String(key || "").trim()
        if (k === "")
            return ""
        var map = {
            "L Alt": "Alt", "R Alt": "Alt", "LeftCtrl": "Ctrl", "RightCtrl": "Ctrl",
            "LShift": "Shift", "RShift": "Shift", "CapsLock": "Capslock", "Esc": "Esc",
            "Enter": "Return", "Space": "Space", "Backspace": "Backspace", "Tab": "Tab",
            "Insert": "Insert", "Delete": "Delete", "Home": "Home", "End": "End",
            "PgUp": "PgUp", "PgDn": "PgDown", "Up": "Up", "Down": "Down",
            "Left": "Left", "Right": "Right", "PrtSc": "Print", "Pause": "Pause",
            "ScrollLock": "ScrollLock", "Menu": "Menu", "Win": "Meta"
        }
        if (map[k] !== undefined)
            return map[k]
        if (/^F([1-9]|1[0-9]|2[0-4])$/.test(k) || /^[A-Z]$/.test(k) || /^[0-9]$/.test(k))
            return k
        return ""
    }
    function setHotkeyField(field, value) {
        if (field !== "pauseKey" && field !== "menuKey")
            return
        var next = {
            pauseKey: win.hotkeySettings ? String(win.hotkeySettings.pauseKey || "") : "F8",
            menuKey: win.hotkeySettings ? String(win.hotkeySettings.menuKey || "") : ""
        }
        var k = String(value || "")
        next[field] = k
        var other = field === "pauseKey" ? "menuKey" : "pauseKey"
        if (k !== "" && next[other] !== "" && Keybinds.keyMatches(k, next[other]))
            next[other] = ""
        win.hotkeySettings = next
        win.stateRev += 1
        win.scheduleSave()
        win.syncMacros()
        toast.show((field === "pauseKey" ? "Pause key" : "Menu key") + (k === "" ? " removed" : " set to " + k))
    }
    function clearHotkeyField(field) {
        win.setHotkeyField(field, "")
    }
    function pauseKeyLabel() {
        return win.hotkeySettings ? String(win.hotkeySettings.pauseKey || "") : ""
    }
    function toggleMenuWindow() {
        if (win.visible && win.active) {
            win.hide()
        } else {
            win.show()
            win.raise()
            win.requestActivate()
        }
    }

    // ——————————————— Key capture ———————————————
    function requestBindCapture(bindId, slot) {
        Macros.setCapturing(true)
        win.captureTarget = { kind: "bind", bindId: bindId, slot: slot }
        win.captureOpen = true
        captureOverlay.sequenceMode = false
        captureOverlay.begin("Bind " + Keybinds.bindLabel(bindId) + (slot === 1 ? " · second key" : " · first key"))
    }
    function requestMacroKeyCapture(macroId, field) {
        var isCombo = String(macroId).indexOf("combo:") === 0
        Macros.setCapturing(true)
        win.captureTarget = { kind: isCombo ? "combo" : "macro", macroId: macroId, field: field }
        win.captureOpen = true
        captureOverlay.sequenceMode = false
        captureOverlay.begin(field === "toggleKey" ? "Toggle key" : "Activation key")
    }
    function requestHotkeyCapture(field) {
        if (field !== "pauseKey" && field !== "menuKey")
            return
        Macros.setCapturing(true)
        win.captureTarget = { kind: "hotkey", field: field }
        win.captureOpen = true
        captureOverlay.sequenceMode = false
        captureOverlay.begin(field === "pauseKey" ? "Pause key" : "Toggle menu key")
    }
    function finishCapture(key) {
        var t = win.captureTarget
        Macros.setCapturing(false)
        win.captureOpen = false
        win.captureTarget = null
        if (!t)
            return
        if (t.kind === "bind")
            win.setKeybind(t.bindId, t.slot, key)
        else if (t.kind === "hotkey")
            win.setHotkeyField(t.field, key)
        else if (t.kind === "macro" || t.kind === "combo")
            win.setMacroField(t.macroId, t.field, key)
    }
    function requestComboRecord(comboId) {
        var c = win.findComboObj(win.macroSettings, comboId)
        Macros.setCapturing(true)
        win.captureTarget = { kind: "sequence", comboId: comboId }
        win.captureOpen = true
        captureOverlay.beginSequence("Record " + (c ? c.name : "combo"))
    }
    function finishSequence(keys) {
        var t = win.captureTarget
        Macros.setCapturing(false)
        win.captureOpen = false
        win.captureTarget = null
        captureOverlay.sequenceMode = false
        if (!t || t.kind !== "sequence" || !Array.isArray(keys) || keys.length === 0)
            return
        var steps = []
        for (var i = 0; i < keys.length && i < 32; i++)
            steps.push({ key: String(keys[i]), delayMs: 15 })
        win.setMacroField("combo:" + t.comboId, "steps", steps)
        toast.show("Sequence recorded · " + steps.length + " keys")
    }
    function cancelCapture() {
        Macros.setCapturing(false)
        win.captureOpen = false
        win.captureTarget = null
        captureOverlay.sequenceMode = false
    }
    function activationKeyFor(rowId) {
        var rid = String(rowId)
        if (rid.indexOf("combo:") === 0) {
            var cb = win.findComboObj(win.macroSettings, rid.substring(6))
            return cb ? (cb.activationKey || "") : ""
        }
        if (win.noActivationMacro(rid))
            return null
        var m = win.macroSettings[rid]
        if (!m || typeof m.activationKey !== "string")
            return null
        return m.activationKey
    }
    function requestActivationCapture(rowId) {
        var rid = String(rowId)
        if (rid.indexOf("combo:") === 0) {
            win.requestMacroKeyCapture(rid, "activationKey")
        } else if (rid === "ownCombo") {
            var cid = win.tuneComboId
            if (!win.findComboObj(win.macroSettings, cid)) {
                var cs = win.macroSettings.ownCombo.combos
                cid = cs.length > 0 ? cs[0].id : ""
            }
            if (cid !== "")
                win.requestMacroKeyCapture("combo:" + cid, "activationKey")
        } else if (!win.noActivationMacro(rid)) {
            win.requestMacroKeyCapture(rid, "activationKey")
        }
    }

    // ——————————————— State helpers ———————————————
    function isOnAt(tabId, rowId) {
        var rid = String(rowId)
        if (rid.indexOf("combo:") === 0) {
            var cb = win.findComboObj(win.macroSettings, rid.substring(6))
            return cb ? cb.enabled === true : false
        }
        return win.toggles[tabId + "." + rid] === true
    }
    function setToggleAt(tabId, rowId, value) {
        var rid = String(rowId)
        if (rid.indexOf("combo:") === 0) {
            win.setMacroField(rid, "enabled", value === true)
            return
        }
        var next = {}
        for (var k in win.toggles)
            next[k] = win.toggles[k]
        next[tabId + "." + rid] = value === true
        win.toggles = next
        win.stateRev += 1
        win.scheduleSave()
        win.syncMacros()
    }
    function countOn(tabId) {
        win.stateRev
        win.macroSettings
        var list = Data.rows[tabId] || []
        var n = 0
        for (var i = 0; i < list.length; i++) {
            if (win.isOnAt(tabId, list[i].id))
                n += 1
        }
        if (tabId === "utility")
            n += win.combosOn()
        return n
    }
    function combosOn() {
        win.stateRev
        var combos = win.macroSettings.ownCombo && Array.isArray(win.macroSettings.ownCombo.combos) ? win.macroSettings.ownCombo.combos : []
        var n = 0
        for (var c = 0; c < combos.length; c++) {
            if (combos[c].enabled === true)
                n += 1
        }
        return n
    }
    function combosTotal() {
        win.stateRev
        var combos = win.macroSettings.ownCombo && Array.isArray(win.macroSettings.ownCombo.combos) ? win.macroSettings.ownCombo.combos : []
        return combos.length
    }
    function totalOn() {
        win.stateRev
        var n = 0
        for (var t = 0; t < Data.tabs.length; t++)
            n += win.countOn(Data.tabs[t].id)
        return n
    }
    function utilitySubTabs() {
        win.macroSettings
        var out = [{ id: "macros", label: "Macros" }]
        var combos = win.macroSettings.ownCombo && Array.isArray(win.macroSettings.ownCombo.combos) ? win.macroSettings.ownCombo.combos : []
        for (var i = 0; i < combos.length; i++)
            out.push({ id: combos[i].id, label: combos[i].name })
        return out
    }
    function utilityRowsForDisplay() {
        win.macroSettings
        win.utilitySubTab
        if (win.utilitySubTab === "" || win.utilitySubTab === "macros")
            return Data.rows.utility || []
        var cb = win.findComboObj(win.macroSettings, win.utilitySubTab)
        if (!cb)
            return Data.rows.utility || []
        var n = cb.steps ? cb.steps.length : 0
        return [{
            id: "combo:" + cb.id,
            title: cb.name,
            desc: "Custom combo · " + n + (n === 1 ? " key" : " keys"),
            key: "", icon: "list", wait: 15, hold: 1, tiles: 0
        }]
    }
    function selectUtilitySubTab(id) {
        var sid = String(id || "macros")
        if (sid !== "macros" && !win.findComboObj(win.macroSettings, sid))
            return
        win.utilitySubTab = sid
        if (sid !== "macros")
            win.tuneComboId = sid
        win.stateRev += 1
    }
    function addCombo(openEditor) {
        var next = win.cloneMacroSettings()
        var combos = next.ownCombo.combos
        if (combos.length >= 32) {
            toast.show("Combo limit reached (32)")
            return ""
        }
        var n = combos.length + 1
        var id = "c" + n
        var exists = true
        while (exists) {
            exists = false
            for (var i = 0; i < combos.length; i++) {
                if (combos[i].id === id) { exists = true; break }
            }
            if (exists) { n += 1; id = "c" + n }
        }
        var combo = { id: id, name: "Combo " + n, activationKey: "", toggleKey: "", enabled: false, steps: [] }
        combos.push(combo)
        win.macroSettings = next
        win.utilitySubTab = id
        win.tuneTabId = "utility"
        win.tuneRowId = "ownCombo"
        win.tuneComboId = id
        win.stateRev += 1
        if (openEditor !== false) {
            win.view = "tabs"
            win.searchOpen = false
            win.currentTab = "utility"
            win.tuneOpen = true
        }
        win.scheduleSave()
        win.syncMacros()
        return id
    }
    function selectCombo(comboId) {
        if (!win.findComboObj(win.macroSettings, comboId))
            return
        win.tuneComboId = comboId
        if (win.findComboObj(win.macroSettings, comboId))
            win.utilitySubTab = comboId
        win.stateRev += 1
    }
    function comboFieldChanged(comboId, field, value) {
        win.setMacroField("combo:" + comboId, field, value)
    }
    function comboStepsChanged(comboId, steps) {
        win.setMacroField("combo:" + comboId, "steps", steps)
    }
    function deleteCombo(comboId) {
        var next = win.cloneMacroSettings()
        var combos = next.ownCombo.combos
        var idx = -1
        for (var i = 0; i < combos.length; i++) {
            if (combos[i].id === comboId) { idx = i; break }
        }
        if (idx < 0)
            return
        combos.splice(idx, 1)
        win.macroSettings = next
        var nextId = ""
        if (win.tuneComboId !== comboId && win.findComboObj(next, win.tuneComboId))
            nextId = win.tuneComboId
        else if (combos.length > 0)
            nextId = combos[Math.min(idx, combos.length - 1)].id
        if (win.tuneComboId === comboId)
            win.tuneComboId = nextId
        if (win.utilitySubTab === comboId)
            win.utilitySubTab = nextId === "" ? "macros" : nextId
        win.stateRev += 1
        win.scheduleSave()
        win.syncMacros()
        toast.show("Combo deleted")
    }

    function tabIndex(id) {
        for (var i = 0; i < Data.tabs.length; i++) {
            if (Data.tabs[i].id === id)
                return i
        }
        return 0
    }
    function switchTab(id) {
        win.searchOpen = false
        win.view = "tabs"
        if (win.currentTab !== id)
            win.currentTab = id
    }
    function toggleRunning() {
        win.running = !win.running
        toast.show(win.running ? "Macros running" : "Macros paused")
    }
    function tuneSpeedFor(tabId, rowId) {
        var s = win.tuneSpeeds[tabId + "." + rowId]
        return (typeof s === "number" && s >= 50 && s <= 200) ? Math.round(s) : 100
    }
    function setTuneSpeed(tabId, rowId, pct) {
        var next = {}
        for (var k in win.tuneSpeeds)
            next[k] = win.tuneSpeeds[k]
        next[tabId + "." + rowId] = Math.max(50, Math.min(200, Math.round(pct)))
        win.tuneSpeeds = next
        win.scheduleSave()
    }
    function openTune(tabId, rowId) {
        win.view = "tabs"
        win.searchOpen = false
        win.currentTab = tabId
        win.tuneTabId = tabId
        win.tuneRowId = rowId
        var rid = String(rowId)
        if (rid.indexOf("combo:") === 0) {
            var cid = rid.substring(6)
            win.tuneRowId = "ownCombo"
            win.tuneComboId = cid
            win.utilitySubTab = cid
        } else if (rid === "ownCombo") {
            if (win.findComboObj(win.macroSettings, win.tuneComboId)) {
                win.utilitySubTab = win.tuneComboId
            } else {
                var cs = win.macroSettings.ownCombo.combos
                if (cs.length > 0) {
                    win.tuneComboId = cs[0].id
                    win.utilitySubTab = cs[0].id
                } else {
                    win.tuneComboId = ""
                }
            }
        } else {
            win.tuneComboId = ""
        }
        win.tuneOpen = true
    }
    function openSettings() {
        win.searchOpen = false
        win.settingsOpen = true
    }
    function activateSearchResult(kind, tabId, rowId) {
        if (kind === "tab")
            win.switchTab(tabId)
        else if (kind === "macro")
            win.openTune(tabId, rowId)
        else if (kind === "combo") {
            win.switchTab("utility")
            var cs = win.macroSettings.ownCombo.combos
            if (cs.length === 0)
                win.addCombo(true)
            else
                win.openTune("utility", "ownCombo")
        } else if (kind === "settings")
            win.openSettings()
    }
    function handleBrandAction(action) {
        if (action === "overview") {
            win.searchOpen = false
            win.view = "overview"
        } else if (action === "settings") {
            win.openSettings()
        } else if (action === "checkUpdates") {
            Updater.checkForUpdates()
            toast.show("Checking for updates…")
        } else if (action === "quit") {
            App.quit()
        }
    }
    function handleEscape() {
        if (win.captureOpen) {
            captureOverlay.cancel()
            win.cancelCapture()
            return
        }
        var kp = keysLoader.item
        if (kp && kp.inspectorOpen && win.currentTab === "keys") {
            kp.closeInspector()
            return
        }
        if (brandMenu.opened) {
            brandMenu.close()
            return
        }
        if (win.settingsOpen)
            win.settingsOpen = false
        else if (win.tuneOpen)
            win.tuneOpen = false
        else if (win.searchOpen)
            win.searchOpen = false
        else if (win.view === "overview")
            win.view = "tabs"
    }

    // ——————————————— Config persistence ———————————————
    function canonicalBackground(mode) {
        if (mode === "topography")
            return "tame"
        if (mode === "wild")
            return "vivid"
        return mode
    }
    function hydrate() {
        // UI review runs (AURORA_QA_MODE) always start from clean defaults and never save.
        var cfg = App.qaMode === "" ? App.loadConfig() : ({})
        if (cfg && typeof cfg === "object") {
            var d = Data.defaultToggles()
            if (cfg.toggles && typeof cfg.toggles === "object") {
                for (var k in d) {
                    if (cfg.toggles[k] !== undefined)
                        d[k] = cfg.toggles[k] === true
                }
            }
            win.toggles = d

            var ap = cfg.appearance || {}
            if (typeof ap.background === "string") {
                var b = win.canonicalBackground(ap.background)
                if (b === "tame" || b === "vivid" || b === "fade" || b === "waves" || b === "plain")
                    win.backgroundMode = b
            }
            if (typeof ap.topoColor === "string" && ap.topoColor.length > 0)
                win.topoColor = ap.topoColor
            if (ap.cursorLight === false)
                win.cursorLight = false
            if (typeof ap.cursorStrength === "number" && ap.cursorStrength >= 0.1 && ap.cursorStrength <= 1.0)
                win.cursorStrength = ap.cursorStrength
            if (typeof ap.tabFrost === "number" && ap.tabFrost >= 0.0 && ap.tabFrost <= 1.0)
                win.tabFrost = ap.tabFrost
            if (ap.sheen === false)
                win.glassSheen = false
            if (typeof ap.speed === "number" && ap.speed >= 0.25 && ap.speed <= 3.0)
                win.motionSpeed = ap.speed
            if (ap.keyboardLayout === "60" || ap.keyboardLayout === "75" || ap.keyboardLayout === "100")
                win.keyboardLayout = ap.keyboardLayout
            var ts = {}
            if (cfg.tuneSpeeds && typeof cfg.tuneSpeeds === "object") {
                for (var tk in cfg.tuneSpeeds) {
                    var tv = cfg.tuneSpeeds[tk]
                    if (typeof tv === "number" && tv >= 50 && tv <= 200)
                        ts[tk] = Math.round(tv)
                }
            }
            win.tuneSpeeds = ts

            // Global hotkeys (pause key defaults to F8 for older configs).
            var hk = cfg.hotkeys && typeof cfg.hotkeys === "object" ? cfg.hotkeys : {}
            var hs = { pauseKey: "F8", menuKey: "" }
            if (typeof hk.pauseKey === "string")
                hs.pauseKey = hk.pauseKey
            if (typeof hk.menuKey === "string")
                hs.menuKey = hk.menuKey
            if (hs.pauseKey !== "" && hs.menuKey !== "" && Keybinds.keyMatches(hs.pauseKey, hs.menuKey))
                hs.menuKey = ""
            win.hotkeySettings = hs

            if (cfg.running === true)
                win.running = true

            // Fortnite keybinds (two slots per bind).
            if (cfg.keybinds && typeof cfg.keybinds === "object") {
                var kb = Keybinds.defaultKeybinds()
                for (var bid in kb) {
                    var arr = cfg.keybinds[bid]
                    if (arr && arr.length === 2) {
                        kb[bid] = [
                            typeof arr[0] === "string" ? arr[0] : "",
                            typeof arr[1] === "string" ? arr[1] : ""
                        ]
                    }
                }
                win.keybinds = kb
            }
            if (cfg.macroSettings && typeof cfg.macroSettings === "object") {
                var hadInstant = !!(cfg.macroSettings.instantBuild && typeof cfg.macroSettings.instantBuild === "object")
                win.macroSettings = win.cleanMacroSettings(cfg.macroSettings)
                // Migration: older configs had no instant-build slot choice. If a
                // keyboard place-building bind is already saved, prefer it over slot 0.
                if (!hadInstant) {
                    var pbs = win.keybinds.placeBuilding || []
                    for (var pbi = 0; pbi < 2; pbi++) {
                        if (pbs[pbi] && pbs[pbi] !== "" && !Keybinds.isMouseKey(pbs[pbi])) {
                            var mig = win.cloneMacroSettings()
                            mig.instantBuild.slots.placeBuilding = pbi
                            win.macroSettings = mig
                            break
                        }
                    }
                }
            }

            var knownTab = false
            for (var i = 0; i < Data.tabs.length; i++) {
                if (Data.tabs[i].id === cfg.currentTab)
                    knownTab = true
            }
            if (knownTab)
                win.currentTab = cfg.currentTab

            if (cfg.window && cfg.window.width >= win.minimumWidth && cfg.window.height >= win.minimumHeight) {
                win.width = Math.round(cfg.window.width)
                win.height = Math.round(cfg.window.height)
            }
        }
        win.stateRev += 1
        win.hydrated = true
        win.syncMacros()
    }
    function snapshot() {
        return {
            version: 5,
            appearance: {
                background: win.backgroundMode,
                topoColor: win.topoColor.toString(),
                cursorLight: win.cursorLight,
                cursorStrength: win.cursorStrength,
                tabFrost: win.tabFrost,
                sheen: win.glassSheen,
                speed: win.motionSpeed,
                keyboardLayout: win.keyboardLayout
            },
            running: win.running,
            hotkeys: win.hotkeySettings,
            tuneSpeeds: win.tuneSpeeds,
            keybinds: win.keybinds,
            macroSettings: win.macroSettings,
            currentTab: win.currentTab,
            toggles: win.toggles,
            window: { width: Math.round(win.width), height: Math.round(win.height) }
        }
    }
    function scheduleSave() {
        if (win.hydrated && App.qaMode === "")
            saveTimer.restart()
    }
    Connections {
        target: Macros
        function onRunningChanged(value) {
            if (win.running !== value) {
                win.running = value
                toast.show(value ? "Macros running" : "Macros paused")
            }
        }
        function onMenuToggleRequested() {
            win.toggleMenuWindow()
        }
        function onMacroEnabledChanged(macroId, enabled) {
            var id = String(macroId)
            if (id.indexOf("combo:") === 0) {
                win.setMacroField(id, "enabled", enabled === true)
                return
            }
            var tabId = win.tabForMacro(id)
            if (tabId !== "")
                win.setToggleAt(tabId, id, enabled === true)
        }
    }
    Timer {
        id: saveTimer
        interval: 320
        onTriggered: App.saveConfig(win.snapshot())
    }
    onWidthChanged: scheduleSave()
    onHeightChanged: scheduleSave()
    onRunningChanged: {
        scheduleSave()
        syncMacros()
    }
    onTuneOpenChanged: {
        if (win.tuneOpen)
            win.tuneEverOpened = true
    }
    onSettingsOpenChanged: {
        if (win.settingsOpen)
            win.settingsEverOpened = true
    }
    onBackgroundModeChanged: scheduleSave()
    onCurrentTabChanged: {
        if (win.currentTab === "keys")
            win.keysEverOpened = true
        scheduleSave()
        pageEnter.restart()
    }
    onTopoColorChanged: scheduleSave()
    onCursorLightChanged: scheduleSave()
    onCursorStrengthChanged: {
        Theme.cursorStrength = win.cursorStrength
        scheduleSave()
    }
    onTabFrostChanged: {
        Theme.tabFrost = win.tabFrost
        scheduleSave()
    }
    onKeyboardLayoutChanged: scheduleSave()
    onMotionSpeedChanged: {
        Theme.motionSpeed = win.motionSpeed
        scheduleSave()
    }
    onGlassSheenChanged: {
        Theme.sheen = win.glassSheen
        scheduleSave()
    }
    onClosing: {
        if (win.hydrated && App.qaMode === "") {
            saveTimer.stop()
            App.saveConfig(win.snapshot())
        }
    }

    // ——————————————— Lazy-loaded QA hooks ———————————————
    function runKeysQa() {
        var kp = keysLoader.item
        if (!kp || win.keysQaAction === "")
            return
        var action = win.keysQaAction
        win.keysQaAction = ""
        if (action === "inspector") {
            kp.viewMode = "keyboard"
            kp.openInspector("F", "F")
        } else if (action === "inspector-both") {
            kp.viewMode = "keyboard"
            kp.openInspector("H", "H")
        } else if (action === "add-macro") {
            kp.viewMode = "keyboard"
            kp.openInspector("G", "G")
            kp.openMacroPicker()
        } else if (action.indexOf("search:") === 0) {
            kp.viewMode = "keyboard"
            kp.closeInspector()
            kp.searchText = action.substring(7)
        } else if (action === "fortnite") {
            kp.viewMode = "fortnite"
            kp.closeInspector()
        }
    }
    function runTuneQa() {
        var ts = tuneLoader.item
        if (!ts || !win.pendingSlotPicker)
            return
        win.pendingSlotPicker = false
        ts.openSlotChooser("dragEdit", "edit", "edit", 560, 290)
    }
    function runSettingsQa() {
        var ss = settingsLoader.item
        if (!ss || !win.pendingColorPicker)
            return
        win.pendingColorPicker = false
        ss.colorPickerOpen = true
    }

    // ——————————————— Internal QA states (env AURORA_QA_MODE) ———————————————
    function applyQa() {
        var mode = App.qaMode
        if (!mode)
            return
        if (mode.indexOf("nosheen") === 0) {
            win.glassSheen = false
            mode = mode.substring(7)
            if (mode.charAt(0) === ":")
                mode = mode.substring(1)
            if (mode === "")
                return
        }
        if (mode.indexOf("frost0:") === 0) {
            win.tabFrost = 0.0
            mode = mode.substring(7)
            if (mode.charAt(0) === ":")
                mode = mode.substring(1)
            if (mode === "")
                return
        } else if (mode.indexOf("frost:") === 0) {
            win.tabFrost = 1.0
            mode = mode.substring(6)
            if (mode.charAt(0) === ":")
                mode = mode.substring(1)
            if (mode === "")
                return
        }
        var p = mode.split(":")
        function applyDemoData() {
            var kb = Keybinds.defaultKeybinds()
            kb.edit = ["F", "Wheel Down"]
            kb.selectEdit = ["P", "LMB"]
            kb.shotgun = ["LShift", "Q"]
            kb.pickaxe = ["Tab", ""]
            kb.sprint = ["L Alt", ""]
            kb.wall = ["M4", ""]
            kb.stair = ["M5", ""]
            kb.floor = ["X", ""]
            kb.placeBuilding = ["RMB", "E"]
            kb.rotate = ["T", ""]
            kb.jump = ["Space", ""]
            kb.shoot = ["LMB", ""]
            kb.crouch = ["LeftCtrl", ""]
            kb.interact = ["Wheel Up", "I"]
            kb.util = ["Z", ""]
            kb.heals = ["H", ""]
            win.keybinds = kb
            var ms = win.defaultMacroSettings()
            ms.dragEdit.activationKey = "CapsLock"
            ms.dragEdit.toggleKey = "Insert"
            ms.dragEdit.stylesEnabled = true
            ms.dragEdit.styleChoice = "shotgun"
            ms.dragEdit.styleWhen = "before"
            ms.singleEdit.activationKey = "V"
            ms.doubleEdit.activationKey = "B"
            ms.simpleEdit.activationKey = "N"
            ms.instantBuild.toggleKey = "I"
            ms.instantBuild.slots.placeBuilding = 1
            ms.prefire.activationKey = "T"
            ms.wallRetake.activationKey = "Y"
            ms.clickSprint.toggleKey = "U"
            ms.zennMantle.activationKey = "H"
            ms.crouchPeek.toggleKey = "O"
            ms.antiAim.activationKey = "J"
            ms.weaponPullout.toggleKey = "K"
            ms.weaponPullout.styleChoice = "shotgun"
            ms.weaponPullout.styleWhen = "after"
            ms.fastHeal.activationKey = "L"
            ms.pickup.activationKey = "X"
            ms.pickup.toggleKey = "F9"
            ms.ownCombo.combos = [
                { id: "c1", name: "Wall + Ramp", activationKey: "F6", toggleKey: "F7", enabled: true,
                  steps: [{ key: "M4", delayMs: 15 }, { key: "M5", delayMs: 15 }, { key: "RMB", delayMs: 20 }] },
                { id: "c2", name: "Heal Peek", activationKey: "F10", toggleKey: "F11", enabled: false,
                  steps: [{ key: "Z", delayMs: 20 }, { key: "E", delayMs: 30 }] }
            ]
            win.macroSettings = ms
        }
        function openTuneQa(tabId, rowId) {
            win.view = "tabs"
            win.searchOpen = false
            win.currentTab = tabId
            win.tuneTabId = tabId
            win.tuneRowId = rowId
            win.tuneOpen = true
        }
        function setDemoCombosTab() {
            win.utilitySubTab = "c1"
            win.tuneComboId = "c1"
        }
        if (p[0] === "tab") {
            win.view = "tabs"
            if (p[1])
                win.currentTab = p[1]
            if (p[1] === "keys" && (p[2] === "60" || p[2] === "75" || p[2] === "100"))
                win.keyboardLayout = p[2]
        } else if (mode === "keys-bound") {
            // Keybinds keyboard with demo binds and macro keys lit.
            applyDemoData()
            win.view = "tabs"
            win.currentTab = "keys"
            win.keyboardLayout = "75"
        } else if (mode === "keys-bound-60") {
            applyDemoData()
            win.view = "tabs"
            win.currentTab = "keys"
            win.keyboardLayout = "60"
        } else if (mode === "keys-bound-100") {
            applyDemoData()
            win.view = "tabs"
            win.currentTab = "keys"
            win.keyboardLayout = "100"
        } else if (mode === "keys-search" || p[0] === "keys-search") {
            // Keyboard search with a query that highlights the matching keys.
            applyDemoData()
            win.view = "tabs"
            win.currentTab = "keys"
            win.keyboardLayout = "75"
            win.keysQaAction = "search:" + (p[1] || "heal")
            Qt.callLater(win.runKeysQa)
        } else if (mode === "key-inspector-both") {
            applyDemoData()
            win.view = "tabs"
            win.currentTab = "keys"
            win.keysQaAction = "inspector-both"
            Qt.callLater(win.runKeysQa)
        } else if (mode === "key-add-macro") {
            applyDemoData()
            win.view = "tabs"
            win.currentTab = "keys"
            win.keysQaAction = "add-macro"
            Qt.callLater(win.runKeysQa)
        } else if (mode === "settings-hotkeys") {
            win.settingsOpen = true
        } else if (mode === "brand") {
            win.view = "tabs"
            brandTimer.restart()
        } else if (mode === "overview") {
            win.view = "overview"
        } else if (mode === "settings") {
            win.settingsOpen = true
        } else if (mode === "settings-color") {
            win.settingsOpen = true
            win.pendingColorPicker = true
            Qt.callLater(win.runSettingsQa)
        } else if (mode === "tune-picker") {
            applyDemoData()
            openTuneQa("editing", "dragEdit")
            win.pendingSlotPicker = true
            Qt.callLater(win.runTuneQa)
        } else if (mode === "tune-after") {
            applyDemoData()
            var msa = win.cloneMacroSettings()
            msa.dragEdit.styleWhen = "after"
            win.macroSettings = msa
            openTuneQa("editing", "dragEdit")
        } else if (mode === "tune-instant-warn" || mode === "tune-instant-ready") {
            applyDemoData()
            var kbw = {}
            for (var bw in win.keybinds)
                kbw[bw] = win.keybinds[bw].slice()
            kbw.placeBuilding = mode === "tune-instant-warn" ? ["LMB", ""] : ["LMB", "E"]
            win.keybinds = kbw
            var msi = win.cloneMacroSettings()
            msi.instantBuild.slots.placeBuilding = mode === "tune-instant-warn" ? 0 : 1
            win.macroSettings = msi
            openTuneQa("building", "instantBuild")
        } else if (mode === "tune-zenn-wallfloor") {
            applyDemoData()
            var msz = win.cloneMacroSettings()
            msz.zennMantle.mode = "wallFloor"
            win.macroSettings = msz
            openTuneQa("movement", "zennMantle")
        } else if (mode === "utility-combo") {
            applyDemoData()
            win.view = "tabs"
            win.currentTab = "utility"
            setDemoCombosTab()
        } else if (mode === "tune-combo") {
            applyDemoData()
            setDemoCombosTab()
            win.tuneTabId = "utility"
            openTuneQa("utility", "ownCombo")
            setDemoCombosTab()
        } else if (p[0] === "tune") {
            applyDemoData()
            win.view = "tabs"
            win.searchOpen = false
            if (p[1])
                win.currentTab = p[1]
            win.tuneTabId = p[1] || win.currentTab
            win.tuneRowId = p[2] || "dragEdit"
            win.tuneComboId = ""
            if (win.tuneRowId === "ownCombo")
                setDemoCombosTab()
            win.tuneOpen = true
        } else if (p[0] === "search") {
            win.view = "tabs"
            win.searchOpen = true
            win.qaSearchText = p[1] || ""
        } else if (mode === "bgwild" || mode === "bgvivid") {
            win.backgroundMode = "vivid"
        } else if (mode === "bgtame") {
            win.backgroundMode = "tame"
        } else if (mode === "bgfade") {
            win.backgroundMode = "fade"
        } else if (mode === "bgwaves") {
            win.backgroundMode = "waves"
        } else if (mode === "bgplain") {
            win.backgroundMode = "plain"
        } else if (p[0] === "running") {
            win.running = true
            win.view = "tabs"
            if (p[1])
                win.currentTab = p[1]
        } else if (mode === "update") {
            win.view = "tabs"
            Qt.callLater(function() { Updater.showPreview("1.2.0") })
        } else if (mode === "about") {
            win.settingsOpen = true
        } else if (mode === "keyboard-inspector") {
            applyDemoData()
            win.view = "tabs"
            win.currentTab = "keys"
            win.keysQaAction = "inspector"
            Qt.callLater(win.runKeysQa)
        } else if (mode === "fortnite") {
            applyDemoData()
            win.view = "tabs"
            win.currentTab = "keys"
            win.keysQaAction = "fortnite"
            Qt.callLater(win.runKeysQa)
        } else if (p[0] === "light") {
            win.cursorLight = true
            bg.lightX = p[1] ? Number(p[1]) : 0.62
            bg.lightY = p[2] ? Number(p[2]) : 0.42
            bg.lightStrength = p[3] ? Number(p[3]) : 1.0
            bg.lightEnergy = p[4] ? Number(p[4]) : 0.0
        }
    }
    onQaSearchTextChanged: {
        if (win.qaSearchText !== "")
            topBar.setSearchText(win.qaSearchText)
    }
    Timer {
        id: brandTimer
        interval: 900
        onTriggered: topBar.openBrandMenu()
    }
    Component.onCompleted: {
        hydrate()
        Theme.sheen = win.glassSheen
        Theme.motionSpeed = win.motionSpeed
        Theme.tabFrost = win.tabFrost
        Theme.cursorStrength = win.cursorStrength
        applyQa()
    }
    onHydratedChanged: if (win.hydrated) win.syncMacros()

    // Check for a newer release shortly after startup, then every 6 hours.
    Timer {
        id: updateCheckTimer
        interval: 3500
        repeat: false
        running: App.qaMode === ""
        onTriggered: Updater.checkForUpdates()
    }
    Timer {
        interval: 21600000
        repeat: true
        running: App.qaMode === ""
        onTriggered: Updater.checkForUpdates()
    }

    // One shared 30 fps clock drives every glass panel and the background.
    // It only ticks while the hub window is focused; in the background (for
    // example while a game has focus) the animation stops and idle CPU is ~0.
    Timer {
        id: clockTimer
        interval: 48
        repeat: true
        running: win.visible && win.active && !(win.backgroundMode === "plain" && Theme.frost <= 0.001)
        onTriggered: {
            var c = Theme.clock + 0.048
            if (c >= 7200)
                c -= 7200
            Theme.clock = c
        }
    }

    // ——————————————— Shortcuts ———————————————
    // On Windows the global hook in MacroEngine owns the pause key, the menu
    // key and F12 so they work while a game has focus. Elsewhere the local
    // shortcuts keep QA usable.
    Shortcut {
        sequence: win.hotkeySequence(win.hotkeySettings.pauseKey)
        enabled: !App.hooksActive && sequence !== ""
        onActivated: win.toggleRunning()
    }
    Shortcut {
        sequence: win.hotkeySequence(win.hotkeySettings.menuKey)
        enabled: !App.hooksActive && sequence !== ""
        onActivated: win.toggleMenuWindow()
    }
    Shortcut {
        sequence: "F12"
        enabled: !App.hooksActive
        onActivated: {
            win.running = false
            toast.show("All macros stopped")
        }
    }
    Shortcut { sequence: "Escape"; onActivated: win.handleEscape() }
    Shortcut {
        sequence: "Ctrl+K"
        onActivated: {
            win.view = "tabs"
            topBar.openSearch()
        }
    }

    Item {
        id: frame
        anchors.fill: parent

        // ——— Window card: fills the window, slight rounded edges, no outer frame ———
        Rectangle {
            id: card
            x: 0
            y: 0
            width: win.width
            height: win.height
            radius: 16
            antialiasing: true
            color: Theme.ground
        }

        Backdrop {
            id: bg
            x: card.x
            y: card.y
            width: card.width
            height: card.height
            mode: win.backgroundMode
            lineColor: win.topoColor
            cursorLight: win.cursorLight
            lightGain: win.cursorStrength
            cornerRadius: 16
            speed: win.motionSpeed
        }

        // Thin glass rim around the card.
        Rectangle {
            x: card.x
            y: card.y
            width: card.width
            height: card.height
            radius: card.radius
            antialiasing: true
            color: "transparent"
            border.width: 1
            border.color: "#26FFFFFF"
        }

        // ——— Pointer light: direct follow, lights up only ———
        HoverHandler {
            id: pointerHover
            onPointChanged: {
                if (App.qaMode !== "")
                    return
                var p = point.position
                bg.lightX = Math.max(0.0, Math.min(1.0, (p.x - card.x) / card.width))
                bg.lightY = Math.max(0.0, Math.min(1.0, (p.y - card.y) / card.height))
            }
            onHoveredChanged: {
                if (App.qaMode !== "")
                    return
                bg.lightStrength = pointerHover.hovered ? 1.0 : 0.0
            }
        }

        // ——————————————— Hub layer (tabs + overview) ———————————————
        Item {
            id: hubLayer
            anchors.fill: frame

            // ——— Tabs view ———
            Item {
                id: tabsLayer
                x: card.x
                y: card.y
                width: card.width
                height: card.height
                enabled: win.view === "tabs"
                visible: opacity > 0.001
                opacity: win.view === "tabs" ? 1.0 : 0.0
                Behavior on opacity { NumberAnimation { duration: 120 } }

                Item {
                    id: pages
                    x: 0
                    y: 74
                    width: card.width
                    height: card.height - 74

                    Item {
                        id: pageWrap
                        y: 0
                        width: pages.width
                        height: pages.height

                        // Pages stay loaded so tab switches are instant.
                        MacroListPage {
                            id: listPage
                            anchors.fill: parent
                            visible: win.currentTab !== "aim" && win.currentTab !== "keys"
                            backdrop: bg
                            tabId: win.currentTab
                            pageTitle: Data.tabLabel(win.currentTab)
                            rowsModel: win.currentTab === "utility" ? win.utilityRowsForDisplay() : (Data.rows[win.currentTab] || [])
                            subTabsEnabled: win.currentTab === "utility"
                            subTabModel: win.currentTab === "utility" ? win.utilitySubTabs() : []
                            subTabCurrent: win.utilitySubTab
                            addTab: win.currentTab === "utility"
                            rev: win.stateRev
                            macroRev: win.macroSettings
                            extraChecked: win.currentTab === "utility" && (win.utilitySubTab === "" || win.utilitySubTab === "macros") ? win.combosOn() : 0
                            stateFor: function(rowId) { return win.isOnAt(win.currentTab, rowId) }
                            keyLabelFor: function(rowId) {
                                var k = win.activationKeyFor(rowId)
                                return k === null ? null : (k === "" ? "None" : k)
                            }
                            keyClickableFor: function(rowId) { return win.activationKeyFor(rowId) !== null }
                            onToggle: function(rowId, value) { win.setToggleAt(win.currentTab, rowId, value) }
                            onOpenTune: function(rowId) { win.openTune(win.currentTab, rowId) }
                            onKeyClicked: function(rowId) { win.requestActivationCapture(rowId) }
                            onSubTabChosen: function(id) { win.selectUtilitySubTab(id) }
                            onAddTabClicked: win.addCombo(true)
                        }
                        AimPage {
                            id: aimPage
                            anchors.fill: parent
                            visible: win.currentTab === "aim"
                            backdrop: bg
                            rev: win.stateRev
                            stateFor: function(rowId) { return win.isOnAt("aim", rowId) }
                            onToggle: function(rowId, value) { win.setToggleAt("aim", rowId, value) }
                            onOpenTune: function(rowId) { win.openTune("aim", rowId) }
                            notify: function(t) { toast.show(t) }
                        }
                        Loader {
                            id: keysLoader
                            anchors.fill: parent
                            active: win.currentTab === "keys" || win.keysEverOpened
                            visible: win.currentTab === "keys"
                            sourceComponent: Component {
                                KeysPage {
                                    anchors.fill: parent
                                    backdrop: bg
                                    running: win.running
                                    layoutId: win.keyboardLayout
                                    keybinds: win.keybinds
                                    macroSettings: win.macroSettings
                                    notify: function(t) { toast.show(t) }
                                    onLayoutChosen: (id) => win.keyboardLayout = id
                                    onBindCaptureRequested: (bindId, slot) => win.requestBindCapture(bindId, slot)
                                    onBindCleared: (bindId) => win.clearKeybind(bindId)
                                    onBindSlotCleared: (bindId, slot) => win.clearKeybindSlot(bindId, slot)
                                    onMacroKeyCaptureRequested: (macroId, field) => win.requestMacroKeyCapture(macroId, field)
                                    onMacroKeyCleared: (macroId, field) => win.clearMacroKey(macroId, field)
                                    onMacroKeyAssignRequested: (macroId, field, key) => {
                                        win.setMacroField(macroId, field, key)
                                        toast.show("Macro assigned to " + key)
                                    }
                                }
                            }
                            onLoaded: Qt.callLater(win.runKeysQa)
                        }

                        NumberAnimation {
                            id: pageEnter
                            target: pageWrap
                            property: "opacity"
                            from: 0.72
                            to: 1.0
                            duration: 110
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                // Status line.
                Item {
                    id: statusPill
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: card.height - 46
                    z: 6
                    width: statusRow.implicitWidth + 30
                    height: 30

                    Rectangle {
                        anchors.fill: parent
                        radius: 15
                        antialiasing: true
                        color: Theme.frost > 0.001 ? (win.running ? Theme.positiveDim : "#0AFFFFFF") : "transparent"
                        border.width: Theme.frost > 0.001 ? 1 : 0
                        border.color: win.running ? "#3AFFFFFF" : "#16FFFFFF"
                        Behavior on color { ColorAnimation { duration: 240 } }
                        Behavior on border.color { ColorAnimation { duration: 240 } }
                    }
                    Row {
                        id: statusRow
                        anchors.centerIn: parent
                        spacing: 8
                        Item {
                            width: 6
                            height: 14
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 6
                                height: 6
                                radius: 3
                                color: win.running ? Theme.positive : "#777777"
                                Behavior on color { ColorAnimation { duration: 200 } }
                            }
                        }
                        Text {
                            text: win.running ? "Running, " + win.totalOn() + " on"
                                              : (win.pauseKeyLabel() === "" ? "Paused" : "Paused, " + win.pauseKeyLabel() + " to start")
                            color: win.running ? Theme.ink : Theme.inkDim
                            font.family: Theme.font
                            font.pixelSize: 12
                            font.weight: Theme.wMedium
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.toggleRunning()
                    }
                }
            }

            // ——— Overview view (below the shared top bar) ———
            Item {
                id: overviewLayer
                x: card.x
                y: card.y
                width: card.width
                height: card.height
                visible: opacity > 0.001
                opacity: win.view === "overview" ? 1.0 : 0.0
                Behavior on opacity { NumberAnimation { duration: 120 } }

                Loader {
                    id: overviewLoader
                    anchors.fill: parent
                    active: win.view === "overview"
                    sourceComponent: Component {
                        OverviewBoard {
                            anchors.fill: parent
                            backdrop: bg
                            active: win.view === "overview"
                            rev: win.stateRev
                            running: win.running
                            onCount: win.totalOn()
                            comboOn: win.combosOn()
                            comboTotal: win.combosTotal()
                            stateFor: function(tabId, rowId) { return win.isOnAt(tabId, rowId) }
                            onTabChosen: (tabId) => win.switchTab(tabId)
                            onBrandRequested: (anchor) => brandMenu.openFor(anchor)
                            onSearchRequested: {
                                win.view = "tabs"
                                topBar.openSearch()
                            }
                            onExitRequested: win.view = "tabs"
                            onRunningToggled: win.toggleRunning()
                        }
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    visible: win.view !== "overview"
                    enabled: false
                }
            }
        }

        // ——————————————— Shared liquid-glass top bar ———————————————
        TopBar {
            id: topBar
            x: card.x
            y: card.y
            width: card.width
            height: 84
            z: 30
            tabsModel: Data.tabs
            currentTab: win.currentTab
            backdrop: bg
            searchIndex: win.searchIndex
            searchOpen: win.searchOpen
            onTabSelected: (id) => win.switchTab(id)
            onSearchOpenRequested: (open) => { win.searchOpen = open }
            onResultActivated: (kind, tabId, rowId) => win.activateSearchResult(kind, tabId, rowId)
            onBrandRequested: (anchor) => brandMenu.openFor(anchor)
        }

        // ——— Toast ———
        Toast {
            id: toast
            backdrop: bg
            z: 70
            x: card.x + (card.width - width) / 2
            y: card.y + card.height - 98 + (shown ? 0 : 8)
        }

        // ——— Tune sheet (lazy loaded on first open) ———
        Loader {
            id: tuneLoader
            x: card.x
            y: card.y
            width: card.width
            height: card.height
            z: 44
            active: win.tuneEverOpened
            sourceComponent: Component {
                TuneSheet {
                    anchors.fill: parent
                    open: win.tuneOpen
                    backdrop: bg
                    tabId: win.tuneTabId
                    rowId: win.tuneRowId
                    rowData: win.tuningRow
                    comboId: win.tuneComboId
                    checked: win.tuningChecked
                    macroSettings: win.macroSettings
                    keybinds: win.keybinds
                    notify: function(t) { toast.show(t) }
                    onCloseRequested: win.tuneOpen = false
                    onToggledRequested: (value) => {
                        if (win.tuneRowId === "ownCombo") {
                            if (win.tuneComboId !== "")
                                win.setMacroField("combo:" + win.tuneComboId, "enabled", value)
                        } else {
                            win.setToggleAt(win.tuneTabId, win.tuneRowId, value)
                        }
                    }
                    onMacroFieldChanged: (macroId, field, value) => win.setMacroField(macroId, field, value)
                    onMacroStyleChosen: (macroId, styleId) => win.chooseMacroStyle(macroId, styleId)
                    onKeyCaptureRequested: (macroId, field) => win.requestMacroKeyCapture(macroId, field)
                    onSlotChosen: (macroId, slotKey, slot) => win.setMacroSlot(macroId, slotKey, slot)
                    onResetRequested: (macroId) => win.resetMacro(macroId)
                    onComboSelected: (comboId) => win.selectCombo(comboId)
                    onComboAdded: win.addCombo(true)
                    onComboFieldChanged: (comboId, field, value) => win.comboFieldChanged(comboId, field, value)
                    onComboStepsChanged: (comboId, steps) => win.comboStepsChanged(comboId, steps)
                    onComboDeleted: (comboId) => win.deleteCombo(comboId)
                    onComboRecordRequested: (comboId) => win.requestComboRecord(comboId)
                    onComboKeyCaptureRequested: (comboId, field) => win.requestMacroKeyCapture("combo:" + comboId, field)
                }
            }
            onLoaded: Qt.callLater(win.runTuneQa)
        }

        // ——— Settings sheet (lazy loaded on first open) ———
        Loader {
            id: settingsLoader
            x: card.x
            y: card.y
            width: card.width
            height: card.height
            z: 46
            active: win.settingsEverOpened
            sourceComponent: Component {
                SettingsSheet {
                    anchors.fill: parent
                    open: win.settingsOpen
                    backdrop: bg
                    backgroundMode: win.backgroundMode
                    topoColor: win.topoColor
                    glassSheen: win.glassSheen
                    cursorLight: win.cursorLight
                    cursorStrength: win.cursorStrength
                    motionSpeed: win.motionSpeed
                    tabFrost: win.tabFrost
                    pauseKey: win.hotkeySettings.pauseKey
                    menuKey: win.hotkeySettings.menuKey
                    onCloseRequested: win.settingsOpen = false
                    onBackgroundChosen: (mode) => win.backgroundMode = mode
                    onTopoColorChosen: (value) => win.topoColor = value
                    onGlassSheenToggled: (value) => win.glassSheen = value
                    onCursorLightToggled: (value) => win.cursorLight = value
                    onCursorStrengthChosen: (value) => win.cursorStrength = Math.max(0.1, Math.min(1.0, value))
                    onMotionSpeedChosen: (value) => win.motionSpeed = Math.max(0.25, Math.min(3.0, value))
                    onTabFrostChosen: (value) => win.tabFrost = Math.max(0.0, Math.min(1.0, value))
                    onHotkeyCaptureRequested: (field) => win.requestHotkeyCapture(field)
                    onHotkeyCleared: (field) => win.clearHotkeyField(field)
                }
            }
            onLoaded: Qt.callLater(win.runSettingsQa)
        }

        // ——— Brand menu ———
        BrandMenu {
            id: brandMenu
            parent: frame
            backdrop: bg
            onActionRequested: (action) => win.handleBrandAction(action)
        }

        // ——— Red update notification, bottom right ———
        UpdateBanner {
            id: updateBanner
            available: Updater.available
            latestVersion: Updater.latestVersion
            status: Updater.status
            progress: Updater.progress
            message: Updater.message
            onDownloadRequested: Updater.downloadAndInstall()
            onDismissRequested: Updater.dismiss()
        }

        // ——— Key capture overlay (binds and macro keys) ———
        CaptureOverlay {
            id: captureOverlay
            onCaptured: (key) => win.finishCapture(key)
            onCancelled: () => win.cancelCapture()
            onSequenceRecorded: (keys) => win.finishSequence(keys)
        }

        // ——— Resize edges: thin 6 px strips on the card edge ———
        Item {
            anchors.fill: parent
            z: 80
            readonly property int edge: 6
            readonly property int corner: 12

            MouseArea {
                x: 0
                y: parent.corner
                width: parent.edge
                height: parent.height - parent.corner * 2
                cursorShape: Qt.SizeHorCursor
                onPressed: App.startSystemResize(Window.window, Qt.LeftEdge)
            }
            MouseArea {
                anchors.right: parent.right
                y: parent.corner
                width: parent.edge
                height: parent.height - parent.corner * 2
                cursorShape: Qt.SizeHorCursor
                onPressed: App.startSystemResize(Window.window, Qt.RightEdge)
            }
            MouseArea {
                x: parent.corner
                y: 0
                width: parent.width - parent.corner * 2
                height: parent.edge
                cursorShape: Qt.SizeVerCursor
                onPressed: App.startSystemResize(Window.window, Qt.TopEdge)
            }
            MouseArea {
                x: parent.corner
                y: parent.height - parent.edge
                width: parent.width - parent.corner * 2
                height: parent.edge
                cursorShape: Qt.SizeVerCursor
                onPressed: App.startSystemResize(Window.window, Qt.BottomEdge)
            }
            MouseArea {
                x: 0
                y: 0
                width: parent.corner
                height: parent.corner
                cursorShape: Qt.SizeFDiagCursor
                onPressed: App.startSystemResize(Window.window, Qt.LeftEdge | Qt.TopEdge)
            }
            MouseArea {
                anchors.right: parent.right
                y: 0
                width: parent.corner
                height: parent.corner
                cursorShape: Qt.SizeBDiagCursor
                onPressed: App.startSystemResize(Window.window, Qt.RightEdge | Qt.TopEdge)
            }
            MouseArea {
                x: 0
                anchors.bottom: parent.bottom
                width: parent.corner
                height: parent.corner
                cursorShape: Qt.SizeBDiagCursor
                onPressed: App.startSystemResize(Window.window, Qt.LeftEdge | Qt.BottomEdge)
            }
            MouseArea {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                width: parent.corner
                height: parent.corner
                cursorShape: Qt.SizeFDiagCursor
                onPressed: App.startSystemResize(Window.window, Qt.RightEdge | Qt.BottomEdge)
            }
        }
    }

}
