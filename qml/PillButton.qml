import QtQuick
import AuroraHub
import QtQuick.Effects

// Pill button. Primary is a neutral silver-white capsule; secondary is quiet dark glass.
// Hover only changes the color quickly: no glint, no press scale, no gloss hairline.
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

    HoverHandler {
        id: hover
        cursorShape: Qt.PointingHandCursor
    }

    // Soft neutral glow beneath the primary capsule.
    Rectangle {
        id: glowSrc
        anchors.fill: bg
        radius: bg.radius
        color: Theme.accent
        opacity: root.primary ? (hover.hovered ? 0.30 : 0.18) : 0.0
        visible: false
        layer.enabled: root.primary
        Behavior on opacity { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
    }
    MultiEffect {
        source: glowSrc
        anchors.fill: glowSrc
        visible: root.primary
        blurEnabled: true
        blur: 0.8
        blurMax: 22
        autoPaddingEnabled: true
        saturation: 0.0
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: root.compact ? 12 : 15
        antialiasing: true
        gradient: root.primary ? primaryGradient : secondaryGradient
        border.width: 1
        border.color: root.primary ? "#A6FFFFFF"
                     : (root.selected ? Theme.alpha(Theme.accent, 0.62)
                        : (hover.hovered ? "#38FFFFFF" : "#22FFFFFF"))
        Behavior on border.color { ColorAnimation { duration: 110 } }
    }
    // Hover wash.
    Rectangle {
        anchors.fill: bg
        radius: bg.radius
        antialiasing: true
        color: "#FFFFFF"
        opacity: hover.hovered ? (root.primary ? 0.16 : 0.05) : 0.0
        Behavior on opacity { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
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
            color: root.primary ? Theme.accentInk : Theme.ink
            font.family: Theme.font
            font.pixelSize: root.compact ? 13 : 14
            font.weight: root.primary ? Theme.wSemiBold : Theme.wMedium
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    Gradient {
        id: primaryGradient
        GradientStop { position: 0.0; color: "#F7F7F7" }
        GradientStop { position: 0.5; color: "#E8E8E8" }
        GradientStop { position: 1.0; color: "#D8D8D8" }
    }
    Gradient {
        id: secondaryGradient
        GradientStop { position: 0.0; color: "#17FFFFFF" }
        GradientStop { position: 1.0; color: "#0AFFFFFF" }
    }
}
