import QtQuick
import AuroraHub

// Small glass feedback pill above the status line.
Item {
    id: root

    property string message: ""
    property bool shown: false

    width: toastRow.implicitWidth + 34
    height: 38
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
    Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
    Behavior on y { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

    Rectangle {
        anchors.fill: parent
        radius: 19
        antialiasing: true
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#2BFFFFFF" }
            GradientStop { position: 1.0; color: "#12FFFFFF" }
        }
        border.width: 1
        border.color: "#3AFFFFFF"
    }
    Row {
        id: toastRow
        anchors.centerIn: parent
        spacing: 8
        Item {
            width: 15
            height: 15
            Glyph {
                anchors.centerIn: parent
                name: "check"
                size: 15
                stroke: 2.0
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
