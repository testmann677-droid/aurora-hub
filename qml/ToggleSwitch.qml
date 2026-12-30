import QtQuick
import AuroraHub
import QtQuick.Effects

// Glossy pill switch. Controlled: the parent owns `checked` and updates it on `toggled`.
Item {
    id: root

    property bool checked: false
    property color accent: Theme.accent
    signal toggled(bool value)

    implicitWidth: 46
    implicitHeight: 26
    width: implicitWidth
    height: implicitHeight

    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }

    // ON glow — soft, offset, never a hard ring.
    Rectangle {
        id: glowSrc
        anchors.fill: parent
        anchors.margins: 1
        radius: height / 2
        color: root.accent
        opacity: root.checked ? 0.60 : 0.0
        visible: false
        layer.enabled: true
        Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
    }
    MultiEffect {
        anchors.fill: glowSrc
        source: glowSrc
        visible: root.checked
        blurEnabled: true
        blur: 0.85
        blurMax: 20
        autoPaddingEnabled: true
        saturation: 0.25
    }

    // OFF track.
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        antialiasing: true
        color: "#0FFFFFFF"
        border.width: 1
        border.color: hover.hovered ? "#33FFFFFF" : "#1FFFFFFF"
        Behavior on border.color { ColorAnimation { duration: 140 } }
    }

    // ON track.
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        antialiasing: true
        opacity: root.checked ? 1.0 : 0.0
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#F0E7FF" }
            GradientStop { position: 0.55; color: "#D5C4FB" }
            GradientStop { position: 1.0; color: "#B49BF3" }
        }
        border.width: 1
        border.color: "#80FFFFFF"
        Behavior on opacity { NumberAnimation { duration: 190; easing.type: Easing.OutCubic } }
    }
    Rectangle {
        x: 5
        y: 1.5
        width: parent.width - 10
        height: 1
        radius: 0.5
        color: "#66FFFFFF"
        opacity: root.checked ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 190 } }
    }

    // Knob.
    Rectangle {
        id: knob
        width: 20
        height: 20
        radius: 10
        y: 3
        x: root.checked ? root.width - width - 3 : 3
        color: root.checked ? "#FFFFFF" : (hover.hovered ? "#D2D0DD" : "#B4B2C1")
        border.width: 1
        border.color: root.checked ? "#00FFFFFF" : "#12FFFFFF"
        Behavior on x { SpringAnimation { spring: 3.2; damping: 0.42; mass: 0.6; epsilon: 0.5 } }
        Behavior on color { ColorAnimation { duration: 150 } }

        Rectangle {
            anchors.fill: parent
            anchors.margins: -0.5
            radius: width / 2
            color: "transparent"
            border.width: 1
            border.color: "#26000000"
        }
    }

    MouseArea {
        anchors.fill: parent
        anchors.margins: -4
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}
