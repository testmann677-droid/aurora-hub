import QtQuick
import QtQuick.Controls
import AuroraHub
import "KeybindsData.js" as Keybinds

// Full-window key capture overlay. Shown when the user clicks a key slot or a
// macro key chip. Grabs the next key press, mouse button or wheel step.
// Emits captured("") when the user clears the key (Backspace / Delete),
// cancelled() on Escape or a left click outside the card.
//
// Records up to 32 keys in sequence mode and emits them when Enter is pressed.
// key/mouse presses in order. Enter finishes, Backspace removes the last key,
// Esc / a left click outside the card cancels, and sequenceRecorded(keys) is
// emitted with the ordered key names.
Item {
    id: root

    property bool active: false
    property string title: "Press a key"
    property string hint: "Press any key, mouse button or wheel step.  Left-click outside to cancel.  Backspace clears.  Esc cancels."
    property bool sequenceMode: false
    property var sequenceKeys: []

    signal captured(string key)
    signal sequenceRecorded(var keys)
    signal cancelled()

    anchors.fill: parent
    z: 200
    visible: opacity > 0.001
    opacity: active ? 1.0 : 0.0
    Behavior on opacity { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

    readonly property bool showChips: root.sequenceMode && root.sequenceKeys.length > 0

    function begin(text) {
        root.sequenceMode = false
        root.sequenceKeys = []
        if (text && text !== "")
            root.title = text
        root.hint = "Press any key, mouse button or wheel step. Left-click outside to cancel. Backspace clears. Esc cancels."
        root.active = true
        keyGrab.forceActiveFocus()
    }
    function beginSequence(text) {
        root.sequenceMode = true
        root.sequenceKeys = []
        if (text && text !== "")
            root.title = text
        root.hint = "Press keys in order (up to 32). Enter finishes. Backspace removes the last key. Esc cancels."
        root.active = true
        keyGrab.forceActiveFocus()
    }
    function appendSequenceKey(key) {
        if (!key || key === "")
            return
        if (root.sequenceKeys.length >= 32) {
            root.hint = "32 keys max. Enter finishes. Backspace removes the last key. Esc cancels."
            return
        }
        var next = root.sequenceKeys.slice()
        next.push(key)
        root.sequenceKeys = next
    }
    function finishSequence() {
        if (!root.sequenceMode || root.sequenceKeys.length === 0)
            return
        var keys = root.sequenceKeys.slice()
        root.active = false
        root.sequenceMode = false
        root.sequenceKeys = []
        root.sequenceRecorded(keys)
    }
    function finish(key) {
        if (key === "")
            return
        root.active = false
        root.sequenceMode = false
        root.sequenceKeys = []
        if (key === "ESC_CANCEL")
            root.cancelled()
        else if (key === "DELETE")
            root.captured("")
        else
            root.captured(key)
    }
    function cancel() {
        if (!root.active)
            return
        root.active = false
        root.sequenceMode = false
        root.sequenceKeys = []
        root.cancelled()
    }
    function insideCard(px, py) {
        return px >= card.x && px <= card.x + card.width
                && py >= card.y && py <= card.y + card.height
    }

    // Scrim: visual only. The grabber below handles clicks and wheel input.
    Rectangle {
        anchors.fill: parent
        color: "#050505"
        opacity: 0.62
    }

    // Mouse capture surface: side buttons, wheel and left click inside the card
    // bind a key. A left click outside the card cancels. Unknown buttons do nothing.
    MouseArea {
        anchors.fill: parent
        enabled: root.active
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
        onPressed: (mouse) => {
            if (!root.active)
                return
            var isLeft = mouse.button === Qt.LeftButton
            if (isLeft && !root.insideCard(mouse.x, mouse.y)) {
                root.cancel()
                return
            }
            var mapped = Keybinds.fromMouseButton(mouse.button)
            if (mapped !== "") {
                if (root.sequenceMode)
                    root.appendSequenceKey(mapped)
                else
                    root.finish(mapped)
            }
            // Unknown buttons are ignored.
        }
        onWheel: (wheel) => {
            if (!root.active)
                return
            if (wheel.angleDelta.y === 0)
                return
            var wheelKey = wheel.angleDelta.y > 0 ? "Wheel Up" : "Wheel Down"
            if (root.sequenceMode)
                root.appendSequenceKey(wheelKey)
            else
                root.finish(wheelKey)
        }
    }

    // Key grabber: one full-window item that owns keyboard focus.
    Item {
        id: keyGrab
        anchors.fill: parent
        focus: root.active
        enabled: root.active
        Keys.onPressed: (event) => {
            if (!root.active) {
                event.accepted = false
                return
            }
            if (root.sequenceMode) {
                event.accepted = true
                if (event.isAutoRepeat)
                    return
                if (event.key === Qt.Key_Escape) {
                    root.cancel()
                    return
                }
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    if (root.sequenceKeys.length > 0)
                        root.finishSequence()
                    return
                }
                if (event.key === Qt.Key_Backspace) {
                    if (root.sequenceKeys.length > 0) {
                        var next = root.sequenceKeys.slice(0, root.sequenceKeys.length - 1)
                        root.sequenceKeys = next
                    }
                    return
                }
                if (event.key === Qt.Key_Delete) {
                    root.appendSequenceKey("Delete")
                    return
                }
                var seqKey = Keybinds.fromKeyEvent(event)
                if (seqKey !== "" && seqKey !== "ESC_CANCEL" && seqKey !== "DELETE")
                    root.appendSequenceKey(seqKey)
                return
            }
            var mapped = Keybinds.fromKeyEvent(event)
            event.accepted = true
            if (mapped !== "")
                root.finish(mapped)
        }
    }

    GlassPanel {
        id: card
        width: 400
        height: root.sequenceMode
                ? Math.min(260, Math.max(122, cardCol.implicitHeight + 38))
                : 112
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        radius: 18
        blur: 0.7
        backdrop: null
        shadow: true
        fillTop: "#F21E1E1E"
        fillBottom: "#F2121212"
        borderColor: "#38FFFFFF"
        liquid: false
        sweep: false
        highlight: false

        Behavior on height { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

        Column {
            id: cardCol
            width: 330
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.title
                color: Theme.ink
                font.family: Theme.font
                font.pixelSize: 15
                font.weight: Theme.wSemiBold
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.hint
                color: Theme.inkMuted
                font.family: Theme.font
                font.pixelSize: 11
                font.weight: Theme.wRegular
                wrapMode: Text.WordWrap
                lineHeight: 1.15
            }
            Flickable {
                id: chipScroll
                visible: root.showChips && flow.implicitHeight > 0
                width: parent.width
                height: Math.min(110, flow.implicitHeight)
                contentWidth: width
                contentHeight: flow.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height

                Flow {
                    id: flow
                    width: parent.width
                    spacing: 5
                    topPadding: 2

                    Repeater {
                        model: root.sequenceKeys
                        delegate: Rectangle {
                            width: Math.max(34, chipTxt.implicitWidth + 16)
                            height: 24
                            radius: 7
                            antialiasing: true
                            color: "#1FFFFFFF"
                            border.width: 1
                            border.color: "#3AFFFFFF"
                            Text {
                                id: chipTxt
                                anchors.centerIn: parent
                                text: modelData
                                color: Theme.ink
                                font.family: Theme.font
                                font.pixelSize: 11
                                font.weight: Theme.wMedium
                                font.features: ({ "tnum": 1 })
                            }
                        }
                    }
                }
            }
        }
    }
}
