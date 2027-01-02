import QtQuick
import AuroraHub

// Small frosted-glass feedback pill above the status line.
Item {
    id: root

    property string message: ""
    property bool shown: false
    property Item backdrop: null

    width: toastRow.implicitWidth + 42
    height: 40
    visible: opacity > 0.001

    function show(text) {
        root.message = text
        root.shown = true
        hideTimer.restart()
    }

    Timer {
        id: hideTimer
        interval: 1750
        onTriggered: root.shown = false
    }

    opacity: root.shown ? 1.0 : 0.0
    Behavior on opacity {
        NumberAnimation {
            duration: root.shown ? 120 : 90
            easing.type: Easing.OutQuad
        }
    }

    // Shared frosted glass shell; falls back to dark glass when no backdrop is set.
    GlassPanel {
        anchors.fill: parent
        radius: height / 2
        blur: root.backdrop !== null ? Theme.frost : 0.0
        backdrop: root.backdrop
        fillTop: root.backdrop !== null ? "#B81A1A1A" : "#E60B0B0B"
        fillBottom: root.backdrop !== null ? "#A60B0B0B" : "#E60B0B0B"
        borderColor: "#42FFFFFF"
        liquid: true
        sweep: false
        hoverSweep: false
        highlight: true
        shadow: true
    }

    Row {
        id: toastRow
        anchors.centerIn: parent
        spacing: 9
        z: 1

        Item {
            id: checkWrap
            width: 18
            height: 18
            Rectangle {
                anchors.fill: parent
                radius: 9
                color: Theme.alpha(Theme.accent, 0.18)
                border.width: 1
                border.color: Theme.alpha(Theme.accent, 0.55)
            }
            Glyph {
                anchors.centerIn: parent
                name: "check"
                size: 12
                stroke: 2.2
                color: Theme.accent
            }
        }
        Text {
            text: root.message
            color: Theme.ink
            font.family: Theme.font
            font.pixelSize: 13
            font.weight: Theme.wMedium
        }
    }
}
