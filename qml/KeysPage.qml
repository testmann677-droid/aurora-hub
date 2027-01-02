import QtQuick
import QtQuick.Effects
import AuroraHub
import "KeyLayout.js" as KeyLayout
import "KeybindsData.js" as Keybinds

// Keybinds page.
//   "keyboard"  — 3D glass keyboard on a tilted glass deck (60 / 75 / 100%) + compact mouse row.
//   "fortnite"  — Fortnite binds used by macros: two neutral key slots per bind.
// Clicking any key, mouse button or bound key opens the Key Inspector.
Item {
    id: root

    property var notify: function(text) {}
    property bool running: false
    property string layoutId: "75"
    property string viewMode: "keyboard"
    property var keybinds: ({})
    property var macroSettings: ({})
    property Item backdrop: null

    signal layoutChosen(string id)
    signal bindCaptureRequested(string bindId, int slot)
    signal bindCleared(string bindId)
    signal bindSlotCleared(string bindId, int slot)
    signal macroKeyCaptureRequested(string macroId, string field)
    signal macroKeyCleared(string macroId, string field)
    signal macroKeyAssignRequested(string macroId, string field, string key)

    // Bumped whenever binding data changes so models and key highlights refresh.
    property int dataRev: 0

    // Keyboard search: highlights keys that match a macro or bind name.
    property string searchText: ""

    // Inspector "Add macro" picker.
    property bool inspectorAddMacroOpen: false
    property string macroPickerQuery: ""
    property string macroPickerRole: "toggleKey"

    readonly property var layoutOptions: [
        { id: "60", label: "60%" },
        { id: "75", label: "75%" },
        { id: "100", label: "100%" }
    ]

    readonly property var viewOptions: [
        { id: "keyboard", label: "Keyboard" },
        { id: "fortnite", label: "Fortnite binds" }
    ]

    readonly property var mouseKeys: [
        { key: "LMB", label: "LMB" },
        { key: "RMB", label: "RMB" },
        { key: "MMB", label: "MMB" },
        { key: "M4", label: "M4" },
        { key: "M5", label: "M5" },
        { key: "Wheel Up", label: "Wheel Up" },
        { key: "Wheel Down", label: "Wheel Down" }
    ]

    readonly property var macroLabels: ({
        dragEdit: "Drag edit",
        singleEdit: "Single edit",
        doubleEdit: "Rapid edit",
        simpleEdit: "Simple edit",
        instantBuild: "Instant build",
        prefire: "Prefire",
        wallRetake: "Wall retake",
        clickSprint: "Click sprint",
        zennMantle: "Zenn mantle",
        crouchPeek: "Crouch peek",
        antiAim: "Anti aim",
        weaponPullout: "Weapon pullout",
        fastHeal: "Fast heal",
        pickup: "Pickup"
    })

    readonly property bool keyboardView: root.viewMode !== "fortnite"

    // Frost level used by every glass surface in this page.
    readonly property real frostLevel: root.backdrop
        ? ((Theme.frost !== undefined) ? Theme.frost : Theme.tabFrost)
        : 0.0

    // Inspector state.
    property bool inspectorOpen: false
    property string inspectedKey: ""
    property string inspectedLabel: ""
    property bool showBindList: false

    onKeybindsChanged: {
        root.dataRev += 1
        root.relayout()
    }
    onMacroSettingsChanged: {
        root.dataRev += 1
        root.relayout()
    }
    onLayoutIdChanged: relayout()
    onWidthChanged: relayout()
    onHeightChanged: relayout()
    onViewModeChanged: {
        root.closeInspector()
        if (root.keyboardView)
            Qt.callLater(relayout)
    }

    // ——————————————————————— Key helpers ———————————————————————
    function normKey(name) {
        var s = String(name || "").trim()
        if (s === "")
            return ""
        if (typeof Keybinds.canonicalKey === "function") {
            var canonical = Keybinds.canonicalKey(s)
            if (canonical && canonical !== "")
                return String(canonical)
        }
        if (s.length === 1)
            return s.toUpperCase()
        return s
    }

    function keyMatches(a, b) {
        if (!a || !b)
            return false
        if (typeof Keybinds.keyMatches === "function")
            return Keybinds.keyMatches(a, b)
        return root.normKey(a) === root.normKey(b)
    }

    function canonicalForLegend(legend, duplicate) {
        var l = String(legend || "").toLowerCase()
        if (l === "shift")
            return duplicate ? "RShift" : "LShift"
        if (l === "ctrl")
            return duplicate ? "RightCtrl" : "LeftCtrl"
        if (l === "alt")
            return duplicate ? "R Alt" : "L Alt"
        var map = {
            "esc": "Esc", "tab": "Tab", "caps": "CapsLock", "space": "Space",
            "back": "Backspace", "enter": "Enter", "del": "Delete", "ins": "Insert",
            "home": "Home", "end": "End", "pgup": "PgUp", "pgdn": "PgDn",
            "prt": "PrtSc", "scr": "ScrollLock", "pause": "Pause", "num": "Num",
            "win": "Win", "menu": "Menu",
            "\u2191": "Up", "\u2193": "Down", "\u2190": "Left", "\u2192": "Right"
        }
        if (map[l] !== undefined)
            return map[l]
        if (l === "fn")
            return ""
        return root.normKey(legend)
    }

    function displayForLegend(legend) {
        var l = String(legend || "")
        var map = {
            "esc": "Esc", "tab": "Tab", "caps": "Caps", "shift": "Shift", "ctrl": "Ctrl",
            "alt": "Alt", "win": "Win", "fn": "Fn", "space": "", "back": "Back",
            "enter": "Enter", "del": "Del", "ins": "Ins", "home": "Home", "end": "End",
            "pgup": "PgUp", "pgdn": "PgDn", "prt": "PrtSc", "scr": "ScrLk",
            "pause": "Pause", "num": "Num", "menu": "Menu",
            "\u2191": "\u2191", "\u2193": "\u2193", "\u2190": "\u2190", "\u2192": "\u2192"
        }
        if (map[l] !== undefined)
            return map[l]
        if (l.length === 1)
            return l.toUpperCase()
        return l
    }

    function prettyKey(name) {
        var s = String(name || "")
        if (s === "")
            return "Key"
        if (typeof Keybinds.layoutLegend === "function") {
            var leg = Keybinds.layoutLegend(s)
            if (leg !== "") {
                var d = root.displayForLegend(leg)
                if (d !== "")
                    return d
            }
        }
        if (s.length === 1)
            return s.toUpperCase()
        return s
    }

    // All macro keys (activation + toggle) currently bound to a key.
    // Custom combos use macroId "combo:<id>".
    function macroEntriesForKey(key) {
        root.dataRev
        var out = []
        if (!key)
            return out
        var s = root.macroSettings || {}
        for (var id in s) {
            if (id === "ownCombo")
                continue
            var m = s[id]
            if (!m || typeof m !== "object")
                continue
            var title = root.macroLabels[id] || id
            if (m.activationKey && root.keyMatches(key, m.activationKey))
                out.push({ macroId: id, field: "activationKey", title: title, role: "Activation key", key: m.activationKey })
            if (m.toggleKey && root.keyMatches(key, m.toggleKey))
                out.push({ macroId: id, field: "toggleKey", title: title, role: "Toggle key", key: m.toggleKey })
        }
        var own = s.ownCombo
        if (own && own.combos && own.combos.length) {
            for (var i = 0; i < own.combos.length; i++) {
                var c = own.combos[i]
                if (!c)
                    continue
                var cname = (c.name && String(c.name).trim() !== "") ? String(c.name) : "Combo " + (i + 1)
                if (c.activationKey && root.keyMatches(key, c.activationKey))
                    out.push({ macroId: "combo:" + c.id, field: "activationKey", title: cname, role: "Activation key", key: c.activationKey })
                if (c.toggleKey && root.keyMatches(key, c.toggleKey))
                    out.push({ macroId: "combo:" + c.id, field: "toggleKey", title: cname, role: "Toggle key", key: c.toggleKey })
            }
        }
        return out
    }

    // All Fortnite slots currently bound to a key.
    function bindEntriesForKey(key) {
        root.dataRev
        var out = []
        if (!key)
            return out
        var src = root.keybinds || {}
        var groups = Keybinds.groups || []
        for (var g = 0; g < groups.length; g++) {
            var group = groups[g]
            var binds = group.binds || []
            for (var i = 0; i < binds.length; i++) {
                var b = binds[i]
                var arr = src[b.id]
                if (!arr || typeof arr !== "object")
                    arr = ["", ""]
                for (var slot = 0; slot < 2; slot++) {
                    var k = arr[slot] && arr[slot] !== "" ? arr[slot] : ""
                    if (k !== "" && root.keyMatches(key, k))
                        out.push({ bindId: b.id, label: b.label, group: group.title, slot: slot, key: k })
                }
            }
        }
        return out
    }

    function keyHasMacro(key) {
        root.dataRev
        return root.macroEntriesForKey(key).length > 0
    }

    function keyHasBind(key) {
        root.dataRev
        return root.bindEntriesForKey(key).length > 0
    }

    function keyHasAny(key) {
        return root.keyHasMacro(key) || root.keyHasBind(key)
    }

    function keyHasBoth(key) {
        return root.keyHasMacro(key) && root.keyHasBind(key)
    }

    readonly property bool searchActive: String(root.searchText || "").trim() !== ""

    function searchHit(key) {
        root.dataRev
        root.macroSettings
        root.keybinds
        var q = String(root.searchText || "").trim().toLowerCase()
        if (q === "" || !key)
            return false
        var pk = String(root.prettyKey(key) || "").toLowerCase()
        if (pk === q || (q.length >= 2 && pk.indexOf(q) >= 0))
            return true
        var me = root.macroEntriesForKey(key)
        for (var i = 0; i < me.length; i++) {
            if (String(me[i].title || "").toLowerCase().indexOf(q) >= 0)
                return true
        }
        var be = root.bindEntriesForKey(key)
        for (var j = 0; j < be.length; j++) {
            if (String(be[j].label || "").toLowerCase().indexOf(q) >= 0)
                return true
        }
        return false
    }

    // Macro assign picker.
    function macroSupportsActivation(macroId) {
        var id = String(macroId || "")
        if (id.indexOf("combo:") === 0)
            return true
        return id !== "instantBuild" && id !== "clickSprint" && id !== "crouchPeek" && id !== "weaponPullout"
    }

    function macroGroupName(macroId) {
        var id = String(macroId || "")
        if (id.indexOf("combo:") === 0)
            return "Own combo"
        if (["dragEdit", "singleEdit", "doubleEdit", "simpleEdit"].indexOf(id) >= 0)
            return "Editing"
        if (["instantBuild", "prefire", "wallRetake"].indexOf(id) >= 0)
            return "Building"
        if (["clickSprint", "zennMantle", "crouchPeek", "antiAim"].indexOf(id) >= 0)
            return "Movement"
        return "Utility"
    }

    function assignableMacros() {
        root.dataRev
        root.macroSettings
        var out = []
        var order = ["dragEdit", "singleEdit", "doubleEdit", "simpleEdit", "instantBuild", "prefire",
                     "wallRetake", "clickSprint", "zennMantle", "crouchPeek", "antiAim",
                     "weaponPullout", "fastHeal", "pickup"]
        for (var i = 0; i < order.length; i++) {
            var id = order[i]
            out.push({ id: id, title: root.macroLabels[id] || id, group: root.macroGroupName(id),
                       activation: root.macroSupportsActivation(id) })
        }
        var own = root.macroSettings ? root.macroSettings.ownCombo : null
        if (own && own.combos) {
            for (var c = 0; c < own.combos.length; c++) {
                var cb = own.combos[c]
                if (!cb)
                    continue
                var nm = (cb.name && String(cb.name).trim() !== "") ? String(cb.name) : "Combo " + (c + 1)
                out.push({ id: "combo:" + cb.id, title: nm, group: "Own combo", activation: true })
            }
        }
        return out
    }

    function filteredMacros() {
        root.dataRev
        root.macroSettings
        root.macroPickerQuery
        var q = String(root.macroPickerQuery || "").trim().toLowerCase()
        var src = root.assignableMacros()
        if (q === "")
            return src
        var out = []
        for (var i = 0; i < src.length; i++) {
            if (String(src[i].title || "").toLowerCase().indexOf(q) >= 0)
                out.push(src[i])
        }
        return out
    }

    function openMacroPicker() {
        root.macroPickerQuery = ""
        if (root.macroPickerRole !== "activationKey" && root.macroPickerRole !== "toggleKey")
            root.macroPickerRole = "toggleKey"
        root.inspectorAddMacroOpen = true
    }

    function pickerRoleLabel() {
        return root.macroPickerRole === "activationKey" ? "Activation key" : "Toggle key"
    }

    function chooseMacroForInspected(macroId, supportsActivation) {
        if (root.inspectedKey === "")
            return
        var field = (root.macroPickerRole === "activationKey" && supportsActivation) ? "activationKey" : "toggleKey"
        root.macroKeyAssignRequested(String(macroId), field, root.inspectedKey)
        root.inspectorAddMacroOpen = false
        root.macroPickerQuery = ""
    }

    // Colour sets for the key states: bind only (white/grey), macro only
    // (soft grey) and bind + macro (purple).
    function keyColors(hasBind, hasMacro, hover) {
        if (hasBind && hasMacro) {
            if (hover) {
                return { top0: "#A6B49CFF", top1: "#5CB49CFF", top2: "#2EB49CFF", border: "#FFFFFFFF",
                         base0: "#BF9B7BFF", base1: "#598B5CF6", base2: "#2E7C3AED", base3: "#669B7BFF",
                         baseBorder: "#F0DDD6FE", lip: "#FFFFFFFF", bevel: "#F0DDD6FE", gloss: "#59FFFFFF",
                         halo0: "#70A78BFA", halo1: "#BFB49CFF", ring: 1.4 }
            }
            return { top0: "#8FA78BFA", top1: "#4DA78BFA", top2: "#26A78BFA", border: "#F0C4B5FD",
                     base0: "#A68B5CF6", base1: "#4D7C3AED", base2: "#267C3AED", base3: "#598B5CF6",
                     baseBorder: "#E6C4B5FD", lip: "#FFFFFFFF", bevel: "#E0C4B5FD", gloss: "#4CFFFFFF",
                     halo0: "#598B5CF6", halo1: "#A6A78BFA", ring: 1.3 }
        }
        if (hasBind) {
            if (hover) {
                return { top0: "#ADFFFFFF", top1: "#4EFFFFFF", top2: "#28FFFFFF", border: "#FFFFFFFF",
                         base0: "#B5FFFFFF", base1: "#44FFFFFF", base2: "#20FFFFFF", base3: "#5EFFFFFF",
                         baseBorder: "#DDFFFFFF", lip: "#FFFFFFFF", bevel: "#E6FFFFFF", gloss: "#59FFFFFF",
                         halo0: "#3DFFFFFF", halo1: "#8CFFFFFF", ring: 1.3 }
            }
            return { top0: "#8AFFFFFF", top1: "#44FFFFFF", top2: "#22FFFFFF", border: "#E6FFFFFF",
                     base0: "#74FFFFFF", base1: "#3AFFFFFF", base2: "#1CFFFFFF", base3: "#52FFFFFF",
                     baseBorder: "#C4FFFFFF", lip: "#FFFFFFFF", bevel: "#D0FFFFFF", gloss: "#4CFFFFFF",
                     halo0: "#2EFFFFFF", halo1: "#70FFFFFF", ring: 1.3 }
        }
        if (hasMacro) {
            if (hover) {
                return { top0: "#72FFFFFF", top1: "#34FFFFFF", top2: "#1AFFFFFF", border: "#E4FFFFFF",
                         base0: "#60FFFFFF", base1: "#2CFFFFFF", base2: "#16FFFFFF", base3: "#3CFFFFFF",
                         baseBorder: "#A8FFFFFF", lip: "#F0FFFFFF", bevel: "#C8FFFFFF", gloss: "#4CFFFFFF",
                         halo0: "#34FFFFFF", halo1: "#70FFFFFF", ring: 1 }
            }
            return { top0: "#5EFFFFFF", top1: "#2CFFFFFF", top2: "#14FFFFFF", border: "#B4FFFFFF",
                     base0: "#48FFFFFF", base1: "#22FFFFFF", base2: "#10FFFFFF", base3: "#30FFFFFF",
                     baseBorder: "#84FFFFFF", lip: "#DCFFFFFF", bevel: "#A0FFFFFF", gloss: "#40FFFFFF",
                     halo0: "#26FFFFFF", halo1: "#52FFFFFF", ring: 1 }
        }
        if (hover) {
            return { top0: "#46FFFFFF", top1: "#1EFFFFFF", top2: "#0CFFFFFF", border: "#86FFFFFF",
                     base0: "#363636", base1: "#1E1E1E", base2: "#0E0E0E", base3: "#2C2C2C",
                     baseBorder: "#5AFFFFFF", lip: "#A0FFFFFF", bevel: "#80FFFFFF", gloss: "#26FFFFFF",
                     halo0: "#00FFFFFF", halo1: "#00FFFFFF", ring: 1 }
        }
        return { top0: "#32FFFFFF", top1: "#1AFFFFFF", top2: "#0BFFFFFF", border: "#50FFFFFF",
                 base0: "#282828", base1: "#171717", base2: "#080808", base3: "#1F1F1F",
                 baseBorder: "#42FFFFFF", lip: "#7AFFFFFF", bevel: "#5AFFFFFF", gloss: "#1FFFFFFF",
                 halo0: "#00FFFFFF", halo1: "#00FFFFFF", ring: 1 }
    }

    function chipColors(hasBind, hasMacro, hover) {
        if (hasBind && hasMacro) {
            return { top: hover ? "#C4B49CFF" : "#ADB49CFF", bottom: hover ? "#668B5CF6" : "#4D8B5CF6",
                     border: hover ? "#FFFFFFFF" : "#E6D0C4FF", halo: hover ? "#78A78BFA" : "#59A78BFA" }
        }
        if (hasBind) {
            return { top: hover ? "#99FFFFFF" : "#82FFFFFF", bottom: hover ? "#2EFFFFFF" : "#24FFFFFF",
                     border: hover ? "#FFFFFFFF" : "#DCFFFFFF", halo: hover ? "#66FFFFFF" : "#4CFFFFFF" }
        }
        if (hasMacro) {
            return { top: hover ? "#68FFFFFF" : "#54FFFFFF", bottom: hover ? "#22FFFFFF" : "#18FFFFFF",
                     border: hover ? "#E0FFFFFF" : "#B0FFFFFF", halo: hover ? "#52FFFFFF" : "#3CFFFFFF" }
        }
        return { top: hover ? "#2CFFFFFF" : "#1EFFFFFF", bottom: hover ? "#12FFFFFF" : "#0AFFFFFF",
                 border: hover ? "#55FFFFFF" : "#26FFFFFF", halo: "#00FFFFFF" }
    }

    function inspectorMacroEntries() {
        root.dataRev
        root.macroSettings
        return root.macroEntriesForKey(root.inspectedKey)
    }

    function inspectorBindEntries() {
        root.dataRev
        root.keybinds
        return root.bindEntriesForKey(root.inspectedKey)
    }

    function openInspector(key, label) {
        inspectorClearTimer.stop()
        root.inspectedKey = String(key || "")
        root.inspectedLabel = (label !== undefined && label !== null && String(label) !== "")
            ? root.prettyKey(String(label))
            : root.prettyKey(key)
        root.showBindList = false
        root.inspectorAddMacroOpen = false
        root.macroPickerQuery = ""
        root.inspectorOpen = true
        Qt.callLater(function() { if (root.inspectorOpen) inspectorScrim.forceActiveFocus() })
    }

    function closeInspector() {
        if (!root.inspectorOpen && root.inspectedKey === "")
            return
        root.inspectorOpen = false
        root.showBindList = false
        root.inspectorAddMacroOpen = false
        inspectorClearTimer.restart()
    }

    Timer {
        id: inspectorClearTimer
        interval: 210
        repeat: false
        onTriggered: {
            if (!root.inspectorOpen) {
                root.inspectedKey = ""
                root.inspectedLabel = ""
            }
        }
    }

    function requestMacroCapture(macroId, field) {
        root.closeInspector()
        root.macroKeyCaptureRequested(macroId, field)
    }

    function requestBindCapture(bindId, slot) {
        root.closeInspector()
        root.bindCaptureRequested(bindId, slot)
    }

    // ——————————————— Keyboard geometry (3D glass deck) ———————————————
    property var laidRows: []
    property real padPx: 18
    property real gapPx: 7
    property real keyHPx: 52
    property real rowGapPx: 8
    property real innerWPx: 1000
    property real unitPx: 60
    property real boardX: 18
    property real boardY: 0
    property real boardWPx: 900
    property real boardHPx: 340
    property real trayPadPx: 16
    property real trayDepthPx: 12
    property real keyDepthPx: 9

    function relayout() {
        var compact = root.width < 1100 || root.height < 640
        var pad = compact ? 12 : 18
        var gap = compact ? 5 : 7
        var rowGap = compact ? 6 : 8
        var source = KeyLayout.rowsFor(root.layoutId)
        var units = KeyLayout.layoutUnits(root.layoutId)
        var panelW = Math.max(200, root.width - 56)
        var panelH = Math.max(180, root.height - 74 - 20)
        var innerW = Math.max(120, panelW - 2 * pad)
        var mouseH = 32
        var boardAreaH = Math.max(140, panelH - 2 * pad - mouseH - 10)

        // The board is drawn straight on, so legends stay sharp and nothing
        // leaves the panel. 3D comes from the thick tray and the sculpted
        // glass keycaps.
        var widthFactor = root.layoutId === "100" ? 0.96 : 0.92
        var boardW = innerW * widthFactor
        var unit = (boardW + gap) / Math.max(1, units)
        var rows = source.length
        var trayPad = compact ? 14 : 18
        var trayDepth = compact ? 12 : 16

        var hByWidth = Math.round(unit * 0.94)
        hByWidth = Math.max(26, Math.min(root.layoutId === "100" ? 46 : (compact ? 46 : 64), hByWidth))
        var areaForKeys = Math.max(100, boardAreaH - trayPad * 2 - trayDepth)
        var hByHeight = Math.floor((areaForKeys - rowGap * (rows - 1)) / Math.max(1, rows))
        var keyH = Math.max(22, Math.min(hByWidth, hByHeight))
        var boardH = rows * keyH + (rows - 1) * rowGap
        var totalH = boardH + trayPad * 2 + trayDepth
        var trayY = pad + Math.round((boardAreaH - totalH) / 2)

        var out = []
        for (var r = 0; r < source.length; r++) {
            var row = source[r]
            var acc = 0
            var seen = {}
            var rowY = r * (keyH + rowGap)
            for (var i = 0; i < row.keys.length; i++) {
                var key = row.keys[i]
                var g = key.g || 0
                var x = (acc + g) * unit
                var kw = Math.max(8, key.u * unit - gap)
                acc += g + key.u
                if (key.blank)
                    continue
                var l = key.l
                var lower = String(l).toLowerCase()
                var duplicate = seen[lower] === true
                seen[lower] = true
                var canonical = key.c !== undefined ? String(key.c) : root.canonicalForLegend(l, duplicate)
                var display = key.d !== undefined ? String(key.d) : root.displayForLegend(l)
                var rs = Math.max(1, Number(key.rs || 1))
                out.push({
                    legend: l,
                    canonical: canonical,
                    display: display,
                    x: x,
                    y: rowY,
                    w: kw,
                    h: rs * keyH + (rs - 1) * rowGap
                })
            }
        }

        root.padPx = pad
        root.gapPx = gap
        root.keyHPx = keyH
        root.rowGapPx = rowGap
        root.innerWPx = innerW
        root.unitPx = unit
        root.boardWPx = boardW
        root.boardHPx = boardH
        root.boardX = pad + Math.round((innerW - boardW) / 2)
        root.boardY = trayY + trayPad
        root.trayPadPx = trayPad
        root.trayDepthPx = trayDepth
        root.keyDepthPx = Math.max(7, Math.min(15, Math.round(keyH * 0.24)))
        root.laidRows = [{ y: 0, keys: out }]
    }

    function keyFontSize(text, isSpace) {
        if (isSpace)
            return Math.max(9, Math.min(12, Math.round(root.keyHPx * 0.22)))
        var len = String(text || "").length
        var base = Math.max(10, Math.min(15, Math.round(root.keyHPx * 0.28)))
        if (len >= 6)
            return 8
        if (len >= 4)
            return Math.max(8, base - 2)
        if (len >= 3)
            return Math.max(9, base - 1)
        return base
    }

    Component.onCompleted: {
        root.dataRev += 1
        relayout()
    }

    // ——————————————— Fortnite binds model ———————————————
    readonly property var bindRows: {
        root.dataRev
        root.keybinds
        var out = []
        var src = root.keybinds || {}
        var groups = Keybinds.groups || []
        for (var g = 0; g < groups.length; g++) {
            var group = groups[g]
            out.push({ kind: "group", title: group.title })
            var binds = group.binds || []
            for (var i = 0; i < binds.length; i++) {
                var b = binds[i]
                var arr = src[b.id]
                if (!arr || typeof arr !== "object")
                    arr = ["", ""]
                var s0 = arr[0] && arr[0] !== "" ? arr[0] : ""
                var s1 = arr[1] && arr[1] !== "" ? arr[1] : ""
                out.push({ kind: "bind", id: b.id, label: b.label, s0: s0, s1: s1 })
            }
        }
        return out
    }

    function keyFor(bindId, slot) {
        root.dataRev
        var src = root.keybinds || {}
        var arr = src[bindId]
        if (!arr || typeof arr !== "object")
            arr = ["", ""]
        var v = arr[slot]
        return v && v !== "" ? v : ""
    }

    // ——————————————————————— Header ———————————————————————
    Item {
        id: header
        x: 0
        y: 14
        width: root.width
        height: 46

        Text {
            id: title
            x: 28
            anchors.verticalCenter: parent.verticalCenter
            text: root.keyboardView ? "Keyboard" : "Fortnite binds"
            color: Theme.ink
            font.family: Theme.font
            font.pixelSize: 23
            font.weight: Theme.wSemiBold
            font.letterSpacing: -0.3
        }

        // Keyboard search: finds macros and binds and highlights their keys.
        GlassPanel {
            id: keySearchBox
            visible: root.keyboardView
            x: 214
            y: 4
            width: Math.max(160, Math.min(320, sizeSeg.x - x - 16))
            height: 38
            radius: 19
            blur: root.frostLevel
            backdrop: root.backdrop
            liquid: true
            sweep: false
            hoverSweep: false
            highlight: searchInput.activeFocus
            fillTop: "#1AFFFFFF"
            fillBottom: "#0AFFFFFF"
            borderColor: "#2AFFFFFF"

            Glyph {
                x: 14
                anchors.verticalCenter: parent.verticalCenter
                name: "search"
                size: 14
                stroke: 1.8
                color: root.searchText !== "" ? Theme.ink : Theme.inkMuted
            }
            TextInput {
                id: searchInput
                x: 38
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 38 - (keySearchClear.visible ? 34 : 12)
                height: parent.height
                verticalAlignment: TextInput.AlignVCenter
                text: root.searchText
                color: Theme.ink
                selectionColor: "#40FFFFFF"
                selectedTextColor: Theme.ink
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: Theme.wMedium
                clip: true
                onTextEdited: root.searchText = text
                Keys.onEscapePressed: { root.searchText = ""; focus = false }
            }
            Text {
                visible: root.searchText === ""
                x: 38
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 50
                text: "Search keys, binds, macros\u2026"
                color: Theme.inkMuted
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: Theme.wRegular
                elide: Text.ElideRight
            }
            Item {
                id: keySearchClear
                visible: root.searchText !== ""
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                width: 26
                height: 26
                HoverHandler { id: keySearchClearHover; cursorShape: Qt.PointingHandCursor }
                Rectangle {
                    anchors.fill: parent
                    radius: 13
                    color: keySearchClearHover.hovered ? "#26FFFFFF" : "transparent"
                }
                Glyph {
                    anchors.centerIn: parent
                    name: "x"
                    size: 12
                    stroke: 2.0
                    color: Theme.inkSoft
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.searchText = ""
                        searchInput.focus = true
                    }
                }
            }
        }

        // View switch: Keyboard / Fortnite binds.
        GlassPanel {
            id: viewSeg
            anchors.right: parent.right
            anchors.rightMargin: 28
            y: 4
            width: 272
            height: 38
            radius: 19
            blur: root.frostLevel
            backdrop: root.backdrop
            liquid: true
            sweep: false
            hoverSweep: false
            highlight: true
            fillTop: "#1AFFFFFF"
            fillBottom: "#0AFFFFFF"
            borderColor: "#2AFFFFFF"

            Rectangle {
                id: viewPill
                y: 3
                height: 32
                width: 132
                radius: 16
                antialiasing: true
                color: "#26FFFFFF"
                border.width: 1
                border.color: "#4AFFFFFF"
                x: 3 + (root.viewMode === "fortnite" ? 134 : 0)
                Behavior on x { NumberAnimation { duration: 190; easing.type: Easing.OutCubic } }
            }

            Row {
                x: 3
                y: 3
                spacing: 2
                Repeater {
                    model: root.viewOptions
                    delegate: Item {
                        width: 132
                        height: 32
                        readonly property bool active: modelData.id === root.viewMode
                        HoverHandler { id: viewHover; cursorShape: Qt.PointingHandCursor }
                        Text {
                            anchors.centerIn: parent
                            text: modelData.label
                            color: parent.active ? "#FFFFFF" : (viewHover.hovered ? Theme.inkSoft : Theme.inkMuted)
                            font.family: Theme.font
                            font.pixelSize: 12
                            font.weight: parent.active ? Theme.wSemiBold : Theme.wMedium
                            Behavior on color { ColorAnimation { duration: 140 } }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.viewMode = modelData.id
                                root.closeInspector()
                            }
                        }
                    }
                }
            }
        }

        // Layout switch: 60% / 75% / 100%.
        GlassPanel {
            id: sizeSeg
            visible: root.keyboardView
            anchors.right: viewSeg.left
            anchors.rightMargin: 10
            y: 4
            width: 204
            height: 38
            radius: 19
            blur: root.frostLevel
            backdrop: root.backdrop
            liquid: true
            sweep: false
            hoverSweep: false
            highlight: true
            fillTop: "#1AFFFFFF"
            fillBottom: "#0AFFFFFF"
            borderColor: "#2AFFFFFF"

            Rectangle {
                id: sizePill
                y: 3
                height: 32
                width: 64
                radius: 16
                antialiasing: true
                color: "#26FFFFFF"
                border.width: 1
                border.color: "#4AFFFFFF"
                x: 3 + Math.max(0, root.layoutOptions.findIndex(function(o) { return o.id === root.layoutId })) * 67
                Behavior on x { NumberAnimation { duration: 190; easing.type: Easing.OutCubic } }
            }

            Row {
                x: 3
                y: 3
                spacing: 3
                Repeater {
                    model: root.layoutOptions
                    delegate: Item {
                        width: 64
                        height: 32
                        readonly property bool active: modelData.id === root.layoutId
                        HoverHandler { id: sizeHover; cursorShape: Qt.PointingHandCursor }
                        Text {
                            anchors.centerIn: parent
                            text: modelData.label
                            color: parent.active ? "#FFFFFF" : (sizeHover.hovered ? Theme.inkSoft : Theme.inkMuted)
                            font.family: Theme.font
                            font.pixelSize: 12
                            font.weight: parent.active ? Theme.wSemiBold : Theme.wMedium
                            font.features: ({ "tnum": 1 })
                            Behavior on color { ColorAnimation { duration: 140 } }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.layoutId !== modelData.id)
                                    root.layoutChosen(modelData.id)
                            }
                        }
                    }
                }
            }
        }
    }

    // ——————————————————————— Keyboard view ———————————————————————
    Item {
        id: deck
        visible: root.keyboardView
        x: 28
        y: 74
        width: Math.max(200, root.width - 56)
        height: Math.max(180, root.height - 74 - 20)

        GlassPanel {
            anchors.fill: parent
            radius: 20
            blur: root.frostLevel
            backdrop: root.backdrop
            liquid: true
            sweep: false
            hoverSweep: false
            highlight: false
            shadow: false
            fillTop: "#0FFFFFFF"
            fillBottom: "#06FFFFFF"
            borderColor: "#18FFFFFF"
        }

        // Stage holds the glass tray, the keycaps and the soft floor shadow.
        Item {
            id: stage
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: mouseStrip.top
            clip: false
            readonly property real trayRadius: Math.max(16, Math.min(26, Math.round(root.trayPadPx * 1.5)))

            // Soft floor shadow under the tray.
            Rectangle {
                id: deckShadowSrc
                visible: false
                x: root.boardX - root.trayPadPx + 12
                y: root.boardY + root.boardHPx + root.trayPadPx + root.trayDepthPx - 30
                width: Math.max(20, root.boardWPx + root.trayPadPx * 2 - 24)
                height: 56
                radius: 28
                color: "#000000"
                opacity: 0.8
                layer.enabled: true
            }
            MultiEffect {
                anchors.fill: deckShadowSrc
                source: deckShadowSrc
                blurEnabled: true
                blur: 1.0
                blurMax: 60
                autoPaddingEnabled: true
            }

            // Front wall of the tray: the thick lower edge of the glass deck.
            Rectangle {
                id: trayFront
                x: root.boardX - root.trayPadPx
                y: root.boardY - root.trayPadPx + root.trayDepthPx
                width: root.boardWPx + root.trayPadPx * 2
                height: root.boardHPx + root.trayPadPx * 2
                radius: stage.trayRadius
                antialiasing: true
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#FF2A2A2A" }
                    GradientStop { position: 0.5; color: "#FF161616" }
                    GradientStop { position: 0.86; color: "#FF070707" }
                    GradientStop { position: 1.0; color: "#FF1E1E1E" }
                }
                border.width: 1
                border.color: "#4DFFFFFF"
            }
            // Bright lip along the bottom front edge.
            Rectangle {
                x: trayFront.x + 16
                y: trayFront.y + trayFront.height - 5
                width: Math.max(40, trayFront.width - 32)
                height: 1.5
                radius: 1
                color: "#D8FFFFFF"
                opacity: 0.68
            }

            // Top plate of the tray (smoked glass).
            Rectangle {
                id: trayTop
                x: root.boardX - root.trayPadPx
                y: root.boardY - root.trayPadPx
                width: root.boardWPx + root.trayPadPx * 2
                height: root.boardHPx + root.trayPadPx * 2
                radius: stage.trayRadius
                antialiasing: true
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#F02A2A2A" }
                    GradientStop { position: 0.45; color: "#E8191919" }
                    GradientStop { position: 1.0; color: "#ED0B0B0B" }
                }
                border.width: 1
                border.color: "#66FFFFFF"
            }
            // Soft top gloss on the plate.
            Rectangle {
                x: trayTop.x + 3
                y: trayTop.y + 3
                width: trayTop.width - 6
                height: Math.min(46, trayTop.height * 0.32)
                radius: Math.max(8, stage.trayRadius - 3)
                antialiasing: true
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#22FFFFFF" }
                    GradientStop { position: 1.0; color: "#00FFFFFF" }
                }
            }
            // Inner hairline just inside the plate rim.
            Rectangle {
                x: trayTop.x + 1
                y: trayTop.y + 1
                width: trayTop.width - 2
                height: trayTop.height - 2
                radius: Math.max(6, stage.trayRadius - 1)
                color: "transparent"
                border.width: 1
                border.color: "#1AFFFFFF"
            }
            // Recessed key bed so the caps sit inside the deck.
            Rectangle {
                x: root.boardX - root.gapPx
                y: root.boardY - root.gapPx
                width: root.boardWPx + root.gapPx * 2
                height: root.boardHPx + root.gapPx * 2
                radius: Math.max(8, root.keyDepthPx + 4)
                color: "#4A000000"
                border.width: 1
                border.color: "#17FFFFFF"
            }

            // The board is drawn straight on so the legends stay sharp.
            // Depth comes from the thick tray and the sculpted keycaps.
            Item {
                id: boardPivot
                x: root.boardX
                y: root.boardY
                width: root.boardWPx
                height: root.boardHPx

                Repeater {
                    model: root.laidRows
                    delegate: Item {
                        id: rowItem
                        width: boardPivot.width
                        height: boardPivot.height
                        property var rowKeys: modelData.keys

                        Repeater {
                            model: rowItem.rowKeys
                            delegate: Item {
                                id: keyItem
                                x: modelData.x
                                y: modelData.y
                                width: modelData.w
                                height: modelData.h !== undefined ? modelData.h : root.keyHPx

                                readonly property string legend: modelData.legend
                                readonly property string canonical: modelData.canonical
                                readonly property string display: modelData.display
                                readonly property bool isSpace: legend === "space"
                                readonly property bool hasBind: canonical !== "" && root.keyHasBind(canonical)
                                readonly property bool hasMacro: canonical !== "" && root.keyHasMacro(canonical)
                                readonly property bool both: hasBind && hasMacro
                                readonly property bool lit: hasBind || hasMacro
                                readonly property bool hit: canonical !== "" && root.searchHit(canonical)
                                readonly property bool dimmed: root.searchActive && !hit
                                readonly property var tone: root.keyColors(hasBind, hasMacro, keyHover.hovered)
                                readonly property real depth: root.keyDepthPx
                                readonly property real capsRadius: Math.max(5, Math.min(11, Math.round(root.keyHPx * 0.18)))
                                readonly property real capInset: Math.max(3, Math.min(6, Math.round(keyItem.width * 0.075)))
                                readonly property real topH: Math.max(10, keyItem.height - keyItem.depth)

                                opacity: dimmed ? 0.30 : 1.0
                                Behavior on opacity { NumberAnimation { duration: 120 } }

                                HoverHandler { id: keyHover; cursorShape: Qt.PointingHandCursor }

                                // Soft glass halo around keys that are on.
                                Rectangle {
                                    visible: keyItem.lit
                                    x: -5
                                    y: -5
                                    width: parent.width + 10
                                    height: parent.height + 10
                                    radius: keyItem.capsRadius + 5
                                    color: "transparent"
                                    border.width: 4
                                    border.color: keyItem.tone.halo0
                                    antialiasing: true
                                }
                                Rectangle {
                                    visible: keyItem.lit
                                    x: -2
                                    y: -2
                                    width: parent.width + 4
                                    height: parent.height + 4
                                    radius: keyItem.capsRadius + 2
                                    color: "transparent"
                                    border.width: 2
                                    border.color: keyItem.tone.halo1
                                    antialiasing: true
                                }
                                // Search match: bright rings around the key.
                                Rectangle {
                                    visible: keyItem.hit
                                    x: -5
                                    y: -5
                                    width: parent.width + 10
                                    height: parent.height + 10
                                    radius: keyItem.capsRadius + 5
                                    color: "transparent"
                                    border.width: 2.5
                                    border.color: "#FFFFFFFF"
                                    antialiasing: true
                                }
                                Rectangle {
                                    visible: keyItem.hit
                                    x: -9
                                    y: -9
                                    width: parent.width + 18
                                    height: parent.height + 18
                                    radius: keyItem.capsRadius + 9
                                    color: "transparent"
                                    border.width: 1
                                    border.color: "#59FFFFFF"
                                    antialiasing: true
                                }

                                // Lower shell of the keycap: a thick glass block.
                                // The top face sits on it, so the sides and the
                                // front wall show and the cap reads as 3D.
                                Rectangle {
                                    id: capBase
                                    x: 0
                                    y: 2
                                    width: keyItem.width
                                    height: keyItem.height - 2
                                    radius: keyItem.capsRadius
                                    antialiasing: true
                                    gradient: Gradient {
                                        GradientStop { position: 0.0; color: keyItem.tone.base0 }
                                        GradientStop { position: 0.52; color: keyItem.tone.base1 }
                                        GradientStop { position: 0.86; color: keyItem.tone.base2 }
                                        GradientStop { position: 1.0; color: keyItem.tone.base3 }
                                    }
                                    border.width: 1
                                    border.color: keyItem.tone.baseBorder
                                    Behavior on border.color { ColorAnimation { duration: 90 } }
                                }
                                // Bright lower lip on the front wall of the cap.
                                Rectangle {
                                    x: 6
                                    y: keyItem.height - 5
                                    width: Math.max(0, keyItem.width - 12)
                                    height: 1.5
                                    radius: 1
                                    color: keyItem.tone.lip
                                    opacity: keyHover.hovered ? 0.98 : 0.86
                                }

                                // Tapered glass top face, narrower than the base.
                                Rectangle {
                                    id: capTop
                                    x: keyItem.capInset
                                    y: 0
                                    width: Math.max(6, keyItem.width - keyItem.capInset * 2)
                                    height: keyItem.topH
                                    radius: Math.max(4, keyItem.capsRadius - 1)
                                    antialiasing: true
                                    gradient: Gradient {
                                        GradientStop { position: 0.0; color: keyItem.tone.top0 }
                                        GradientStop { position: 0.5; color: keyItem.tone.top1 }
                                        GradientStop { position: 1.0; color: keyItem.tone.top2 }
                                    }
                                    border.width: keyItem.tone.ring
                                    border.color: keyItem.tone.border
                                    Behavior on border.color { ColorAnimation { duration: 90 } }

                                    // Top gloss inside the cap.
                                    Rectangle {
                                        x: 4
                                        y: 3
                                        width: Math.max(0, parent.width - 8)
                                        height: Math.max(4, parent.height * 0.42)
                                        radius: Math.max(2, parent.radius - 2)
                                        antialiasing: true
                                        gradient: Gradient {
                                            GradientStop { position: 0.0; color: keyItem.tone.gloss }
                                            GradientStop { position: 1.0; color: "#00FFFFFF" }
                                        }
                                    }
                                    // Light catching the front bevel of the top face.
                                    Rectangle {
                                        x: 7
                                        y: parent.height - 3
                                        width: Math.max(0, parent.width - 14)
                                        height: 1
                                        radius: 1
                                        color: keyItem.tone.bevel
                                        opacity: keyHover.hovered ? 0.9 : 0.7
                                    }

                                    // Small neutral marker for macro keys.
                                    Rectangle {
                                        visible: keyItem.hasMacro
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        anchors.rightMargin: 5
                                        anchors.topMargin: 5
                                        width: 5
                                        height: 5
                                        radius: 3
                                        color: "#FFFFFF"
                                        opacity: keyItem.hasBind ? 0.95 : 0.85
                                    }
                                }

                                Text {
                                    x: keyItem.capInset
                                    y: 0
                                    width: Math.max(0, keyItem.width - keyItem.capInset * 2)
                                    height: keyItem.topH
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    text: keyItem.display
                                    visible: keyItem.display !== ""
                                    color: keyItem.lit
                                           ? "#FFFFFF"
                                           : (keyHover.hovered ? Theme.ink : Theme.inkMuted)
                                    font.family: Theme.font
                                    font.pixelSize: root.keyFontSize(keyItem.display, keyItem.isSpace)
                                    font.weight: keyItem.lit ? Theme.wSemiBold : Theme.wMedium
                                    elide: Text.ElideRight
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.openInspector(
                                        keyItem.canonical !== "" ? keyItem.canonical : keyItem.legend,
                                        keyItem.display !== "" ? keyItem.display : keyItem.legend)
                                }
                            }
                        }
                    }
                }
            }
        }

        // Compact mouse row: keeps mouse binds and mouse macro keys inspectable.
        Item {
            id: mouseStrip
            x: root.padPx
            y: deck.height - root.padPx - 32
            width: deck.width - 2 * root.padPx
            height: 32

            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Mouse"
                    color: Theme.inkDim
                    font.family: Theme.font
                    font.pixelSize: 11
                    font.weight: Theme.wMedium
                }

                Row {
                    spacing: 6
                    Repeater {
                        model: root.mouseKeys
                        delegate: Item {
                            id: mouseChip
                            readonly property bool hasBind: root.keyHasBind(modelData.key)
                            readonly property bool hasMacro: root.keyHasMacro(modelData.key)
                            readonly property bool both: hasBind && hasMacro
                            readonly property bool hit: root.searchHit(modelData.key)
                            readonly property bool dimmed: root.searchActive && !hit
                            readonly property var tone: root.chipColors(hasBind, hasMacro, mouseHover.hovered)
                            width: Math.max(48, mouseChipText.implicitWidth + 18)
                            height: 26

                            opacity: dimmed ? 0.30 : 1.0
                            Behavior on opacity { NumberAnimation { duration: 120 } }

                            HoverHandler { id: mouseHover; cursorShape: Qt.PointingHandCursor }

                            // Soft halo on lit mouse chips (same glass language as the keys).
                            Rectangle {
                                visible: mouseChip.hasBind || mouseChip.hasMacro
                                x: -2
                                y: -2
                                width: parent.width + 4
                                height: parent.height + 4
                                radius: 10
                                color: "transparent"
                                border.width: 2
                                border.color: mouseChip.tone.halo
                                antialiasing: true
                            }
                            Rectangle {
                                visible: mouseChip.hit
                                x: -4
                                y: -4
                                width: parent.width + 8
                                height: parent.height + 8
                                radius: 11
                                color: "transparent"
                                border.width: 2
                                border.color: "#FFFFFFFF"
                                antialiasing: true
                            }
                            Rectangle {
                                anchors.fill: parent
                                radius: 8
                                antialiasing: true
                                gradient: Gradient {
                                    GradientStop { position: 0.0; color: mouseChip.tone.top }
                                    GradientStop { position: 1.0; color: mouseChip.tone.bottom }
                                }
                                border.width: (mouseChip.hasBind || mouseChip.hasMacro) ? 1.3 : 1
                                border.color: mouseChip.tone.border
                                Behavior on border.color { ColorAnimation { duration: 90 } }
                            }

                            Text {
                                id: mouseChipText
                                anchors.centerIn: parent
                                text: modelData.label
                                color: (mouseChip.hasBind || mouseChip.hasMacro)
                                       ? "#FFFFFF"
                                       : (mouseHover.hovered ? Theme.ink : Theme.inkMuted)
                                font.family: Theme.font
                                font.pixelSize: 11
                                font.weight: (mouseChip.hasBind || mouseChip.hasMacro) ? Theme.wSemiBold : Theme.wMedium
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.openInspector(modelData.key, modelData.label)
                            }
                        }
                    }
                }
            }
        }
    }

    // ——————————————————————— Fortnite binds view ———————————————————————
    Item {
        id: fortniteView
        visible: !root.keyboardView
        x: 28
        y: 74
        width: Math.max(200, root.width - 56)
        height: Math.max(180, root.height - 74 - 20)

        Flickable {
            id: bindFlick
            anchors.fill: parent
            contentWidth: width
            contentHeight: bindCol.height + 48
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height
            clip: true
            pixelAligned: false

            Column {
                id: bindCol
                width: bindFlick.width
                spacing: 0

                Repeater {
                    model: root.bindRows
                    delegate: Item {
                        id: bindWrap
                        width: bindCol.width
                        height: modelData.kind === "group" ? 34 : 58

                        Text {
                            visible: modelData.kind === "group"
                            x: 4
                            y: 12
                            text: modelData.title || ""
                            color: Theme.inkDim
                            font.family: Theme.font
                            font.pixelSize: 12
                            font.weight: Theme.wMedium
                        }

                        Item {
                            id: bindRow
                            visible: modelData.kind === "bind"
                            x: 0
                            y: 2
                            width: bindWrap.width
                            height: 50

                            readonly property string bid: modelData.id || ""
                            readonly property string key0: visible ? root.keyFor(bid, 0) : ""
                            readonly property string key1: visible ? root.keyFor(bid, 1) : ""
                            readonly property real slotStartX: width - 286

                            HoverHandler { id: rowHover; cursorShape: Qt.PointingHandCursor }

                            GlassPanel {
                                anchors.fill: parent
                                radius: 12
                                blur: root.frostLevel
                                backdrop: root.backdrop
                                liquid: true
                                sweep: false
                                hoverSweep: false
                                highlight: true
                                fillTop: rowHover.hovered ? "#18FFFFFF" : "#10FFFFFF"
                                fillBottom: rowHover.hovered ? "#0CFFFFFF" : "#08FFFFFF"
                                borderColor: rowHover.hovered ? "#3AFFFFFF" : "#1EFFFFFF"
                                Behavior on borderColor { ColorAnimation { duration: 110 } }
                            }

                            // Bind name area: opens the inspector for the bound key.
                            Item {
                                x: 0
                                y: 0
                                width: Math.max(80, bindRow.slotStartX)
                                height: parent.height

                                Text {
                                    x: 18
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.max(40, parent.width - 32)
                                    text: modelData.label || ""
                                    color: rowHover.hovered ? "#FFFFFF" : Theme.ink
                                    font.family: Theme.font
                                    font.pixelSize: 13
                                    font.weight: Theme.wMedium
                                    elide: Text.ElideRight
                                    Behavior on color { ColorAnimation { duration: 110 } }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (bindRow.key0 !== "")
                                            root.openInspector(bindRow.key0, bindRow.key0)
                                        else if (bindRow.key1 !== "")
                                            root.openInspector(bindRow.key1, bindRow.key1)
                                        else
                                            root.notify("This bind has no key yet")
                                    }
                                }
                            }

                            // Two key slots per bind (neutral chips, no accent colour).
                            Repeater {
                                model: [0, 1]
                                delegate: Item {
                                    id: slotItem
                                    readonly property int slotIndex: modelData
                                    readonly property string keyText: slotIndex === 0 ? bindRow.key0 : bindRow.key1
                                    x: bindRow.slotStartX + slotIndex * 120
                                    y: (bindRow.height - 30) / 2
                                    width: 112
                                    height: 30

                                    HoverHandler { id: slotHover; cursorShape: Qt.PointingHandCursor }

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 9
                                        antialiasing: true
                                        color: slotItem.keyText !== ""
                                               ? (slotHover.hovered ? "#2EFFFFFF" : "#22FFFFFF")
                                               : (slotHover.hovered ? "#16FFFFFF" : "#0AFFFFFF")
                                        border.width: 1
                                        border.color: slotItem.keyText !== ""
                                                     ? (slotHover.hovered ? "#70FFFFFF" : "#48FFFFFF")
                                                     : (slotHover.hovered ? "#38FFFFFF" : "#1CFFFFFF")
                                        Behavior on color { ColorAnimation { duration: 100 } }
                                        Behavior on border.color { ColorAnimation { duration: 100 } }
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        width: Math.max(0, parent.width - 12)
                                        horizontalAlignment: Text.AlignHCenter
                                        text: slotItem.keyText !== "" ? slotItem.keyText : "Unbound"
                                        color: slotItem.keyText !== "" ? Theme.ink : Theme.inkFaint
                                        font.family: Theme.font
                                        font.pixelSize: 12
                                        font.weight: slotItem.keyText !== "" ? Theme.wSemiBold : Theme.wRegular
                                        elide: Text.ElideRight
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.bindCaptureRequested(bindRow.bid, slotItem.slotIndex)
                                    }
                                }
                            }

                            // Clear both slots.
                            Item {
                                id: clearBtn
                                x: bindRow.width - 14 - 28
                                y: (bindRow.height - 28) / 2
                                width: 28
                                height: 28

                                readonly property bool hasAny: bindRow.key0 !== "" || bindRow.key1 !== ""

                                HoverHandler { id: clearHover; cursorShape: Qt.PointingHandCursor }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: 8
                                    antialiasing: true
                                    color: clearHover.hovered ? "#18FFFFFF" : "transparent"
                                    border.width: 1
                                    border.color: clearHover.hovered ? "#38FFFFFF" : "transparent"
                                    Behavior on color { ColorAnimation { duration: 100 } }
                                }

                                Glyph {
                                    anchors.centerIn: parent
                                    name: "x"
                                    size: 13
                                    stroke: 2.0
                                    color: clearBtn.hasAny
                                           ? (clearHover.hovered ? "#FFFFFF" : Theme.inkSoft)
                                           : Theme.inkFaint
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    enabled: clearBtn.hasAny
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (clearBtn.hasAny)
                                            root.bindCleared(bindRow.bid)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ——————————————————————— Key Inspector ———————————————————————
    Item {
        id: inspectorScrim
        anchors.fill: parent
        z: 60
        visible: opacity > 0.001
        opacity: root.inspectorOpen ? 1.0 : 0.0
        focus: root.inspectorOpen
        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_Escape) {
                root.closeInspector()
                event.accepted = true
            }
        }
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

        Rectangle {
            anchors.fill: parent
            color: "#000000"
            opacity: 0.46
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.inspectorOpen
            onClicked: root.closeInspector()
        }

        GlassPanel {
            id: inspectorPanel
            width: Math.min(420, root.width - 56)
            height: Math.min(root.height - 24, 600)
            y: 12
            x: root.inspectorOpen ? root.width - width - 28 : root.width + 24
            radius: 20
            blur: root.frostLevel
            backdrop: root.backdrop
            shadow: true
            fillTop: "#EF151515"
            fillBottom: "#F20D0D0D"
            borderColor: "#38FFFFFF"
            liquid: true
            sweep: false
            hoverSweep: false
            highlight: false
            opacity: root.inspectorOpen ? 1.0 : 0.0
            visible: opacity > 0.001
            Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onPressed: (mouse) => mouse.accepted = true
            }

            Item {
                id: inspectorHead
                x: 0
                y: 0
                width: parent.width
                height: 62

                Text {
                    x: 20
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(40, parent.width - 84)
                    text: root.inspectedLabel !== "" ? root.inspectedLabel : "Key"
                    color: Theme.ink
                    font.family: Theme.font
                    font.pixelSize: 20
                    font.weight: Theme.wSemiBold
                    font.letterSpacing: -0.2
                    elide: Text.ElideRight
                }

                Item {
                    id: inspectorClose
                    x: parent.width - 16 - 30
                    y: 16
                    width: 30
                    height: 30

                    HoverHandler { id: closeHover; cursorShape: Qt.PointingHandCursor }

                    Rectangle {
                        anchors.fill: parent
                        radius: 9
                        color: closeHover.hovered ? "#18FFFFFF" : "transparent"
                        border.width: 1
                        border.color: closeHover.hovered ? "#38FFFFFF" : "transparent"
                    }
                    Glyph {
                        anchors.centerIn: parent
                        name: "x"
                        size: 13
                        stroke: 2.0
                        color: closeHover.hovered ? "#FFFFFF" : Theme.inkSoft
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.closeInspector()
                    }
                }
            }

            Rectangle {
                x: 20
                y: 62
                width: parent.width - 40
                height: 1
                color: "#18FFFFFF"
            }

            Flickable {
                id: insFlick
                x: 0
                y: 64
                width: parent.width
                height: parent.height - 64
                contentWidth: width
                contentHeight: insCol.height + 24
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height
                clip: true
                pixelAligned: false

                Column {
                    id: insCol
                    x: 20
                    y: 14
                    width: insFlick.width - 40
                    spacing: 8

                    Text {
                        text: "Fortnite binds"
                        color: Theme.inkDim
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Theme.wMedium
                    }

                    Repeater {
                        model: {
                            root.dataRev
                            root.keybinds
                            root.macroSettings
                            return root.inspectorBindEntries()
                        }
                        delegate: Item {
                            width: insCol.width
                            height: 56

                            Rectangle {
                                anchors.fill: parent
                                radius: 12
                                antialiasing: true
                                color: "#0DFFFFFF"
                                border.width: 1
                                border.color: "#1EFFFFFF"
                            }

                            Rectangle {
                                x: 10
                                y: 13
                                width: 30
                                height: 30
                                radius: 9
                                color: "#16FFFFFF"
                                border.width: 1
                                border.color: "#26FFFFFF"
                                Glyph {
                                    anchors.centerIn: parent
                                    name: "keyboard"
                                    size: 14
                                    stroke: 1.7
                                    color: Theme.inkSoft
                                }
                            }

                            Column {
                                x: 48
                                y: 10
                                width: Math.max(30, parent.width - 48 - 126)
                                spacing: 2
                                Text {
                                    width: parent.width
                                    text: modelData.label || "Bind"
                                    color: Theme.ink
                                    font.family: Theme.font
                                    font.pixelSize: 13
                                    font.weight: Theme.wMedium
                                    elide: Text.ElideRight
                                }
                                Text {
                                    width: parent.width
                                    text: "Slot " + (modelData.slot + 1) + "  \u00b7  " + (modelData.key || "")
                                    color: Theme.inkMuted
                                    font.family: Theme.font
                                    font.pixelSize: 11
                                    font.weight: Theme.wRegular
                                    elide: Text.ElideRight
                                }
                            }

                            Item {
                                id: bindChange
                                x: parent.width - 8 - 46 - 6 - 56
                                y: 13
                                width: 56
                                height: 30
                                HoverHandler { id: bindChangeHover; cursorShape: Qt.PointingHandCursor }
                                Rectangle {
                                    anchors.fill: parent
                                    radius: 8
                                    color: bindChangeHover.hovered ? "#20FFFFFF" : "#10FFFFFF"
                                    border.width: 1
                                    border.color: bindChangeHover.hovered ? "#46FFFFFF" : "#28FFFFFF"
                                }
                                Text {
                                    anchors.centerIn: parent
                                    text: "Change"
                                    color: Theme.ink
                                    font.family: Theme.font
                                    font.pixelSize: 11
                                    font.weight: Theme.wMedium
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.requestBindCapture(modelData.bindId, modelData.slot)
                                }
                            }

                            Item {
                                id: bindClear
                                x: parent.width - 8 - 46
                                y: 13
                                width: 46
                                height: 30
                                HoverHandler { id: bindClearHover; cursorShape: Qt.PointingHandCursor }
                                Rectangle {
                                    anchors.fill: parent
                                    radius: 8
                                    color: bindClearHover.hovered ? "#20FFFFFF" : "#10FFFFFF"
                                    border.width: 1
                                    border.color: bindClearHover.hovered ? "#46FFFFFF" : "#28FFFFFF"
                                }
                                Text {
                                    anchors.centerIn: parent
                                    text: "Clear"
                                    color: Theme.inkSoft
                                    font.family: Theme.font
                                    font.pixelSize: 11
                                    font.weight: Theme.wMedium
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.bindSlotCleared(modelData.bindId, modelData.slot)
                                }
                            }
                        }
                    }

                    Text {
                        visible: {
                            root.dataRev
                            root.keybinds
                            return root.inspectorBindEntries().length === 0
                        }
                        text: "No Fortnite binds on this key."
                        color: Theme.inkFaint
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Theme.wRegular
                    }

                    Item { width: 1; height: 6 }

                    Text {
                        text: "Macro keys"
                        color: Theme.inkDim
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Theme.wMedium
                    }

                    Repeater {
                        model: {
                            root.dataRev
                            root.macroSettings
                            return root.inspectorMacroEntries()
                        }
                        delegate: Item {
                            width: insCol.width
                            height: 56

                            Rectangle {
                                anchors.fill: parent
                                radius: 12
                                antialiasing: true
                                color: "#0DFFFFFF"
                                border.width: 1
                                border.color: "#1EFFFFFF"
                            }

                            Rectangle {
                                x: 10
                                y: 13
                                width: 30
                                height: 30
                                radius: 9
                                color: "#16FFFFFF"
                                border.width: 1
                                border.color: "#26FFFFFF"
                                Glyph {
                                    anchors.centerIn: parent
                                    name: "zap"
                                    size: 14
                                    stroke: 1.7
                                    color: Theme.inkSoft
                                }
                            }

                            Column {
                                x: 48
                                y: 10
                                width: Math.max(30, parent.width - 48 - 126)
                                spacing: 2
                                Text {
                                    width: parent.width
                                    text: modelData.title || "Macro"
                                    color: Theme.ink
                                    font.family: Theme.font
                                    font.pixelSize: 13
                                    font.weight: Theme.wMedium
                                    elide: Text.ElideRight
                                }
                                Text {
                                    width: parent.width
                                    text: (modelData.role || "Macro key") + "  \u00b7  " + (modelData.key || "")
                                    color: Theme.inkMuted
                                    font.family: Theme.font
                                    font.pixelSize: 11
                                    font.weight: Theme.wRegular
                                    elide: Text.ElideRight
                                }
                            }

                            Item {
                                id: macroChange
                                x: parent.width - 8 - 46 - 6 - 56
                                y: 13
                                width: 56
                                height: 30
                                HoverHandler { id: macroChangeHover; cursorShape: Qt.PointingHandCursor }
                                Rectangle {
                                    anchors.fill: parent
                                    radius: 8
                                    color: macroChangeHover.hovered ? "#20FFFFFF" : "#10FFFFFF"
                                    border.width: 1
                                    border.color: macroChangeHover.hovered ? "#46FFFFFF" : "#28FFFFFF"
                                }
                                Text {
                                    anchors.centerIn: parent
                                    text: "Change"
                                    color: Theme.ink
                                    font.family: Theme.font
                                    font.pixelSize: 11
                                    font.weight: Theme.wMedium
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.requestMacroCapture(modelData.macroId, modelData.field)
                                }
                            }

                            Item {
                                id: macroClear
                                x: parent.width - 8 - 46
                                y: 13
                                width: 46
                                height: 30
                                HoverHandler { id: macroClearHover; cursorShape: Qt.PointingHandCursor }
                                Rectangle {
                                    anchors.fill: parent
                                    radius: 8
                                    color: macroClearHover.hovered ? "#20FFFFFF" : "#10FFFFFF"
                                    border.width: 1
                                    border.color: macroClearHover.hovered ? "#46FFFFFF" : "#28FFFFFF"
                                }
                                Text {
                                    anchors.centerIn: parent
                                    text: "Clear"
                                    color: Theme.inkSoft
                                    font.family: Theme.font
                                    font.pixelSize: 11
                                    font.weight: Theme.wMedium
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.macroKeyCleared(modelData.macroId, modelData.field)
                                }
                            }
                        }
                    }

                    Text {
                        visible: {
                            root.dataRev
                            root.macroSettings
                            return root.inspectorMacroEntries().length === 0
                        }
                        text: "No macro assigned to this key."
                        color: Theme.inkFaint
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Theme.wRegular
                    }

                    Item { width: 1; height: 2 }

                    // Add macro: assign this key to any macro.
                    Item {
                        id: addMacroBtn
                        width: insCol.width
                        height: 38
                        HoverHandler { id: addMacroHover; cursorShape: Qt.PointingHandCursor }
                        Rectangle {
                            anchors.fill: parent
                            radius: 11
                            antialiasing: true
                            color: root.inspectorAddMacroOpen ? "#26FFFFFF"
                                   : (addMacroHover.hovered ? "#1CFFFFFF" : "#10FFFFFF")
                            border.width: 1
                            border.color: root.inspectorAddMacroOpen ? "#70FFFFFF"
                                           : (addMacroHover.hovered ? "#52FFFFFF" : "#2EFFFFFF")
                            Behavior on color { ColorAnimation { duration: 110 } }
                            Behavior on border.color { ColorAnimation { duration: 110 } }
                        }
                        Row {
                            anchors.centerIn: parent
                            spacing: 7
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "+"
                                color: Theme.ink
                                font.family: Theme.font
                                font.pixelSize: 15
                                font.weight: Theme.wMedium
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.inspectorAddMacroOpen ? "Close macro picker" : "Add macro"
                                color: Theme.ink
                                font.family: Theme.font
                                font.pixelSize: 12
                                font.weight: Theme.wSemiBold
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.inspectorAddMacroOpen)
                                    root.inspectorAddMacroOpen = false
                                else
                                    root.openMacroPicker()
                            }
                        }
                    }

                    // Macro picker: choose the role, search, then select a macro.
                    Column {
                        visible: root.inspectorAddMacroOpen
                        width: insCol.width
                        spacing: 8

                        Text {
                            text: "Assign " + (root.inspectedLabel !== "" ? root.inspectedLabel : root.inspectedKey) + " as"
                            color: Theme.inkSoft
                            font.family: Theme.font
                            font.pixelSize: 12
                            font.weight: Theme.wMedium
                        }

                        // Toggle key / Activation key switch.
                        Item {
                            width: parent.width
                            height: 34
                            Rectangle {
                                anchors.fill: parent
                                radius: 11
                                antialiasing: true
                                color: "#12FFFFFF"
                                border.width: 1
                                border.color: "#28FFFFFF"
                            }
                            Rectangle {
                                x: root.macroPickerRole === "activationKey" ? 3 + (parent.width - 6) / 2 : 3
                                y: 3
                                width: (parent.width - 6) / 2
                                height: 28
                                radius: 9
                                antialiasing: true
                                color: "#2EFFFFFF"
                                border.width: 1
                                border.color: "#5AFFFFFF"
                                Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                            }
                            Row {
                                id: pickerRoleRow
                                x: 3
                                y: 3
                                width: parent.width - 6
                                height: 28
                                spacing: 0
                                Repeater {
                                    model: [{ id: "toggleKey", label: "Toggle key" }, { id: "activationKey", label: "Activation key" }]
                                    delegate: Item {
                                        width: pickerRoleRow.width / 2
                                        height: 28
                                        readonly property bool active: root.macroPickerRole === modelData.id
                                        HoverHandler { id: roleHover; cursorShape: Qt.PointingHandCursor }
                                        Text {
                                            anchors.centerIn: parent
                                            text: modelData.label
                                            color: parent.active ? "#FFFFFF" : (roleHover.hovered ? Theme.inkSoft : Theme.inkMuted)
                                            font.family: Theme.font
                                            font.pixelSize: 11
                                            font.weight: parent.active ? Theme.wSemiBold : Theme.wMedium
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.macroPickerRole = modelData.id
                                        }
                                    }
                                }
                            }
                        }

                        // Search macros.
                        Item {
                            width: parent.width
                            height: 36
                            Rectangle {
                                anchors.fill: parent
                                radius: 11
                                antialiasing: true
                                color: "#0FFFFFFF"
                                border.width: 1
                                border.color: pickerInput.activeFocus ? "#60FFFFFF" : "#28FFFFFF"
                            }
                            Glyph {
                                x: 11
                                anchors.verticalCenter: parent.verticalCenter
                                name: "search"
                                size: 13
                                stroke: 1.8
                                color: Theme.inkMuted
                            }
                            TextInput {
                                id: pickerInput
                                x: 32
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 44
                                height: parent.height
                                verticalAlignment: TextInput.AlignVCenter
                                text: root.macroPickerQuery
                                color: Theme.ink
                                selectionColor: "#40FFFFFF"
                                selectedTextColor: Theme.ink
                                font.family: Theme.font
                                font.pixelSize: 12
                                font.weight: Theme.wMedium
                                clip: true
                                onTextEdited: root.macroPickerQuery = text
                                Keys.onEscapePressed: root.inspectorAddMacroOpen = false
                            }
                            Text {
                                visible: root.macroPickerQuery === ""
                                x: 32
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Search macros\u2026"
                                color: Theme.inkMuted
                                font.family: Theme.font
                                font.pixelSize: 12
                                font.weight: Theme.wRegular
                            }
                        }

                        Repeater {
                            model: {
                                root.dataRev
                                root.macroSettings
                                root.macroPickerQuery
                                return root.filteredMacros()
                            }
                            delegate: Item {
                                readonly property bool allowed: root.macroPickerRole !== "activationKey" || modelData.activation === true
                                width: insCol.width
                                height: 44
                                HoverHandler { id: pickHover; cursorShape: Qt.PointingHandCursor }
                                Rectangle {
                                    anchors.fill: parent
                                    radius: 10
                                    antialiasing: true
                                    color: pickHover.hovered && allowed ? "#18FFFFFF" : "#0AFFFFFF"
                                    border.width: 1
                                    border.color: pickHover.hovered && allowed ? "#40FFFFFF" : "#1AFFFFFF"
                                    opacity: allowed ? 1.0 : 0.4
                                }
                                Column {
                                    x: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.max(30, parent.width - 24 - 92)
                                    spacing: 1
                                    Text {
                                        width: parent.width
                                        text: modelData.title
                                        color: Theme.ink
                                        font.family: Theme.font
                                        font.pixelSize: 12
                                        font.weight: Theme.wMedium
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        width: parent.width
                                        text: modelData.group + (modelData.activation ? "" : "  \u00b7  Toggle only")
                                        color: Theme.inkMuted
                                        font.family: Theme.font
                                        font.pixelSize: 10
                                        font.weight: Theme.wRegular
                                        elide: Text.ElideRight
                                    }
                                }
                                Text {
                                    anchors.right: parent.right
                                    anchors.rightMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: allowed ? root.pickerRoleLabel() : "Toggle only"
                                    color: allowed ? Theme.inkSoft : Theme.inkMuted
                                    font.family: Theme.font
                                    font.pixelSize: 10
                                    font.weight: Theme.wMedium
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    enabled: allowed
                                    cursorShape: allowed ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: root.chooseMacroForInspected(modelData.id, modelData.activation)
                                }
                            }
                        }

                        Text {
                            visible: {
                                root.dataRev
                                root.macroSettings
                                root.macroPickerQuery
                                return root.filteredMacros().length === 0
                            }
                            text: "No macros match \"" + root.macroPickerQuery + "\"."
                            color: Theme.inkFaint
                            font.family: Theme.font
                            font.pixelSize: 11
                            font.weight: Theme.wRegular
                        }
                    }
                }
            }
        }
    }
}
