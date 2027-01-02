import QtQuick
import AuroraHub

// One macro row: frosted glass tile, name, one-line description, keycap badge and switch.
Item {
    id: root

    property string icon: "circle"
    property string title: ""
    property string desc: ""
    property string keyLabel: ""
    property bool checked: false
    property color iconColor: "#E6E6E6"
    property bool keyClickable: false
    property Item backdrop: null

    signal toggled(bool value)
    signal opened()
    signal keyClicked()

    implicitHeight: 66
    implicitWidth: 420

    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }

    // The surface stays still; hover only changes its edge colour.
    Item {
        id: surface
        anchors.fill: parent

        // Frosted row surface: same glass recipe and frost strength as every other box.
        GlassPanel {
            anchors.fill: parent
            radius: 15
            blur: root.backdrop !== null ? Theme.frost : 0.0
            backdrop: root.backdrop
            fillTop: "#14FFFFFF"
            fillBottom: "#08FFFFFF"
            borderColor: hover.hovered ? "#40FFFFFF" : "#20FFFFFF"
            liquid: true
            sweep: false
            hoverSweep: false
            highlight: true
            Behavior on borderColor { ColorAnimation { duration: 120 } }
        }

        // Soft hover wash.
        Rectangle {
            anchors.fill: parent
            radius: 15
            antialiasing: true
            color: "#FFFFFF"
            opacity: hover.hovered ? 0.035 : 0.0
            Behavior on opacity { NumberAnimation { duration: 110 } }
        }

        // Icon tile (neutral; no accent colour or glow).
        Item {
            x: 18
            anchors.verticalCenter: parent.verticalCenter
            width: 30
            height: 30
            z: 1

            Rectangle {
                anchors.fill: parent
                radius: 9
                antialiasing: true
                gradient: Gradient {
                    GradientStop { position: 0.0; color: root.checked ? "#24FFFFFF" : "#17FFFFFF" }
                    GradientStop { position: 1.0; color: root.checked ? "#14FFFFFF" : "#0AFFFFFF" }
                }
                border.width: 1
                border.color: root.checked ? "#38FFFFFF" : "#1EFFFFFF"
            }
            Glyph {
                anchors.centerIn: parent
                name: root.icon
                size: 16
                stroke: 1.7
                color: root.checked ? "#FFFFFF" : root.iconColor
            }
        }

        // Text.
        Column {
            x: 62
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            width: Math.max(0, root.width - 62 - 250)
            z: 1

            Text {
                width: parent.width
                text: root.title
                color: hover.hovered ? "#FFFFFF" : Theme.ink
                font.family: Theme.font
                font.pixelSize: 14
                font.weight: Theme.wMedium
                elide: Text.ElideRight
                Behavior on color { ColorAnimation { duration: 120 } }
            }
            Text {
                width: parent.width
                text: root.desc
                color: Theme.inkMuted
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: Theme.wRegular
                elide: Text.ElideRight
            }
        }

        // Keycap badge (clickable for macros with an activation key).
        Rectangle {
            id: keyCap
            z: 6
            visible: root.keyLabel !== ""
            anchors.right: toggle.left
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            width: keyText.implicitWidth + 18
            height: 24
            radius: 8
            antialiasing: true
            color: root.keyClickable && keyHover.hovered ? "#22FFFFFF" : "#0DFFFFFF"
            border.width: 1
            border.color: root.keyClickable && keyHover.hovered ? "#58FFFFFF"
                          : (hover.hovered ? "#2BFFFFFF" : "#20FFFFFF")
            Behavior on border.color { ColorAnimation { duration: 120 } }

            HoverHandler { id: keyHover; cursorShape: root.keyClickable ? Qt.PointingHandCursor : Qt.ArrowCursor }

            Text {
                id: keyText
                anchors.centerIn: parent
                text: root.keyLabel
                color: hover.hovered ? Theme.ink : Theme.inkSoft
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: Theme.wMedium
                Behavior on color { ColorAnimation { duration: 120 } }
            }
            MouseArea {
                anchors.fill: parent
                anchors.margins: -4
                enabled: root.keyClickable
                cursorShape: Qt.PointingHandCursor
                onClicked: root.keyClicked()
            }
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

        // Row hit area: everything left of the switch opens the tune sheet.
        MouseArea {
            anchors.fill: parent
            anchors.rightMargin: 86
            cursorShape: Qt.PointingHandCursor
            onClicked: root.opened()
        }
    }
}
