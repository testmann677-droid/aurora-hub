import QtQuick
import AuroraHub

// One macro row: glyph, name, one-line description, key badge and switch.
Item {
    id: root

    property string icon: "circle"
    property string title: ""
    property string desc: ""
    property string keyLabel: ""
    property bool checked: false
    property color iconColor: "#E6E4F0"

    signal toggled(bool value)
    signal opened()

    implicitHeight: 66
    implicitWidth: 420

    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }

    // Row surface.
    Rectangle {
        anchors.fill: parent
        radius: 15
        antialiasing: true
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#12FFFFFF" }
            GradientStop { position: 1.0; color: "#08FFFFFF" }
        }
        border.width: 1
        border.color: "#15FFFFFF"
    }
    // Hover wash.
    Rectangle {
        anchors.fill: parent
        radius: 15
        color: "#FFFFFF"
        opacity: hover.hovered ? 0.035 : 0.0
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
    }
    // Top specular.
    Rectangle {
        anchors.top: parent.top
        anchors.topMargin: 1
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.max(0, parent.width - 34)
        height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "#00FFFFFF" }
            GradientStop { position: 0.5; color: hover.hovered ? "#3AFFFFFF" : "#24FFFFFF" }
            GradientStop { position: 1.0; color: "#00FFFFFF" }
        }
    }

    // Icon.
    Item {
        x: 22
        y: (root.height - 20) / 2
        width: 20
        height: 20
        Glyph {
            anchors.centerIn: parent
            name: root.icon
            size: 19
            stroke: 1.6
            color: root.iconColor
        }
    }

    // Text.
    Column {
        x: 58
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3
        width: Math.max(0, root.width - 58 - 250)

        Text {
            text: root.title
            color: Theme.ink
            font.family: Theme.font
            font.pixelSize: 14
            font.weight: Theme.wMedium
            elide: Text.ElideRight
            width: parent.width
        }
        Text {
            text: root.desc
            color: Theme.inkMuted
            font.family: Theme.font
            font.pixelSize: 12
            font.weight: Theme.wRegular
            elide: Text.ElideRight
            width: parent.width
        }
    }

    // Key badge.
    Text {
        id: keyText
        anchors.right: toggle.left
        anchors.rightMargin: 18
        anchors.verticalCenter: parent.verticalCenter
        text: root.keyLabel
        color: Theme.inkMuted
        font.family: Theme.font
        font.pixelSize: 13
        font.weight: Theme.wMedium
    }

    ToggleSwitch {
        id: toggle
        z: 5
        anchors.right: parent.right
        anchors.rightMargin: 18
        anchors.verticalCenter: parent.verticalCenter
        checked: root.checked
        onToggled: (value) => root.toggled(value)
    }

    MouseArea {
        anchors.fill: parent
        anchors.rightMargin: 84
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.opened()
    }
}
