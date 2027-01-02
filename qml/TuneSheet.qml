import QtQuick
import QtQuick.Controls
import AuroraHub
import "MacroData.js" as Data
import "KeybindsData.js" as Keybinds

// Right-hand tune sheet. Every macro has its own functional layout driven by
// macroSettings + the Fortnite keybinds. All colours are neutral (black/grey/white).
Item {
    id: root

    property bool open: false
    property Item backdrop: null
    property string tabId: ""
    property string rowId: ""
    property var rowData: null
    property string comboId: ""
    property bool checked: false
    property var notify: function(text) {}
    property var macroSettings: ({})
    property var keybinds: ({})

    signal closeRequested()
    signal toggledRequested(bool value)
    signal macroFieldChanged(string macroId, string field, var value)
    signal macroStyleChosen(string macroId, string styleId)
    signal keyCaptureRequested(string macroId, string field)
    signal slotChosen(string macroId, string slotKey, int slot)
    signal resetRequested(string macroId)
    signal comboSelected(string comboId)
    signal comboAdded()
    signal comboFieldChanged(string comboId, string field, var value)
    signal comboStepsChanged(string comboId, var steps)
    signal comboDeleted(string comboId)
    signal comboRecordRequested(string comboId)
    signal comboKeyCaptureRequested(string comboId, string field)

    readonly property var styleIds: ["shotgun", "pickaxe", "sprint"]
    readonly property var styleLabels: ({ "shotgun": "Shotgun", "pickaxe": "Pickaxe", "sprint": "Sprint" })
    readonly property var shortLabels: ({
        "wall": "Wall", "stair": "Stair", "cone": "Cone", "floor": "Floor",
        "placeBuilding": "Place", "selectEdit": "Select", "edit": "Building Edit",
        "resetEdit": "Reset Edit", "jump": "Jump", "sprint": "Sprint", "crouch": "Crouch",
        "interact": "Interact", "pickaxe": "Pickaxe", "shotgun": "Shotgun", "util": "Util",
        "shoot": "Shoot", "rotate": "Rotate"
    })
    readonly property var titleMap: ({
        "dragEdit": "Drag edit", "singleEdit": "Single edit", "doubleEdit": "Rapid edit",
        "simpleEdit": "Simple edit", "instantBuild": "Instant build", "prefire": "Prefire",
        "wallRetake": "Wall retake", "clickSprint": "Click sprint", "zennMantle": "Zenn mantle",
        "crouchPeek": "Crouch peek", "antiAim": "Anti aim", "weaponPullout": "Weapon pullout",
        "fastHeal": "Fast heal", "pickup": "Pickup", "ownCombo": "Own combo"
    })
    readonly property bool isComboEditor: root.rowId === "ownCombo"

    // ——————————————— Setting lookups ———————————————
    function clampMs(v) {
        var n = Math.round(Number(v))
        if (!(n >= 0))
            n = 0
        return Math.max(0, Math.min(100, n))
    }
    function macroOf(mid) {
        var s = root.macroSettings
        return (s && s[mid]) ? s[mid] : ({})
    }
    function value(mid, field, fallback) {
        var m = root.macroOf(mid)
        if (m && m[field] !== undefined && m[field] !== null)
            return m[field]
        return fallback
    }
    function ms(mid, field, fallback) {
        return root.clampMs(root.value(mid, field, fallback))
    }
    function slotOf(mid, bindId) {
        var m = root.macroOf(mid)
        var slots = m ? m.slots : null
        if (slots && slots[bindId] !== undefined)
            return slots[bindId] === 1 ? 1 : 0
        return 0
    }
    function keyName(bindId, slot) {
        var kb = root.keybinds || {}
        var k = Keybinds.keyAt(kb, bindId, slot === 1 ? 1 : 0)
        return (k && k !== "") ? k : ""
    }
    function effectiveSlot(bindId, preferred) {
        var arr = root.keybinds && root.keybinds[bindId] ? root.keybinds[bindId] : []
        var s = preferred === 1 ? 1 : 0
        if (arr[s] && arr[s] !== "")
            return s
        var other = 1 - s
        if (arr[other] && arr[other] !== "")
            return other
        return s
    }
    function resolvedName(bindId, preferred) {
        var s = root.effectiveSlot(bindId, preferred)
        var k = root.keyName(bindId, s)
        return k !== "" ? k : "Unbound"
    }
    function keyList(bindId) {
        var out = []
        var arr = root.keybinds && root.keybinds[bindId] ? root.keybinds[bindId] : []
        for (var i = 0; i < 2; i++) {
            var k = arr[i]
            if (k && k !== "")
                out.push({ slot: i, key: k })
        }
        return out
    }
    function bindLabel(bindId) {
        var l = ""
        if (typeof Keybinds.bindLabel === "function")
            l = Keybinds.bindLabel(bindId)
        if (!l && root.shortLabels[bindId])
            l = root.shortLabels[bindId]
        return l || String(bindId || "")
    }
    function shortLabel(bindId) {
        return root.shortLabels[bindId] || root.bindLabel(bindId)
    }

    // ——————————————— Timeline entries ———————————————
    function bindEntry(mid, bindId, kind, suffix) {
        var pref = root.slotOf(mid, bindId)
        var k = root.resolvedName(bindId, pref)
        var text = root.shortLabel(bindId) + " · " + k + (suffix ? " · " + suffix : "")
        return {
            text: text, kind: kind || "key", macroId: mid, bindId: bindId,
            slotKey: bindId, choose: true, bindLabel: root.bindLabel(bindId)
        }
    }
    function styleEntry(mid, styleId) {
        var k = root.resolvedName(styleId, root.slotOf(mid, styleId))
        return {
            text: (root.styleLabels[styleId] || styleId) + " · " + k,
            kind: "key", macroId: mid, bindId: styleId, slotKey: styleId,
            choose: true, bindLabel: root.bindLabel(styleId)
        }
    }
    function waitEntry(ms) {
        return { text: root.clampMs(ms) + " ms", kind: "wait" }
    }
    function noteEntry(text) {
        return { text: String(text), kind: "wait" }
    }

    function dragTimeline() {
        var out = []
        var enabled = root.value("dragEdit", "stylesEnabled", false) === true
        var choice = String(root.value("dragEdit", "styleChoice", "") || "")
        var when = root.value("dragEdit", "styleWhen", "before") === "after" ? "after" : "before"
        var hasStyle = enabled && choice !== ""
        if (hasStyle && when === "before") {
            out.push(root.styleEntry("dragEdit", choice))
            out.push(root.waitEntry(root.ms("dragEdit", "styleDelayMs", 30)))
        }
        out.push(root.bindEntry("dragEdit", "edit", "key", ""))
        out.push(root.waitEntry(root.ms("dragEdit", "delayMs", 15)))
        out.push(root.bindEntry("dragEdit", "selectEdit", "hold", "hold"))
        if (hasStyle && when === "after") {
            out.push(root.waitEntry(root.ms("dragEdit", "styleDelayMs", 30)))
            out.push(root.styleEntry("dragEdit", choice))
        }
        return out
    }
    function singleTimeline() {
        return [
            root.bindEntry("singleEdit", "edit", "key", ""),
            root.waitEntry(root.ms("singleEdit", "delayMs", 18)),
            root.bindEntry("singleEdit", "selectEdit", "key", "")
        ]
    }
    function rapidTimeline() {
        return [
            root.bindEntry("doubleEdit", "edit", "key", ""),
            root.waitEntry(root.ms("doubleEdit", "delayMs", 24)),
            root.bindEntry("doubleEdit", "selectEdit", "key", ""),
            root.waitEntry(root.ms("doubleEdit", "chainDelayMs", 40)),
            root.noteEntry("repeat while held")
        ]
    }
    function simpleTimeline() {
        return [
            root.bindEntry("simpleEdit", "edit", "key", ""),
            root.waitEntry(root.ms("simpleEdit", "delayMs", 12)),
            root.noteEntry("repeat while held")
        ]
    }
    function instantTimeline() {
        var kb = root.keybinds || {}
        if (typeof Keybinds.isMouseOnly === "function" && Keybinds.isMouseOnly(kb, "placeBuilding") === true) {
            return [{ text: "Place · Unbound · hold", kind: "wait", macroId: "instantBuild",
                      bindId: "placeBuilding", slotKey: "placeBuilding", choose: false }]
        }
        return [root.bindEntry("instantBuild", "placeBuilding", "hold", "hold")]
    }
    function prefireTimeline() {
        return [
            root.bindEntry("prefire", "shoot", "key", ""),
            root.waitEntry(root.ms("prefire", "delayMs", 14)),
            root.bindEntry("prefire", "wall", "key", ""),
            root.bindEntry("prefire", "placeBuilding", "key", "")
        ]
    }
    function wallRetakeTimeline() {
        return [
            root.bindEntry("wallRetake", "shoot", "hold", "hold"),
            root.bindEntry("wallRetake", "placeBuilding", "hold", "hold"),
            root.noteEntry("on release"),
            root.bindEntry("wallRetake", "wall", "key", ""),
            root.bindEntry("wallRetake", "placeBuilding", "hold", "release")
        ]
    }
    function clickSprintTimeline() {
        return [
            root.bindEntry("clickSprint", "shoot", "key", ""),
            root.waitEntry(root.ms("clickSprint", "delayMs", 10)),
            root.bindEntry("clickSprint", "sprint", "key", "")
        ]
    }
    function zennStairTimeline() {
        return [
            root.bindEntry("zennMantle", "stair", "key", ""),
            root.bindEntry("zennMantle", "rotate", "key", "once"),
            root.bindEntry("zennMantle", "placeBuilding", "hold", "hold"),
            root.bindEntry("zennMantle", "jump", "spam", "spam"),
            root.waitEntry(root.ms("zennMantle", "spaceDelayMs", 16)),
            root.noteEntry("repeat")
        ]
    }
    function zennWallFloorTimeline() {
        return [
            root.bindEntry("zennMantle", "placeBuilding", "hold", "hold"),
            root.bindEntry("zennMantle", "wall", "key", ""),
            root.waitEntry(root.ms("zennMantle", "floorDelayMs", 20)),
            root.bindEntry("zennMantle", "floor", "key", ""),
            root.waitEntry(root.ms("zennMantle", "floorDelayMs", 20)),
            root.noteEntry("repeat")
        ]
    }
    function zennJumpTimeline() {
        return [
            root.bindEntry("zennMantle", "jump", "spam", "spam"),
            root.waitEntry(root.ms("zennMantle", "spaceDelayMs", 16)),
            root.noteEntry("repeat")
        ]
    }
    function crouchPeekTimeline() {
        return [
            root.bindEntry("crouchPeek", "shoot", "key", "press"),
            root.bindEntry("crouchPeek", "crouch", "key", ""),
            root.waitEntry(root.ms("crouchPeek", "delayMs", 10)),
            root.bindEntry("crouchPeek", "shoot", "key", "hold")
        ]
    }
    function antiAimTimeline() {
        return [
            root.bindEntry("antiAim", "crouch", "spam", "spam"),
            root.waitEntry(root.ms("antiAim", "delayMs", 20)),
            root.noteEntry("repeat")
        ]
    }
    function weaponTimeline() {
        var out = []
        var choice = String(root.value("weaponPullout", "styleChoice", "") || "")
        var when = root.value("weaponPullout", "styleWhen", "before") === "after" ? "after" : "before"
        if (choice === "") {
            out.push(root.bindEntry("weaponPullout", "edit", "key", ""))
            return out
        }
        if (when === "before") {
            out.push(root.styleEntry("weaponPullout", choice))
            out.push(root.waitEntry(root.ms("weaponPullout", "delayMs", 22)))
            out.push(root.bindEntry("weaponPullout", "edit", "key", ""))
        } else {
            out.push(root.bindEntry("weaponPullout", "edit", "key", ""))
            out.push(root.waitEntry(root.ms("weaponPullout", "delayMs", 22)))
            out.push(root.styleEntry("weaponPullout", choice))
        }
        return out
    }
    function fastHealTimeline() {
        return [
            root.bindEntry("fastHeal", "util", "key", ""),
            root.waitEntry(root.ms("fastHeal", "delayMs", 15)),
            root.bindEntry("fastHeal", "shoot", "key", "")
        ]
    }
    function pickupTimeline() {
        var d = root.ms("pickup", "delayMs", 20)
        return [
            root.bindEntry("pickup", "interact", "key", ""),
            root.waitEntry(d),
            root.bindEntry("pickup", "interact", "key", ""),
            root.waitEntry(d),
            root.noteEntry("repeat")
        ]
    }

    // ——————————————— Combo helpers ———————————————
    function combos() {
        var s = root.macroSettings
        var c = s && s.ownCombo ? s.ownCombo : null
        return (c && c.combos && c.combos.length) ? c.combos : []
    }
    function selectedCombo() {
        var list = root.combos()
        if (list.length === 0)
            return null
        if (root.comboId !== "") {
            for (var i = 0; i < list.length; i++) {
                if (list[i] && list[i].id === root.comboId)
                    return list[i]
            }
        }
        return list[0]
    }
    function selectedComboId() {
        var c = root.selectedCombo()
        return c ? String(c.id) : ""
    }
    function copySteps(steps) {
        var out = []
        var list = steps && steps.length ? steps : []
        for (var i = 0; i < list.length; i++) {
            out.push({
                key: String(list[i].key || ""),
                delayMs: root.clampMs(list[i].delayMs)
            })
        }
        return out
    }
    function setComboStepDelay(index, v) {
        var c = root.selectedCombo()
        if (!c)
            return
        var steps = root.copySteps(c.steps)
        if (index < 0 || index >= steps.length)
            return
        steps[index].delayMs = root.clampMs(v)
        root.comboStepsChanged(c.id, steps)
    }
    function removeComboStep(index) {
        var c = root.selectedCombo()
        if (!c)
            return
        var steps = root.copySteps(c.steps)
        if (index < 0 || index >= steps.length)
            return
        steps.splice(index, 1)
        root.comboStepsChanged(c.id, steps)
    }
    function comboTimeline(c) {
        var out = []
        if (!c || !c.steps)
            return out
        for (var i = 0; i < c.steps.length; i++) {
            out.push({ text: String(c.steps[i].key || "Key"), kind: "key" })
            if (i + 1 < c.steps.length)
                out.push(root.waitEntry(root.clampMs(c.steps[i].delayMs)))
        }
        return out
    }
    function comboStepCount(c) {
        return (c && c.steps) ? c.steps.length : 0
    }
    function comboStep(index) {
        var c = root.selectedCombo()
        if (!c || !c.steps || index < 0 || index >= c.steps.length)
            return { key: "", delayMs: 15 }
        return c.steps[index]
    }
    function comboStepAt(index) {
        return root.comboStep(index)
    }
    function comboAt(index) {
        var list = root.combos()
        return (index >= 0 && index < list.length) ? list[index] : { id: "", name: "" }
    }
    function comboTitle() {
        var c = root.selectedCombo()
        if (c && String(c.name || "") !== "")
            return String(c.name)
        return "Own combo"
    }
    function headerTitle() {
        if (root.isComboEditor)
            return root.comboTitle()
        if (root.rowData && root.rowData.title)
            return String(root.rowData.title)
        return root.titleMap[root.rowId] || "Macro"
    }
    function headerKeyLabel() {
        if (root.isComboEditor)
            return ""
        var m = root.macroOf(root.rowId)
        return String(m && m.activationKey ? m.activationKey : "")
    }

    // ——————————————— Slot chooser ———————————————
    function openSlotChooser(macroId, bindId, slotKey, ax, ay) {
        var list = root.keyList(bindId)
        slotPicker.macroId = macroId || root.rowId
        slotPicker.bindId = bindId
        slotPicker.slotKey = slotKey || bindId
        slotPicker.options = list
        slotPicker.currentSlot = root.effectiveSlot(bindId, root.slotOf(macroId || root.rowId, bindId))
        var w = 248
        var h = 54 + Math.max(1, list.length) * 42 + 10
        var px = Math.max(12, Math.min(root.width - w - 12, ax - w / 2))
        var py = ay - h - 12
        if (py < 12)
            py = Math.min(Math.max(12, root.height - h - 12), ay + 18)
        slotPicker.openX = px
        slotPicker.openY = py
        if (slotPicker.opened)
            slotPicker.close()
        slotPicker.open()
    }
    function closeSlotChooser() {
        if (slotPicker.opened)
            slotPicker.close()
    }
    function handleTimelineKey(entry, ax, ay) {
        if (!entry || !entry.bindId)
            return
        if (entry.kind !== "key" && entry.kind !== "hold" && entry.kind !== "spam")
            return
        root.openSlotChooser(entry.macroId || root.rowId, entry.bindId, entry.slotKey || entry.bindId, ax, ay)
    }

    onRowIdChanged: {
        bodyFlick.contentY = 0
        root.closeSlotChooser()
    }
    onTabIdChanged: {
        bodyFlick.contentY = 0
        root.closeSlotChooser()
    }
    onOpenChanged: {
        if (!root.open)
            root.closeSlotChooser()
    }

    // ——————————————— Inline components ———————————————
    component KeyRow: Item {
        id: rowItem
        property string label: ""
        property string keyText: "None"
        property Item backdrop: null
        readonly property bool hasKey: keyText !== "" && keyText !== "None"
        signal activated()
        signal cleared()

        width: 100
        height: 46

        HoverHandler { id: rowHover; cursorShape: Qt.PointingHandCursor }

        Text {
            x: 0
            anchors.verticalCenter: parent.verticalCenter
            text: rowItem.label
            color: Theme.inkSoft
            font.family: Theme.font
            font.pixelSize: 13
            font.weight: Theme.wMedium
        }

        // Delete this key so the macro stops using it.
        Item {
            id: clearBtn
            visible: rowItem.hasKey
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: visible ? 28 : 0
            height: 28
            HoverHandler { id: clearHover; cursorShape: Qt.PointingHandCursor }
            Rectangle {
                anchors.fill: parent
                radius: 14
                color: clearHover.hovered ? "#26FFFFFF" : "transparent"
                border.width: 1
                border.color: clearHover.hovered ? "#4AFFFFFF" : "transparent"
            }
            Glyph {
                anchors.centerIn: parent
                name: "x"
                size: 12
                stroke: 2.0
                color: clearHover.hovered ? "#FFFFFF" : Theme.inkSoft
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: rowItem.cleared()
            }
        }

        GlassPanel {
            id: chip
            anchors.right: clearBtn.visible ? clearBtn.left : parent.right
            anchors.rightMargin: clearBtn.visible ? 8 : 0
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(58, keyTxt.implicitWidth + 26)
            height: 32
            radius: 10
            blur: Theme.frost
            backdrop: rowItem.backdrop
            liquid: true
            sweep: false
            highlight: rowHover.hovered
            fillTop: rowHover.hovered ? "#2EFFFFFF" : "#1AFFFFFF"
            fillBottom: rowHover.hovered ? "#16FFFFFF" : "#08FFFFFF"
            borderColor: rowHover.hovered ? "#6AFFFFFF" : "#30FFFFFF"
            Behavior on borderColor { ColorAnimation { duration: 120 } }

            Text {
                id: keyTxt
                anchors.centerIn: parent
                text: rowItem.keyText
                color: rowItem.keyText === "None" ? Theme.inkDim : Theme.ink
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: Theme.wSemiBold
                font.features: ({ "tnum": 1 })
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: rowItem.activated()
            }
        }
    }

    component MacroKeys: Column {
        id: mk
        property string mid: ""
        property bool activation: true
        property Item backdrop: null

        width: 100
        spacing: 0

        KeyRow {
            width: mk.width
            backdrop: mk.backdrop
            label: "Toggle key"
            keyText: {
                root.macroSettings
                return String(root.value(mk.mid, "toggleKey", "") || "None")
            }
            onActivated: root.keyCaptureRequested(mk.mid, "toggleKey")
            onCleared: root.macroFieldChanged(mk.mid, "toggleKey", "")
        }
        KeyRow {
            width: mk.width
            visible: mk.activation
            height: mk.activation ? 46 : 0
            backdrop: mk.backdrop
            label: "Activation key"
            keyText: {
                root.macroSettings
                return String(root.value(mk.mid, "activationKey", "") || "None")
            }
            onActivated: root.keyCaptureRequested(mk.mid, "activationKey")
            onCleared: root.macroFieldChanged(mk.mid, "activationKey", "")
        }
    }

    component Segment: Item {
        id: seg
        property var options: []
        property string current: ""
        property Item backdrop: null
        signal chosen(string id)

        width: 100
        height: 38

        GlassPanel {
            anchors.fill: parent
            radius: 13
            blur: Theme.frost
            backdrop: seg.backdrop
            fillTop: "#10FFFFFF"
            fillBottom: "#06FFFFFF"
            borderColor: "#1FFFFFFF"
            liquid: true
            sweep: false
            highlight: false
        }

        Row {
            id: segRow
            x: 3
            y: 3
            spacing: 3

            Repeater {
                model: seg.options
                delegate: Item {
                    id: segOpt
                    readonly property bool active: modelData.id === seg.current
                    width: (seg.width - 6 - segRow.spacing * Math.max(0, seg.options.length - 1)) / Math.max(1, seg.options.length)
                    height: 32

                    HoverHandler { id: segHover; cursorShape: Qt.PointingHandCursor }

                    Rectangle {
                        anchors.fill: parent
                        radius: 10
                        antialiasing: true
                        opacity: segOpt.active ? 1.0 : 0.0
                        color: "#2E2E2E"
                        border.width: 1
                        border.color: "#52FFFFFF"
                        Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    }
                    Rectangle {
                        anchors.fill: parent
                        radius: 10
                        color: "#FFFFFF"
                        opacity: !segOpt.active && segHover.hovered ? 0.05 : 0.0
                        Behavior on opacity { NumberAnimation { duration: 120 } }
                    }
                    Text {
                        anchors.centerIn: parent
                        text: modelData.label
                        color: segOpt.active ? "#FFFFFF" : (segHover.hovered ? Theme.inkSoft : Theme.inkMuted)
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: segOpt.active ? Theme.wSemiBold : Theme.wMedium
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (!segOpt.active) seg.chosen(modelData.id)
                    }
                }
            }
        }
    }

    component TimelineCard: Item {
        id: tl
        property var model: []
        property string heading: "Timeline"
        property string caption: ""
        property Item backdrop: null
        signal keyClicked(var entry, real ax, real ay)

        width: 100
        height: tlCol.implicitHeight + 26

        GlassPanel {
            anchors.fill: parent
            radius: 16
            blur: Theme.frost
            backdrop: tl.backdrop
            fillTop: "#14FFFFFF"
            fillBottom: "#07FFFFFF"
            borderColor: "#22FFFFFF"
            liquid: true
            sweep: false
            highlight: false
        }

        Column {
            id: tlCol
            x: 16
            y: 13
            width: tl.width - 32
            spacing: 11

            Item {
                width: parent.width
                height: 18

                Text {
                    x: 0
                    anchors.verticalCenter: parent.verticalCenter
                    text: tl.heading
                    color: Theme.inkDim
                    font.family: Theme.font
                    font.pixelSize: 12
                    font.weight: Theme.wMedium
                }
                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    visible: tl.caption !== ""
                    text: tl.caption
                    color: Theme.inkSoft
                    font.family: Theme.font
                    font.pixelSize: 12
                    font.weight: Theme.wMedium
                    font.features: ({ "tnum": 1 })
                }
            }

            Flow {
                width: parent.width
                spacing: 7

                Repeater {
                    model: tl.model
                    delegate: Item {
                        id: chipDelegate
                        readonly property bool isKey: modelData.kind === "key"
                        readonly property bool isHold: modelData.kind === "hold"
                        readonly property bool isSpam: modelData.kind === "spam"
                        readonly property bool isBind: isKey || isHold || isSpam
                        readonly property bool clickable: isBind && modelData.bindId !== undefined
                        width: chipRow.implicitWidth + (clickable ? 27 : 20)
                        height: 28

                        HoverHandler { id: chipHover; cursorShape: clickable ? Qt.PointingHandCursor : Qt.ArrowCursor }

                        Rectangle {
                            anchors.fill: parent
                            radius: 9
                            antialiasing: true
                            color: isKey ? (chipHover.hovered ? "#32FFFFFF" : "#26FFFFFF")
                                         : (isHold || isSpam ? (chipHover.hovered ? "#3CFFFFFF" : "#32FFFFFF")
                                                             : (chipHover.hovered ? "#14FFFFFF" : "#0AFFFFFF"))
                            border.width: 1
                            border.color: isKey ? (chipHover.hovered ? "#78FFFFFF" : "#5AFFFFFF")
                                          : (isHold || isSpam ? (chipHover.hovered ? "#90FFFFFF" : "#78FFFFFF")
                                                              : "#1FFFFFFF")
                            Behavior on color { ColorAnimation { duration: 110 } }
                            Behavior on border.color { ColorAnimation { duration: 110 } }
                        }

                        Row {
                            id: chipRow
                            anchors.centerIn: parent
                            spacing: 5

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.text
                                color: chipDelegate.isBind ? Theme.ink : Theme.inkDim
                                font.family: Theme.font
                                font.pixelSize: 12
                                font.weight: chipDelegate.isBind ? Theme.wSemiBold : Theme.wRegular
                                font.features: ({ "tnum": 1 })
                            }
                            Glyph {
                                visible: chipDelegate.clickable
                                anchors.verticalCenter: parent.verticalCenter
                                name: "chevron-down"
                                size: 11
                                stroke: 2.0
                                color: chipHover.hovered ? Theme.ink : Theme.inkMuted
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: chipDelegate.clickable
                            cursorShape: Qt.PointingHandCursor
                            onClicked: (mouse) => {
                                var p = mapToItem(null, mouse.x, mouse.y)
                                tl.keyClicked(modelData, p.x, p.y)
                            }
                        }
                    }
                }
            }
        }
    }

    component CheckRow: Item {
        id: check
        property string label: ""
        property bool checked: false
        signal toggled(bool value)

        width: 100
        height: 32

        HoverHandler { id: checkHover; cursorShape: Qt.PointingHandCursor }

        Rectangle {
            x: 0
            anchors.verticalCenter: parent.verticalCenter
            width: 20
            height: 20
            radius: 6
            antialiasing: true
            color: check.checked ? Theme.accent : "#10FFFFFF"
            border.width: 1
            border.color: check.checked ? "#80FFFFFF" : (checkHover.hovered ? "#4DFFFFFF" : "#2BFFFFFF")
            Behavior on color { ColorAnimation { duration: 140 } }
            Behavior on border.color { ColorAnimation { duration: 140 } }

            Glyph {
                anchors.centerIn: parent
                visible: check.checked
                name: "check"
                size: 14
                stroke: 2.4
                color: Theme.accentInk
            }
        }
        Text {
            x: 32
            anchors.verticalCenter: parent.verticalCenter
            text: check.label
            color: checkHover.hovered ? Theme.ink : Theme.inkSoft
            font.family: Theme.font
            font.pixelSize: 13
            font.weight: Theme.wMedium
            Behavior on color { ColorAnimation { duration: 120 } }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: check.toggled(!check.checked)
        }
    }

    component StyleChooser: Item {
        id: sc
        property string mid: ""
        property string selected: ""
        property string title: "Style"
        property Item backdrop: null

        width: 100
        height: 114

        Text {
            x: 0
            y: 0
            text: sc.title
            color: Theme.inkSoft
            font.family: Theme.font
            font.pixelSize: 13
            font.weight: Theme.wMedium
        }

        Row {
            id: styleRow
            y: 26
            width: sc.width
            height: 86
            spacing: 8

            Repeater {
                model: root.styleIds
                delegate: Item {
                    id: styleBox
                    readonly property bool active: sc.selected === modelData
                    readonly property string boundKey: {
                        root.macroSettings
                        root.keybinds
                        return root.resolvedName(modelData, root.slotOf(sc.mid, modelData))
                    }
                    width: (styleRow.width - styleRow.spacing * 2) / 3
                    height: styleRow.height

                    HoverHandler { id: styleHover; cursorShape: Qt.PointingHandCursor }

                    GlassPanel {
                        anchors.fill: parent
                        radius: 14
                        blur: Theme.frost
                        backdrop: sc.backdrop
                        liquid: true
                        sweep: false
                        highlight: false
                        fillTop: styleBox.active ? "#24FFFFFF" : "#10FFFFFF"
                        fillBottom: styleBox.active ? "#12FFFFFF" : "#07FFFFFF"
                        borderColor: styleBox.active ? "#78FFFFFF" : (styleHover.hovered ? "#3AFFFFFF" : "#1FFFFFFF")
                        Behavior on fillTop { ColorAnimation { duration: 140 } }
                        Behavior on fillBottom { ColorAnimation { duration: 140 } }
                        Behavior on borderColor { ColorAnimation { duration: 140 } }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 12
                        text: root.styleLabels[modelData] || modelData
                        color: styleBox.active ? Theme.ink : Theme.inkSoft
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: styleBox.active ? Theme.wSemiBold : Theme.wMedium
                    }

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 42
                        width: Math.max(38, styleKey.implicitWidth + 16)
                        height: 24
                        radius: 7
                        antialiasing: true
                        color: styleBox.active ? "#30FFFFFF" : "#14FFFFFF"
                        border.width: 1
                        border.color: styleBox.active ? "#60FFFFFF" : "#26FFFFFF"
                        Text {
                            id: styleKey
                            anchors.centerIn: parent
                            text: styleBox.boundKey
                            color: Theme.ink
                            font.family: Theme.font
                            font.pixelSize: 11
                            font.weight: Theme.wSemiBold
                            font.features: ({ "tnum": 1 })
                        }
                    }

                    Glyph {
                        visible: styleBox.active
                        anchors.right: parent.right
                        anchors.rightMargin: 9
                        y: 9
                        name: "check"
                        size: 12
                        stroke: 2.1
                        color: Theme.accent
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.macroStyleChosen(sc.mid, modelData)
                    }
                }
            }
        }
    }

    component InfoBox: Item {
        id: info
        property string text: ""
        width: 100
        height: infoRow.implicitHeight + 24

        GlassPanel {
            anchors.fill: parent
            radius: 14
            blur: Theme.frost
            backdrop: root.backdrop
            fillTop: "#17FFFFFF"
            fillBottom: "#0AFFFFFF"
            borderColor: "#34FFFFFF"
            liquid: false
            sweep: false
            highlight: false
        }
        Row {
            id: infoRow
            x: 14
            y: 12
            width: parent.width - 28
            spacing: 10
            Glyph {
                name: "info"
                size: 16
                stroke: 1.8
                color: Theme.inkSoft
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                width: parent.width - 26
                text: info.text
                color: Theme.inkSoft
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: Theme.wRegular
                wrapMode: Text.WordWrap
                lineHeight: 1.2
            }
        }
    }

    component ResetFooter: Item {
        id: foot
        signal resetClicked()
        width: 100
        height: 30

        Item {
            x: 0
            anchors.verticalCenter: parent.verticalCenter
            width: resetText.implicitWidth
            height: 26
            HoverHandler { id: resetHover; cursorShape: Qt.PointingHandCursor }
            Text {
                id: resetText
                anchors.verticalCenter: parent.verticalCenter
                text: "Reset to defaults"
                color: resetHover.hovered ? Theme.ink : Theme.inkMuted
                font.family: Theme.font
                font.pixelSize: 13
                font.weight: Theme.wMedium
                Behavior on color { ColorAnimation { duration: 120 } }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: foot.resetClicked()
            }
        }
        Text {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: "Values apply live"
            color: Theme.inkFaint
            font.family: Theme.font
            font.pixelSize: 12
            font.weight: Theme.wRegular
        }
    }

    // ————————————————————————— Scrim —————————————————————————
    Rectangle {
        anchors.fill: parent
        color: "#050505"
        opacity: (root.open && Theme.frost > 0.001) ? 0.58 : 0.0
        visible: opacity > 0.001
        Behavior on opacity { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
    }
    MouseArea {
        id: scrimClick
        x: 0
        y: 0
        width: sheet.x > 0 ? sheet.x : 0
        height: root.height
        enabled: root.open && !slotPicker.opened
        onClicked: root.closeRequested()
    }

    GlassPanel {
        id: sheet
        width: Math.min(676, root.width - 48)
        height: root.height - 28
        y: 14
        x: root.open ? root.width - width - 14 : root.width + 24
        radius: 24
        blur: Theme.frost
        backdrop: root.backdrop
        shadow: true
        fillTop: root.open ? "#F01B1B1B" : "#CC1B1B1B"
        fillBottom: root.open ? "#F0111111" : "#CC111111"
        borderColor: "#2BFFFFFF"
        Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        opacity: root.open ? 1.0 : 0.0
        visible: opacity > 0.001 || x < root.width
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

        enabled: root.open

        // Block every click and wheel inside the sheet so blank areas never reach the scrim.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            hoverEnabled: true
            z: 0
            onPressed: (mouse) => { mouse.accepted = true }
            onWheel: (wheel) => { wheel.accepted = true }
        }

        Column {
            z: 1
            x: 28
            y: 24
            width: sheet.width - 56
            spacing: 0

            // ——— Header ———
            Item {
                width: parent.width
                height: 54

                Item {
                    id: backButton
                    x: 0
                    anchors.verticalCenter: parent.verticalCenter
                    width: 36
                    height: 36
                    HoverHandler { id: backHover; cursorShape: Qt.PointingHandCursor }
                    Rectangle {
                        anchors.fill: parent
                        radius: 18
                        color: backHover.hovered ? "#1FFFFFFF" : "#10FFFFFF"
                        border.width: 1
                        border.color: "#22FFFFFF"
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }
                    Glyph {
                        anchors.centerIn: parent
                        name: "arrow-left"
                        size: 18
                        stroke: 1.8
                        color: Theme.inkSoft
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.closeRequested()
                    }
                }

                Column {
                    x: 50
                    width: parent.width - 50 - 96
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3
                    Text {
                        text: "Tune  ·  " + (root.tabId !== "" ? Data.tabLabel(root.tabId) : "Macro")
                        color: Theme.inkDim
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Theme.wMedium
                    }
                    Text {
                        width: parent.width
                        text: { root.macroSettings; root.comboId; return root.headerTitle() }
                        color: Theme.ink
                        font.family: Theme.font
                        font.pixelSize: 19
                        font.weight: Theme.wSemiBold
                        font.letterSpacing: -0.2
                        elide: Text.ElideRight
                    }
                }

                ToggleSwitch {
                    id: tuneSwitch
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !root.isComboEditor || root.combos().length > 0
                    checked: root.checked
                    onToggled: (value) => root.toggledRequested(value)
                }
            }

            Item { width: 1; height: 14 }

            // ——— Scrollable body ———
            Item {
                width: parent.width
                height: sheet.height - 24 - 54 - 14 - 22

                Flickable {
                    id: bodyFlick
                    anchors.fill: parent
                    contentWidth: width
                    contentHeight: bodyCol.height + 20
                    boundsBehavior: Flickable.StopAtBounds
                    interactive: contentHeight > height
                    clip: true
                    pixelAligned: false

                    Column {
                        id: bodyCol
                        width: bodyFlick.width
                        spacing: 0

                        // ═══════════════════════════════════════════════════
                        // DRAG EDIT
                        // ═══════════════════════════════════════════════════
                        Column {
                            visible: root.rowId === "dragEdit"
                            width: parent.width
                            spacing: 0

                            MacroKeys { width: parent.width; mid: "dragEdit"; activation: true; backdrop: root.backdrop }
                            Item { width: 1; height: 8 }

                            TimelineCard {
                                width: parent.width
                                backdrop: root.backdrop
                                heading: "Timeline"
                                model: { root.macroSettings; root.keybinds; return root.dragTimeline() }
                                onKeyClicked: (entry, ax, ay) => root.handleTimelineKey(entry, ax, ay)
                            }
                            Item { width: 1; height: 12 }

                            TuneSlider {
                                width: parent.width
                                label: "Delay"
                                value: { root.macroSettings; return root.ms("dragEdit", "delayMs", 15) }
                                from: 0
                                to: 100
                                step: 1
                                unit: "ms"
                                onEdited: (v) => root.macroFieldChanged("dragEdit", "delayMs", root.clampMs(v))
                            }
                            Item { width: 1; height: 10 }

                            CheckRow {
                                width: parent.width
                                label: "Edit styles"
                                checked: { root.macroSettings; return root.value("dragEdit", "stylesEnabled", false) === true }
                                onToggled: (v) => root.macroFieldChanged("dragEdit", "stylesEnabled", v)
                            }

                            Column {
                                width: parent.width
                                visible: { root.macroSettings; return root.value("dragEdit", "stylesEnabled", false) === true }
                                spacing: 10

                                Item { width: 1; height: 4 }
                                StyleChooser {
                                    width: parent.width
                                    mid: "dragEdit"
                                    title: "Edit style  ·  choose one"
                                    selected: { root.macroSettings; return String(root.value("dragEdit", "styleChoice", "") || "") }
                                    backdrop: root.backdrop
                                }
                                Text {
                                    text: "Style timing"
                                    color: Theme.inkSoft
                                    font.family: Theme.font
                                    font.pixelSize: 13
                                    font.weight: Theme.wMedium
                                }
                                Segment {
                                    width: parent.width
                                    backdrop: root.backdrop
                                    options: [
                                        { id: "before", label: "Before edit" },
                                        { id: "after", label: "After edit" }
                                    ]
                                    current: { root.macroSettings; return root.value("dragEdit", "styleWhen", "before") === "after" ? "after" : "before" }
                                    onChosen: (id) => root.macroFieldChanged("dragEdit", "styleWhen", id)
                                }
                                TuneSlider {
                                    width: parent.width
                                    label: "Style delay"
                                    value: { root.macroSettings; return root.ms("dragEdit", "styleDelayMs", 30) }
                                    from: 0
                                    to: 100
                                    step: 1
                                    unit: "ms"
                                    onEdited: (v) => root.macroFieldChanged("dragEdit", "styleDelayMs", root.clampMs(v))
                                }
                            }
                            Item { width: 1; height: 14 }
                            ResetFooter { width: parent.width; onResetClicked: root.resetRequested("dragEdit") }
                        }

                        // ═══════════════════════════════════════════════════
                        // SINGLE EDIT
                        // ═══════════════════════════════════════════════════
                        Column {
                            visible: root.rowId === "singleEdit"
                            width: parent.width
                            spacing: 0

                            MacroKeys { width: parent.width; mid: "singleEdit"; activation: true; backdrop: root.backdrop }
                            Item { width: 1; height: 8 }
                            TimelineCard {
                                width: parent.width
                                backdrop: root.backdrop
                                heading: "Timeline"
                                caption: "Once per press"
                                model: { root.macroSettings; root.keybinds; return root.singleTimeline() }
                                onKeyClicked: (entry, ax, ay) => root.handleTimelineKey(entry, ax, ay)
                            }
                            Item { width: 1; height: 12 }
                            TuneSlider {
                                width: parent.width
                                label: "Delay"
                                value: { root.macroSettings; return root.ms("singleEdit", "delayMs", 18) }
                                from: 0
                                to: 100
                                step: 1
                                unit: "ms"
                                onEdited: (v) => root.macroFieldChanged("singleEdit", "delayMs", root.clampMs(v))
                            }
                            Item { width: 1; height: 14 }
                            ResetFooter { width: parent.width; onResetClicked: root.resetRequested("singleEdit") }
                        }

                        // ═══════════════════════════════════════════════════
                        // RAPID EDIT
                        // ═══════════════════════════════════════════════════
                        Column {
                            visible: root.rowId === "doubleEdit"
                            width: parent.width
                            spacing: 0

                            MacroKeys { width: parent.width; mid: "doubleEdit"; activation: true; backdrop: root.backdrop }
                            Item { width: 1; height: 8 }
                            TimelineCard {
                                width: parent.width
                                backdrop: root.backdrop
                                heading: "Timeline"
                                caption: "While held"
                                model: { root.macroSettings; root.keybinds; return root.rapidTimeline() }
                                onKeyClicked: (entry, ax, ay) => root.handleTimelineKey(entry, ax, ay)
                            }
                            Item { width: 1; height: 12 }
                            TuneSlider {
                                width: parent.width
                                label: "Delay"
                                value: { root.macroSettings; return root.ms("doubleEdit", "delayMs", 24) }
                                from: 0
                                to: 100
                                step: 1
                                unit: "ms"
                                onEdited: (v) => root.macroFieldChanged("doubleEdit", "delayMs", root.clampMs(v))
                            }
                            TuneSlider {
                                width: parent.width
                                label: "Chain delay"
                                value: { root.macroSettings; return root.ms("doubleEdit", "chainDelayMs", 40) }
                                from: 0
                                to: 100
                                step: 1
                                unit: "ms"
                                onEdited: (v) => root.macroFieldChanged("doubleEdit", "chainDelayMs", root.clampMs(v))
                            }
                            Item { width: 1; height: 14 }
                            ResetFooter { width: parent.width; onResetClicked: root.resetRequested("doubleEdit") }
                        }

                        // ═══════════════════════════════════════════════════
                        // SIMPLE EDIT
                        // ═══════════════════════════════════════════════════
                        Column {
                            visible: root.rowId === "simpleEdit"
                            width: parent.width
                            spacing: 0

                            MacroKeys { width: parent.width; mid: "simpleEdit"; activation: true; backdrop: root.backdrop }
                            Item { width: 1; height: 8 }
                            TimelineCard {
                                width: parent.width
                                backdrop: root.backdrop
                                heading: "Timeline"
                                caption: "While held"
                                model: { root.macroSettings; root.keybinds; return root.simpleTimeline() }
                                onKeyClicked: (entry, ax, ay) => root.handleTimelineKey(entry, ax, ay)
                            }
                            Item { width: 1; height: 12 }
                            TuneSlider {
                                width: parent.width
                                label: "Delay"
                                value: { root.macroSettings; return root.ms("simpleEdit", "delayMs", 12) }
                                from: 0
                                to: 100
                                step: 1
                                unit: "ms"
                                onEdited: (v) => root.macroFieldChanged("simpleEdit", "delayMs", root.clampMs(v))
                            }
                            Item { width: 1; height: 14 }
                            ResetFooter { width: parent.width; onResetClicked: root.resetRequested("simpleEdit") }
                        }

                        // ═══════════════════════════════════════════════════
                        // INSTANT BUILD
                        // ═══════════════════════════════════════════════════
                        Column {
                            visible: root.rowId === "instantBuild"
                            width: parent.width
                            spacing: 0

                            MacroKeys { width: parent.width; mid: "instantBuild"; activation: false; backdrop: root.backdrop }
                            Item { width: 1; height: 8 }
                            TimelineCard {
                                width: parent.width
                                backdrop: root.backdrop
                                heading: "Timeline"
                                caption: "While toggled on"
                                model: { root.macroSettings; root.keybinds; return root.instantTimeline() }
                                onKeyClicked: (entry, ax, ay) => root.handleTimelineKey(entry, ax, ay)
                            }
                            Item {
                                width: parent.width
                                height: 10
                                visible: placeWarning.visible || placeEmpty.visible
                            }
                            InfoBox {
                                id: placeWarning
                                width: parent.width
                                visible: { root.keybinds; return Keybinds.isMouseOnly(root.keybinds || {}, "placeBuilding") === true }
                                text: "Please add a secondary place building keybind that isn't a mouse button."
                            }
                            InfoBox {
                                id: placeEmpty
                                width: parent.width
                                visible: {
                                    root.keybinds
                                    var kb = root.keybinds || {}
                                    return Keybinds.isMouseOnly(kb, "placeBuilding") !== true
                                            && String(Keybinds.keyboardKey(kb, "placeBuilding") || "") === ""
                                }
                                text: "Set a Place Building key in Fortnite keybinds."
                            }
                            Item { width: 1; height: 14 }
                            ResetFooter { width: parent.width; onResetClicked: root.resetRequested("instantBuild") }
                        }

                        // ═══════════════════════════════════════════════════
                        // PREFIRE
                        // ═══════════════════════════════════════════════════
                        Column {
                            visible: root.rowId === "prefire"
                            width: parent.width
                            spacing: 0

                            MacroKeys { width: parent.width; mid: "prefire"; activation: true; backdrop: root.backdrop }
                            Item { width: 1; height: 8 }
                            TimelineCard {
                                width: parent.width
                                backdrop: root.backdrop
                                heading: "Timeline"
                                caption: "Once per press"
                                model: { root.macroSettings; root.keybinds; return root.prefireTimeline() }
                                onKeyClicked: (entry, ax, ay) => root.handleTimelineKey(entry, ax, ay)
                            }
                            Item { width: 1; height: 12 }
                            TuneSlider {
                                width: parent.width
                                label: "Shoot to wall delay"
                                value: { root.macroSettings; return root.ms("prefire", "delayMs", 14) }
                                from: 0
                                to: 100
                                step: 1
                                unit: "ms"
                                onEdited: (v) => root.macroFieldChanged("prefire", "delayMs", root.clampMs(v))
                            }
                            Item { width: 1; height: 14 }
                            ResetFooter { width: parent.width; onResetClicked: root.resetRequested("prefire") }
                        }

                        // ═══════════════════════════════════════════════════
                        // WALL RETAKE
                        // ═══════════════════════════════════════════════════
                        Column {
                            visible: root.rowId === "wallRetake"
                            width: parent.width
                            spacing: 0

                            MacroKeys { width: parent.width; mid: "wallRetake"; activation: true; backdrop: root.backdrop }
                            Item { width: 1; height: 8 }
                            TimelineCard {
                                width: parent.width
                                backdrop: root.backdrop
                                heading: "Timeline"
                                caption: "Armed until release"
                                model: { root.macroSettings; root.keybinds; return root.wallRetakeTimeline() }
                                onKeyClicked: (entry, ax, ay) => root.handleTimelineKey(entry, ax, ay)
                            }
                            Item { width: 1; height: 10 }
                            Text {
                                width: parent.width
                                text: "Press activation to arm. Hold Shoot to hold Place Building. Release Shoot to press Wall and let go of Place Building."
                                color: Theme.inkMuted
                                font.family: Theme.font
                                font.pixelSize: 12
                                font.weight: Theme.wRegular
                                wrapMode: Text.WordWrap
                                lineHeight: 1.2
                            }
                            Item { width: 1; height: 14 }
                            ResetFooter { width: parent.width; onResetClicked: root.resetRequested("wallRetake") }
                        }

                        // ═══════════════════════════════════════════════════
                        // CLICK SPRINT
                        // ═══════════════════════════════════════════════════
                        Column {
                            visible: root.rowId === "clickSprint"
                            width: parent.width
                            spacing: 0

                            MacroKeys { width: parent.width; mid: "clickSprint"; activation: false; backdrop: root.backdrop }
                            Item { width: 1; height: 8 }
                            TimelineCard {
                                width: parent.width
                                backdrop: root.backdrop
                                heading: "Timeline"
                                caption: "Each Shoot press"
                                model: { root.macroSettings; root.keybinds; return root.clickSprintTimeline() }
                                onKeyClicked: (entry, ax, ay) => root.handleTimelineKey(entry, ax, ay)
                            }
                            Item { width: 1; height: 12 }
                            TuneSlider {
                                width: parent.width
                                label: "Sprint delay"
                                value: { root.macroSettings; return root.ms("clickSprint", "delayMs", 10) }
                                from: 0
                                to: 100
                                step: 1
                                unit: "ms"
                                onEdited: (v) => root.macroFieldChanged("clickSprint", "delayMs", root.clampMs(v))
                            }
                            Item { width: 1; height: 14 }
                            ResetFooter { width: parent.width; onResetClicked: root.resetRequested("clickSprint") }
                        }

                        // ═══════════════════════════════════════════════════
                        // ZENN MANTLE
                        // ═══════════════════════════════════════════════════
                        Column {
                            visible: root.rowId === "zennMantle"
                            width: parent.width
                            spacing: 0

                            Text {
                                text: "Mantle mode"
                                color: Theme.inkSoft
                                font.family: Theme.font
                                font.pixelSize: 13
                                font.weight: Theme.wMedium
                            }
                            Item { width: 1; height: 8 }
                            Segment {
                                width: parent.width
                                backdrop: root.backdrop
                                options: [
                                    { id: "stair", label: "Stair" },
                                    { id: "wallFloor", label: "Wall / Floor" }
                                ]
                                current: { root.macroSettings; return root.value("zennMantle", "mode", "stair") === "wallFloor" ? "wallFloor" : "stair" }
                                onChosen: (id) => root.macroFieldChanged("zennMantle", "mode", id)
                            }
                            Item { width: 1; height: 10 }
                            MacroKeys { width: parent.width; mid: "zennMantle"; activation: true; backdrop: root.backdrop }
                            Item { width: 1; height: 8 }

                            TimelineCard {
                                width: parent.width
                                backdrop: root.backdrop
                                visible: { root.macroSettings; return root.value("zennMantle", "mode", "stair") !== "wallFloor" }
                                heading: "Timeline · Stair"
                                model: { root.macroSettings; root.keybinds; return root.zennStairTimeline() }
                                onKeyClicked: (entry, ax, ay) => root.handleTimelineKey(entry, ax, ay)
                            }
                            TimelineCard {
                                width: parent.width
                                backdrop: root.backdrop
                                visible: { root.macroSettings; return root.value("zennMantle", "mode", "stair") === "wallFloor" }
                                heading: "Timeline 1 · Wall / Floor"
                                caption: "Parallel"
                                model: { root.macroSettings; root.keybinds; return root.zennWallFloorTimeline() }
                                onKeyClicked: (entry, ax, ay) => root.handleTimelineKey(entry, ax, ay)
                            }
                            Item {
                                width: 1
                                height: 8
                                visible: { root.macroSettings; return root.value("zennMantle", "mode", "stair") === "wallFloor" }
                            }
                            TimelineCard {
                                width: parent.width
                                backdrop: root.backdrop
                                visible: { root.macroSettings; return root.value("zennMantle", "mode", "stair") === "wallFloor" }
                                heading: "Timeline 2 · Spacebar"
                                caption: "Parallel"
                                model: { root.macroSettings; root.keybinds; return root.zennJumpTimeline() }
                                onKeyClicked: (entry, ax, ay) => root.handleTimelineKey(entry, ax, ay)
                            }
                            Item { width: 1; height: 12 }

                            TuneSlider {
                                width: parent.width
                                visible: { root.macroSettings; return root.value("zennMantle", "mode", "stair") === "wallFloor" }
                                label: "Wall / Floor delay"
                                value: { root.macroSettings; return root.ms("zennMantle", "floorDelayMs", 20) }
                                from: 0
                                to: 100
                                step: 1
                                unit: "ms"
                                onEdited: (v) => root.macroFieldChanged("zennMantle", "floorDelayMs", root.clampMs(v))
                            }
                            TuneSlider {
                                width: parent.width
                                label: "Spacebar delay"
                                value: { root.macroSettings; return root.ms("zennMantle", "spaceDelayMs", 16) }
                                from: 0
                                to: 100
                                step: 1
                                unit: "ms"
                                onEdited: (v) => root.macroFieldChanged("zennMantle", "spaceDelayMs", root.clampMs(v))
                            }
                            Item { width: 1; height: 14 }
                            ResetFooter { width: parent.width; onResetClicked: root.resetRequested("zennMantle") }
                        }

                        // ═══════════════════════════════════════════════════
                        // CROUCH PEEK
                        // ═══════════════════════════════════════════════════
                        Column {
                            visible: root.rowId === "crouchPeek"
                            width: parent.width
                            spacing: 0

                            MacroKeys { width: parent.width; mid: "crouchPeek"; activation: false; backdrop: root.backdrop }
                            Item { width: 1; height: 8 }
                            TimelineCard {
                                width: parent.width
                                backdrop: root.backdrop
                                heading: "Timeline"
                                caption: "Before each shot"
                                model: { root.macroSettings; root.keybinds; return root.crouchPeekTimeline() }
                                onKeyClicked: (entry, ax, ay) => root.handleTimelineKey(entry, ax, ay)
                            }
                            Item { width: 1; height: 12 }
                            TuneSlider {
                                width: parent.width
                                label: "Crouch to click"
                                value: { root.macroSettings; return root.ms("crouchPeek", "delayMs", 10) }
                                from: 0
                                to: 100
                                step: 1
                                unit: "ms"
                                onEdited: (v) => root.macroFieldChanged("crouchPeek", "delayMs", root.clampMs(v))
                            }
                            Item { width: 1; height: 14 }
                            ResetFooter { width: parent.width; onResetClicked: root.resetRequested("crouchPeek") }
                        }

                        // ═══════════════════════════════════════════════════
                        // ANTI AIM
                        // ═══════════════════════════════════════════════════
                        Column {
                            visible: root.rowId === "antiAim"
                            width: parent.width
                            spacing: 0

                            MacroKeys { width: parent.width; mid: "antiAim"; activation: true; backdrop: root.backdrop }
                            Item { width: 1; height: 8 }
                            TimelineCard {
                                width: parent.width
                                backdrop: root.backdrop
                                heading: "Timeline"
                                caption: "Activation toggles on / off"
                                model: { root.macroSettings; root.keybinds; return root.antiAimTimeline() }
                                onKeyClicked: (entry, ax, ay) => root.handleTimelineKey(entry, ax, ay)
                            }
                            Item { width: 1; height: 12 }
                            TuneSlider {
                                width: parent.width
                                label: "Crouch delay"
                                value: { root.macroSettings; return root.ms("antiAim", "delayMs", 20) }
                                from: 0
                                to: 100
                                step: 1
                                unit: "ms"
                                onEdited: (v) => root.macroFieldChanged("antiAim", "delayMs", root.clampMs(v))
                            }
                            Item { width: 1; height: 14 }
                            ResetFooter { width: parent.width; onResetClicked: root.resetRequested("antiAim") }
                        }

                        // ═══════════════════════════════════════════════════
                        // WEAPON PULLOUT
                        // ═══════════════════════════════════════════════════
                        Column {
                            visible: root.rowId === "weaponPullout"
                            width: parent.width
                            spacing: 0

                            MacroKeys { width: parent.width; mid: "weaponPullout"; activation: false; backdrop: root.backdrop }
                            Item { width: 1; height: 8 }
                            TimelineCard {
                                width: parent.width
                                backdrop: root.backdrop
                                heading: "Timeline"
                                model: { root.macroSettings; root.keybinds; return root.weaponTimeline() }
                                onKeyClicked: (entry, ax, ay) => root.handleTimelineKey(entry, ax, ay)
                            }
                            Item { width: 1; height: 12 }
                            StyleChooser {
                                width: parent.width
                                mid: "weaponPullout"
                                title: "Pullout style  ·  choose one"
                                selected: { root.macroSettings; return String(root.value("weaponPullout", "styleChoice", "") || "") }
                                backdrop: root.backdrop
                            }
                            Item { width: 1; height: 8 }
                            Text {
                                text: "Pullout timing"
                                color: Theme.inkSoft
                                font.family: Theme.font
                                font.pixelSize: 13
                                font.weight: Theme.wMedium
                            }
                            Item { width: 1; height: 8 }
                            Segment {
                                width: parent.width
                                backdrop: root.backdrop
                                options: [
                                    { id: "before", label: "Before edit" },
                                    { id: "after", label: "After edit" }
                                ]
                                current: { root.macroSettings; return root.value("weaponPullout", "styleWhen", "before") === "after" ? "after" : "before" }
                                onChosen: (id) => root.macroFieldChanged("weaponPullout", "styleWhen", id)
                            }
                            Item { width: 1; height: 12 }
                            TuneSlider {
                                width: parent.width
                                label: "Style delay"
                                value: { root.macroSettings; return root.ms("weaponPullout", "delayMs", 22) }
                                from: 0
                                to: 100
                                step: 1
                                unit: "ms"
                                onEdited: (v) => root.macroFieldChanged("weaponPullout", "delayMs", root.clampMs(v))
                            }
                            Item { width: 1; height: 14 }
                            ResetFooter { width: parent.width; onResetClicked: root.resetRequested("weaponPullout") }
                        }

                        // ═══════════════════════════════════════════════════
                        // FAST HEAL
                        // ═══════════════════════════════════════════════════
                        Column {
                            visible: root.rowId === "fastHeal"
                            width: parent.width
                            spacing: 0

                            MacroKeys { width: parent.width; mid: "fastHeal"; activation: true; backdrop: root.backdrop }
                            Item { width: 1; height: 8 }
                            TimelineCard {
                                width: parent.width
                                backdrop: root.backdrop
                                heading: "Timeline"
                                caption: "Once per press"
                                model: { root.macroSettings; root.keybinds; return root.fastHealTimeline() }
                                onKeyClicked: (entry, ax, ay) => root.handleTimelineKey(entry, ax, ay)
                            }
                            Item { width: 1; height: 12 }
                            TuneSlider {
                                width: parent.width
                                label: "Delay"
                                value: { root.macroSettings; return root.ms("fastHeal", "delayMs", 15) }
                                from: 0
                                to: 100
                                step: 1
                                unit: "ms"
                                onEdited: (v) => root.macroFieldChanged("fastHeal", "delayMs", root.clampMs(v))
                            }
                            Item { width: 1; height: 14 }
                            ResetFooter { width: parent.width; onResetClicked: root.resetRequested("fastHeal") }
                        }

                        // ═══════════════════════════════════════════════════
                        // PICKUP
                        // ═══════════════════════════════════════════════════
                        Column {
                            visible: root.rowId === "pickup"
                            width: parent.width
                            spacing: 0

                            MacroKeys { width: parent.width; mid: "pickup"; activation: true; backdrop: root.backdrop }
                            Item { width: 1; height: 8 }
                            TimelineCard {
                                width: parent.width
                                backdrop: root.backdrop
                                heading: "Timeline"
                                model: { root.macroSettings; root.keybinds; return root.pickupTimeline() }
                                onKeyClicked: (entry, ax, ay) => root.handleTimelineKey(entry, ax, ay)
                            }
                            Item { width: 1; height: 12 }
                            Text {
                                text: "Mode"
                                color: Theme.inkSoft
                                font.family: Theme.font
                                font.pixelSize: 13
                                font.weight: Theme.wMedium
                            }
                            Item { width: 1; height: 8 }
                            Segment {
                                width: parent.width
                                backdrop: root.backdrop
                                options: [
                                    { id: "hold", label: "Hold activation" },
                                    { id: "toggle", label: "Toggle on press" }
                                ]
                                current: { root.macroSettings; return root.value("pickup", "mode", "hold") === "toggle" ? "toggle" : "hold" }
                                onChosen: (id) => root.macroFieldChanged("pickup", "mode", id)
                            }
                            Item { width: 1; height: 12 }
                            TuneSlider {
                                width: parent.width
                                label: "Delay"
                                value: { root.macroSettings; return root.ms("pickup", "delayMs", 20) }
                                from: 0
                                to: 100
                                step: 1
                                unit: "ms"
                                onEdited: (v) => root.macroFieldChanged("pickup", "delayMs", root.clampMs(v))
                            }
                            Item { width: 1; height: 14 }
                            ResetFooter { width: parent.width; onResetClicked: root.resetRequested("pickup") }
                        }

                        // ═══════════════════════════════════════════════════
                        // OWN COMBO
                        // ═══════════════════════════════════════════════════
                        Column {
                            visible: root.isComboEditor
                            width: parent.width
                            spacing: 0

                            Flickable {
                                width: parent.width
                                height: 34
                                contentWidth: comboTabRow.implicitWidth
                                contentHeight: height
                                interactive: contentWidth > width
                                boundsBehavior: Flickable.StopAtBounds
                                clip: true
                                flickableDirection: Flickable.HorizontalFlick

                                Row {
                                    id: comboTabRow
                                    height: parent.height
                                    spacing: 6

                                    Repeater {
                                        model: { root.macroSettings; root.comboId; return root.combos().length }
                                        delegate: Item {
                                            id: comboTag
                                            readonly property var comboData: root.comboAt(index)
                                            readonly property bool active: String(comboData.id) === root.selectedComboId()
                                            width: comboTagText.implicitWidth + 26
                                            height: 30

                                            HoverHandler { id: comboTagHover; cursorShape: Qt.PointingHandCursor }

                                            Rectangle {
                                                anchors.fill: parent
                                                radius: 10
                                                antialiasing: true
                                                color: comboTag.active ? "#26FFFFFF" : (comboTagHover.hovered ? "#16FFFFFF" : "#0AFFFFFF")
                                                border.width: 1
                                                border.color: comboTag.active ? "#5AFFFFFF" : (comboTagHover.hovered ? "#35FFFFFF" : "#1FFFFFFF")
                                                Behavior on color { ColorAnimation { duration: 110 } }
                                            }
                                            Text {
                                                id: comboTagText
                                                anchors.centerIn: parent
                                                text: String(comboTag.comboData.name || "Combo")
                                                color: comboTag.active ? Theme.ink : Theme.inkSoft
                                                font.family: Theme.font
                                                font.pixelSize: 12
                                                font.weight: comboTag.active ? Theme.wSemiBold : Theme.wMedium
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: if (!comboTag.active) root.comboSelected(comboTag.comboData.id)
                                            }
                                        }
                                    }

                                    Item {
                                        id: addComboTab
                                        width: 34
                                        height: 30
                                        HoverHandler { id: addComboHover; cursorShape: Qt.PointingHandCursor }
                                        Rectangle {
                                            anchors.fill: parent
                                            radius: 10
                                            color: addComboHover.hovered ? "#20FFFFFF" : "#0EFFFFFF"
                                            border.width: 1
                                            border.color: addComboHover.hovered ? "#4DFFFFFF" : "#26FFFFFF"
                                        }
                                        Glyph {
                                            anchors.centerIn: parent
                                            name: "plus"
                                            size: 14
                                            stroke: 2.0
                                            color: addComboHover.hovered ? Theme.ink : Theme.inkSoft
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.comboAdded()
                                        }
                                    }
                                }
                            }

                            Item { width: 1; height: 12 }

                            // Empty state
                            Item {
                                width: parent.width
                                height: 150
                                visible: { root.macroSettings; return root.combos().length === 0 }

                                GlassPanel {
                                    anchors.fill: parent
                                    radius: 16
                                    blur: Theme.frost
                                    backdrop: root.backdrop
                                    fillTop: "#10FFFFFF"
                                    fillBottom: "#08FFFFFF"
                                    borderColor: "#22FFFFFF"
                                    liquid: true
                                    sweep: false
                                    highlight: false
                                }
                                Column {
                                    anchors.centerIn: parent
                                    spacing: 8
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: "No combos yet"
                                        color: Theme.ink
                                        font.family: Theme.font
                                        font.pixelSize: 15
                                        font.weight: Theme.wSemiBold
                                    }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: "Create a combo, record a key sequence, then tune its delays."
                                        color: Theme.inkMuted
                                        font.family: Theme.font
                                        font.pixelSize: 12
                                        font.weight: Theme.wRegular
                                    }
                                    Rectangle {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: 124
                                        height: 34
                                        radius: 10
                                        color: createComboHover.hovered ? "#26FFFFFF" : "#16FFFFFF"
                                        border.width: 1
                                        border.color: createComboHover.hovered ? "#58FFFFFF" : "#36FFFFFF"
                                        HoverHandler { id: createComboHover; cursorShape: Qt.PointingHandCursor }
                                        Text {
                                            anchors.centerIn: parent
                                            text: "Create combo"
                                            color: Theme.ink
                                            font.family: Theme.font
                                            font.pixelSize: 12
                                            font.weight: Theme.wSemiBold
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.comboAdded()
                                        }
                                    }
                                }
                            }

                            // Selected combo editor
                            Column {
                                width: parent.width
                                spacing: 0
                                visible: { root.macroSettings; root.comboId; return root.combos().length > 0 }

                                Text {
                                    text: "Name"
                                    color: Theme.inkSoft
                                    font.family: Theme.font
                                    font.pixelSize: 13
                                    font.weight: Theme.wMedium
                                }
                                Item { width: 1; height: 8 }
                                Rectangle {
                                    width: parent.width
                                    height: 38
                                    radius: 11
                                    color: "#0CFFFFFF"
                                    border.width: 1
                                    border.color: comboNameInput.activeFocus ? "#58FFFFFF" : "#28FFFFFF"
                                    Behavior on border.color { ColorAnimation { duration: 120 } }
                                    TextInput {
                                        id: comboNameInput
                                        property string editComboId: ""
                                        x: 12
                                        width: parent.width - 24
                                        anchors.verticalCenter: parent.verticalCenter
                                        color: Theme.ink
                                        selectionColor: "#55FFFFFF"
                                        selectedTextColor: "#111111"
                                        font.family: Theme.font
                                        font.pixelSize: 13
                                        font.weight: Theme.wMedium
                                        selectByMouse: true
                                        clip: true
                                        maximumLength: 28
                                        inputMethodHints: Qt.ImhNoPredictiveText
                                        function loadSelected() {
                                            var c = root.selectedCombo()
                                            editComboId = c ? String(c.id) : ""
                                            text = c ? String(c.name || "") : ""
                                        }
                                        function syncName() {
                                            if (activeFocus)
                                                return
                                            loadSelected()
                                        }
                                        function comboById(id) {
                                            var list = root.combos()
                                            for (var i = 0; i < list.length; i++) {
                                                if (String(list[i].id) === String(id))
                                                    return list[i]
                                            }
                                            return null
                                        }
                                        Component.onCompleted: syncName()
                                        onActiveFocusChanged: {
                                            if (activeFocus) {
                                                var c = root.selectedCombo()
                                                editComboId = c ? String(c.id) : ""
                                                if (c)
                                                    text = String(c.name || "")
                                            } else {
                                                syncName()
                                            }
                                        }
                                        onEditingFinished: {
                                            var c = comboById(editComboId !== "" ? editComboId : root.selectedComboId())
                                            if (!c) {
                                                editComboId = ""
                                                syncName()
                                                return
                                            }
                                            var t = text.trim()
                                            if (t === "") {
                                                text = String(c.name || "")
                                                editComboId = ""
                                                return
                                            }
                                            if (t !== String(c.name || ""))
                                                root.comboFieldChanged(c.id, "name", t)
                                            editComboId = ""
                                        }
                                        Connections {
                                            target: root
                                            function onComboIdChanged() {
                                                var c = root.selectedCombo()
                                                var cid = c ? String(c.id) : ""
                                                if (!comboNameInput.activeFocus || cid !== comboNameInput.editComboId)
                                                    comboNameInput.loadSelected()
                                            }
                                            function onMacroSettingsChanged() { comboNameInput.syncName() }
                                        }
                                    }
                                }
                                Item { width: 1; height: 8 }
                                Text {
                                    text: "Enter a name, press Enter to save."
                                    color: Theme.inkSoft
                                    font.family: Theme.font
                                    font.pixelSize: 12
                                    font.weight: Theme.wRegular
                                }
                                Item { width: 1; height: 8 }

                                KeyRow {
                                    width: parent.width
                                    backdrop: root.backdrop
                                    label: "Toggle key"
                                    keyText: { root.macroSettings; var c = root.selectedCombo(); return c ? String(c.toggleKey || "None") : "None" }
                                    onActivated: {
                                        var c = root.selectedCombo()
                                        if (c) root.comboKeyCaptureRequested(c.id, "toggleKey")
                                    }
                                    onCleared: {
                                        var c = root.selectedCombo()
                                        if (c) root.comboFieldChanged(c.id, "toggleKey", "")
                                    }
                                }
                                KeyRow {
                                    width: parent.width
                                    backdrop: root.backdrop
                                    label: "Activation key"
                                    keyText: { root.macroSettings; var c = root.selectedCombo(); return c ? String(c.activationKey || "None") : "None" }
                                    onActivated: {
                                        var c = root.selectedCombo()
                                        if (c) root.comboKeyCaptureRequested(c.id, "activationKey")
                                    }
                                    onCleared: {
                                        var c = root.selectedCombo()
                                        if (c) root.comboFieldChanged(c.id, "activationKey", "")
                                    }
                                }
                                Item { width: 1; height: 8 }

                                TimelineCard {
                                    width: parent.width
                                    backdrop: root.backdrop
                                    heading: "Timeline"
                                    caption: { root.macroSettings; var c = root.selectedCombo(); return root.comboStepCount(c) + (root.comboStepCount(c) === 1 ? " key" : " keys") }
                                    model: { root.macroSettings; root.comboId; return root.comboTimeline(root.selectedCombo()) }
                                }
                                Item { width: 1; height: 12 }

                                Item {
                                    width: parent.width
                                    height: 38
                                    HoverHandler { id: recordHover; cursorShape: Qt.PointingHandCursor }
                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 11
                                        antialiasing: true
                                        color: recordHover.hovered ? "#24FFFFFF" : "#16FFFFFF"
                                        border.width: 1
                                        border.color: recordHover.hovered ? "#5AFFFFFF" : "#36FFFFFF"
                                        Behavior on color { ColorAnimation { duration: 120 } }
                                        Row {
                                            anchors.centerIn: parent
                                            spacing: 8
                                            Glyph {
                                                name: "circle"
                                                size: 11
                                                stroke: 1.8
                                                color: Theme.ink
                                                anchors.verticalCenter: parent.verticalCenter
                                            }
                                            Text {
                                                id: recordTxt
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: { root.macroSettings; var c = root.selectedCombo(); return root.comboStepCount(c) > 0 ? "Re-record sequence" : "Record sequence" }
                                                color: Theme.ink
                                                font.family: Theme.font
                                                font.pixelSize: 12
                                                font.weight: Theme.wSemiBold
                                            }
                                        }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            var c = root.selectedCombo()
                                            if (c) root.comboRecordRequested(c.id)
                                        }
                                    }
                                }
                                Item { width: 1; height: 8 }
                                Text {
                                    width: parent.width
                                    text: "Press keys in order. Enter finishes. Backspace removes the last key."
                                    color: Theme.inkSoft
                                    font.family: Theme.font
                                    font.pixelSize: 12
                                    font.weight: Theme.wRegular
                                    wrapMode: Text.WordWrap
                                    lineHeight: 1.2
                                }
                                Item { width: 1; height: 14 }

                                Text {
                                    text: "Steps"
                                    color: Theme.inkSoft
                                    font.family: Theme.font
                                    font.pixelSize: 13
                                    font.weight: Theme.wMedium
                                }
                                Item { width: 1; height: 8 }

                                Text {
                                    width: parent.width
                                    visible: { root.macroSettings; var c = root.selectedCombo(); return root.comboStepCount(c) === 0 }
                                    text: "No keys recorded yet. Press Record sequence to capture a combo."
                                    color: Theme.inkMuted
                                    font.family: Theme.font
                                    font.pixelSize: 12
                                    font.weight: Theme.wRegular
                                    wrapMode: Text.WordWrap
                                    lineHeight: 1.2
                                }

                                Repeater {
                                    model: { root.macroSettings; root.comboId; return root.comboStepCount(root.selectedCombo()) }
                                    delegate: Item {
                                        id: stepCard
                                        readonly property var stepData: root.comboStepAt(index)
                                        width: parent.width
                                        height: stepCol.implicitHeight + 20

                                        Rectangle {
                                            anchors.fill: parent
                                            radius: 14
                                            antialiasing: true
                                            color: "#0BFFFFFF"
                                            border.width: 1
                                            border.color: "#1FFFFFFF"
                                        }

                                        Column {
                                            id: stepCol
                                            x: 14
                                            y: 10
                                            width: stepCard.width - 28
                                            spacing: 2

                                            Item {
                                                width: parent.width
                                                height: 30

                                                Text {
                                                    x: 0
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: (index + 1 < 10 ? "0" : "") + (index + 1)
                                                    color: Theme.inkFaint
                                                    font.family: Theme.font
                                                    font.pixelSize: 11
                                                    font.weight: Theme.wMedium
                                                    font.features: ({ "tnum": 1 })
                                                }

                                                Rectangle {
                                                    x: 34
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    width: Math.max(42, stepKeyText.implicitWidth + 20)
                                                    height: 26
                                                    radius: 8
                                                    color: "#22FFFFFF"
                                                    border.width: 1
                                                    border.color: "#4AFFFFFF"
                                                    Text {
                                                        id: stepKeyText
                                                        anchors.centerIn: parent
                                                        text: String(stepCard.stepData.key || "Key")
                                                        color: Theme.ink
                                                        font.family: Theme.font
                                                        font.pixelSize: 12
                                                        font.weight: Theme.wSemiBold
                                                    }
                                                }

                                                Item {
                                                    id: removeStep
                                                    anchors.right: parent.right
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    width: 28
                                                    height: 28
                                                    HoverHandler { id: removeHover; cursorShape: Qt.PointingHandCursor }
                                                    Rectangle {
                                                        anchors.fill: parent
                                                        radius: 8
                                                        color: removeHover.hovered ? "#20FFFFFF" : "transparent"
                                                        border.width: removeHover.hovered ? 1 : 0
                                                        border.color: "#3AFFFFFF"
                                                    }
                                                    Glyph {
                                                        anchors.centerIn: parent
                                                        name: "x"
                                                        size: 13
                                                        stroke: 2.0
                                                        color: removeHover.hovered ? Theme.ink : Theme.inkMuted
                                                    }
                                                    MouseArea {
                                                        anchors.fill: parent
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: root.removeComboStep(index)
                                                    }
                                                }
                                            }

                                            TuneSlider {
                                                width: parent.width
                                                label: "Delay before next key"
                                                value: root.clampMs(stepCard.stepData.delayMs)
                                                from: 0
                                                to: 100
                                                step: 1
                                                unit: "ms"
                                                onEdited: (v) => root.setComboStepDelay(index, v)
                                            }
                                        }
                                    }
                                }

                                Item { width: 1; height: 16 }

                                Item {
                                    width: parent.width
                                    height: 30
                                    HoverHandler { id: deleteHover; cursorShape: Qt.PointingHandCursor }
                                    Text {
                                        x: 0
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "Delete combo"
                                        color: deleteHover.hovered ? Theme.ink : Theme.inkMuted
                                        font.family: Theme.font
                                        font.pixelSize: 12
                                        font.weight: Theme.wMedium
                                        Behavior on color { ColorAnimation { duration: 120 } }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            var c = root.selectedCombo()
                                            if (c) root.comboDeleted(c.id)
                                        }
                                    }
                                }
                            }
                        }

                        Item { width: 1; height: 28 }
                    }
                }

                // Thin scroll indicator.
                Rectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: -20
                    y: bodyFlick.visibleArea.yPosition * bodyFlick.height
                    width: 4
                    height: Math.max(24, bodyFlick.visibleArea.heightRatio * bodyFlick.height)
                    radius: 2
                    color: "#22FFFFFF"
                    visible: bodyFlick.contentHeight > bodyFlick.height
                    opacity: bodyFlick.moving ? 1.0 : 0.55
                    Behavior on opacity { NumberAnimation { duration: 150 } }
                }
            }
        }
    }

    // ————————————————————————— Key slot chooser —————————————————————————
    Popup {
        id: slotPicker
        property string macroId: ""
        property string bindId: ""
        property string slotKey: ""
        property var options: []
        property int currentSlot: 0
        property real openX: 0
        property real openY: 0

        parent: root
        modal: false
        focus: true
        dim: false
        padding: 0
        width: 248
        height: 54 + Math.max(1, options.length) * 42 + 10
        x: openX
        y: openY
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        background: null

        enter: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: 140; easing.type: Easing.OutCubic }
                NumberAnimation { target: pickerContent; property: "scale"; from: 0.94; to: 1.0; duration: 170; easing.type: Easing.OutCubic }
            }
        }
        exit: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 1.0; to: 0.0; duration: 110; easing.type: Easing.InQuad }
                NumberAnimation { target: pickerContent; property: "scale"; from: 1.0; to: 0.96; duration: 110; easing.type: Easing.InQuad }
            }
        }

        contentItem: Item {
            id: pickerContent
            width: slotPicker.width
            height: slotPicker.height
            scale: 1.0

            GlassPanel {
                anchors.fill: parent
                radius: 16
                blur: Theme.frost
                backdrop: root.backdrop
                shadow: true
                fillTop: "#F51D1D1D"
                fillBottom: "#F5111111"
                borderColor: "#3CFFFFFF"
                liquid: true
                sweep: false
                highlight: true
            }

            Column {
                x: 8
                y: 8
                width: parent.width - 16
                spacing: 4

                Item {
                    width: parent.width
                    height: 22
                    Text {
                        x: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Choose key"
                        color: Theme.inkDim
                        font.family: Theme.font
                        font.pixelSize: 11
                        font.weight: Theme.wSemiBold
                        font.letterSpacing: 0.2
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.bindLabel(slotPicker.bindId)
                        color: Theme.inkFaint
                        font.family: Theme.font
                        font.pixelSize: 11
                        font.weight: Theme.wRegular
                        elide: Text.ElideRight
                        width: Math.min(implicitWidth, parent.width - 100)
                        horizontalAlignment: Text.AlignRight
                    }
                }

                Item {
                    width: parent.width
                    height: 42
                    visible: slotPicker.options.length === 0
                    Text {
                        x: 8
                        width: parent.width - 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: "No key set. Add one in Keybinds."
                        color: Theme.inkMuted
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Theme.wRegular
                    }
                }

                Repeater {
                    model: slotPicker.options
                    delegate: Item {
                        id: optRow
                        readonly property bool active: modelData.slot === slotPicker.currentSlot
                        width: pickerContent.width - 16
                        height: 38

                        HoverHandler { id: optHover; cursorShape: Qt.PointingHandCursor }

                        Rectangle {
                            anchors.fill: parent
                            radius: 10
                            antialiasing: true
                            color: optRow.active ? "#24FFFFFF" : (optHover.hovered ? "#14FFFFFF" : "transparent")
                            border.width: 1
                            border.color: optRow.active ? "#50FFFFFF" : (optHover.hovered ? "#2AFFFFFF" : "#00000000")
                            Behavior on color { ColorAnimation { duration: 110 } }
                            Behavior on border.color { ColorAnimation { duration: 110 } }
                        }

                        Row {
                            x: 10
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 9

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.max(34, optKey.implicitWidth + 16)
                                height: 24
                                radius: 7
                                antialiasing: true
                                color: optRow.active ? "#30FFFFFF" : "#14FFFFFF"
                                border.width: 1
                                border.color: optRow.active ? "#60FFFFFF" : "#26FFFFFF"
                                Text {
                                    id: optKey
                                    anchors.centerIn: parent
                                    text: modelData.key
                                    color: Theme.ink
                                    font.family: Theme.font
                                    font.pixelSize: 12
                                    font.weight: Theme.wSemiBold
                                    font.features: ({ "tnum": 1 })
                                }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: optRow.active ? "Current key" : "Use this key"
                                color: optRow.active ? Theme.ink : Theme.inkSoft
                                font.family: Theme.font
                                font.pixelSize: 12
                                font.weight: optRow.active ? Theme.wSemiBold : Theme.wMedium
                            }
                        }

                        Glyph {
                            visible: optRow.active
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            name: "check"
                            size: 13
                            stroke: 2.1
                            color: Theme.accent
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var m = slotPicker.macroId
                                var sk = slotPicker.slotKey
                                var sl = modelData.slot
                                slotPicker.close()
                                root.slotChosen(m, sk, sl)
                            }
                        }
                    }
                }
            }
        }
    }
}
