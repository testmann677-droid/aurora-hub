import QtQuick
import AuroraHub

// Compact inline slider for the settings sheet. Controlled: the parent owns `value`
// and receives `edited(newValue)` while the user drags.
Item {
    id: root

    property real value: 0.5
    property real from: 0
    property real to: 1
    property real step: 0.01
    property real shownValue: value
    readonly property real visualValue: shownValue
    signal edited(real value)

    Behavior on shownValue { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

    readonly property real fraction: Math.max(0.0, Math.min(1.0, (shownValue - from) / Math.max(0.0001, to - from)))

    implicitWidth: 96
    implicitHeight: 24
    width: implicitWidth
    height: implicitHeight

    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }

    Rectangle {
        x: 0
        y: parent.height / 2 - 2
        width: parent.width
        height: 4
        radius: 2
        antialiasing: true
        color: "#22FFFFFF"
    }
    Rectangle {
        x: 0
        y: parent.height / 2 - 2
        width: 6 + (root.width - 12) * root.fraction
        height: 4
        radius: 2
        antialiasing: true
        color: "#D8D8D8"
    }
    Rectangle {
        x: 6 + (root.width - 12) * root.fraction - width / 2
        y: parent.height / 2 - height / 2
        width: 14
        height: 14
        radius: 7
        antialiasing: true
        color: hover.hovered ? "#FFFFFF" : "#E6E6E6"
        border.width: 1
        border.color: "#40000000"
    }

    MouseArea {
        anchors.fill: parent
        anchors.margins: -8
        cursorShape: Qt.PointingHandCursor
        preventStealing: true

        function apply(mx) {
            // MouseArea starts 8 px outside the track; the track runs from 6 to width - 6.
            var x = mx - 8
            var f = Math.max(0.0, Math.min(1.0, (x - 6) / Math.max(1, root.width - 12)))
            var raw = root.from + f * (root.to - root.from)
            var snapped = Math.round(raw / root.step) * root.step
            snapped = Math.max(root.from, Math.min(root.to, snapped))
            if (snapped !== root.value)
                root.edited(snapped)
        }
        onPressed: (mouse) => apply(mouse.x)
        onPositionChanged: (mouse) => { if (pressed) apply(mouse.x) }
    }
}
