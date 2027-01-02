import QtQuick
import AuroraHub
import QtQuick.Effects

// Pill switch. Controlled: the parent owns `checked` and updates it on `toggled`.
// Silver ON track, quiet glass OFF track, plain knob. No hairline lines.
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

    // ON glow — soft bloom behind the track.
    Rectangle {
        id: glowSrc
        anchors.fill: parent
        anchors.margins: 1
        radius: height / 2
        color: root.accent
        opacity: root.checked ? 0.4 : 0.0
        visible: false
        layer.enabled: true
        Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
    }
    MultiEffect {
        anchors.fill: glowSrc
        source: glowSrc
        visible: root.checked || glowSrc.opacity > 0.001
        blurEnabled: true
        blur: 0.85
        blurMax: 20
        autoPaddingEnabled: true
        saturation: 0.25
    }

    // OFF track — quiet glass.
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        antialiasing: true
        color: "#0FFFFFFF"
        border.width: 1
        border.color: hover.hovered ? "#3AFFFFFF" : "#20FFFFFF"
        Behavior on border.color { ColorAnimation { duration: 120 } }
    }

    // ON track — neutral silver gradient (accent → accentSoft → accentDeep).
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        antialiasing: true
        opacity: root.checked ? 1.0 : 0.0
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.accent }
            GradientStop { position: 0.5; color: Theme.accentSoft }
            GradientStop { position: 1.0; color: Theme.accentDeep }
        }
        border.width: 1
        border.color: "#8CFFFFFF"
        Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
    }

    // Hover wash on the track.
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        antialiasing: true
        color: "#FFFFFF"
        opacity: hover.hovered ? 0.06 : 0.0
        Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
    }

    // Knob with a plain shadow.
    Item {
        id: knobWrap
        width: 20
        height: 20
        y: 3
        x: root.checked ? root.width - width - 3 : 3

        Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutQuad } }

        Rectangle {
            anchors.fill: parent
            anchors.topMargin: 1.5
            radius: width / 2
            color: "#000000"
            opacity: root.checked ? 0.34 : 0.22
        }
        Rectangle {
            id: knob
            anchors.fill: parent
            radius: width / 2
            antialiasing: true
            gradient: Gradient {
                GradientStop {
                    position: 0.0
                    color: root.checked ? "#FFFFFF" : (hover.hovered ? "#EAEAEA" : "#D4D4D4")
                }
                GradientStop {
                    position: 1.0
                    color: root.checked ? "#ECECEC" : (hover.hovered ? "#CACACA" : "#B6B6B6")
                }
            }
            border.width: 1
            border.color: root.checked ? "#26FFFFFF" : "#1FFFFFFF"
            Behavior on border.color { ColorAnimation { duration: 120 } }
        }
    }

    MouseArea {
        anchors.fill: parent
        anchors.margins: -4
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}
