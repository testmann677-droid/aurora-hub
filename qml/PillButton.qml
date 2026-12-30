import QtQuick
import AuroraHub
import QtQuick.Effects

// Glossy pill button. Primary is a bright frosted capsule; secondary is quiet glass.
Item {
    id: root

    property string text: ""
    property string icon: ""
    property bool primary: false
    property bool compact: false
    property bool selected: false
    signal clicked()

    implicitHeight: compact ? 34 : 42
    implicitWidth: contentRow.implicitWidth + (compact ? 30 : 44)
    width: implicitWidth
    height: implicitHeight

    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }

    // Soft glow beneath the primary capsule.
    Rectangle {
        id: glowSrc
        anchors.fill: bg
        radius: bg.radius
        color: Theme.accent
        opacity: root.primary ? (hover.hovered ? 0.50 : 0.36) : 0.0
        visible: false
        layer.enabled: root.primary
    }
    MultiEffect {
        source: glowSrc
        anchors.fill: glowSrc
        visible: root.primary
        blurEnabled: true
        blur: 0.8
        blurMax: 22
        autoPaddingEnabled: true
        saturation: 0.2
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: root.compact ? 12 : 15
        antialiasing: true
        gradient: root.primary ? primaryGradient : secondaryGradient
        border.width: 1
        border.color: root.primary ? "#78FFFFFF"
                     : (root.selected ? "#70CDB9FF" : (hover.hovered ? "#33FFFFFF" : "#22FFFFFF"))
        Behavior on border.color { ColorAnimation { duration: 140 } }
    }
    Rectangle {
        anchors.fill: bg
        radius: bg.radius
        color: "#FFFFFF"
        opacity: hover.hovered ? (root.primary ? 0.14 : 0.045) : 0.0
        Behavior on opacity { NumberAnimation { duration: 140 } }
    }

    Row {
        id: contentRow
        anchors.centerIn: parent
        spacing: 8

        Item {
            visible: root.icon !== ""
            width: root.icon !== "" ? 16 : 0
            height: 16
            Glyph {
                anchors.centerIn: parent
                name: root.icon
                size: 16
                stroke: 1.9
                color: root.primary ? Theme.accentInk : Theme.ink
            }
        }
        Text {
            text: root.text
            color: root.primary ? "#17131F" : Theme.ink
            font.family: Theme.font
            font.pixelSize: root.compact ? 13 : 14
            font.weight: root.primary ? Theme.wSemiBold : Theme.wMedium
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
        onPressed: root.scale = 0.972
        onReleased: root.scale = 1.0
        onCanceled: root.scale = 1.0
    }
    scale: 1.0
    Behavior on scale { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }

    Gradient {
        id: primaryGradient
        GradientStop { position: 0.0; color: "#FBF8FF" }
        GradientStop { position: 0.55; color: "#F0E8FF" }
        GradientStop { position: 1.0; color: "#D9C9FB" }
    }
    Gradient {
        id: secondaryGradient
        GradientStop { position: 0.0; color: "#17FFFFFF" }
        GradientStop { position: 1.0; color: "#0AFFFFFF" }
    }
}
