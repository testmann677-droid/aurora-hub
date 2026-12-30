import QtQuick
import AuroraHub
import QtQuick.Controls
import QtQuick.Effects

// Small glass menu below the brand chip.
Popup {
    id: menu

    modal: true
    focus: true
    dim: false
    padding: 0
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    width: 224
    implicitHeight: menuCol.implicitHeight + 16

    signal actionRequested(string action)

    property var entries: [
        { action: "overview", label: "Overview", icon: "layout-dashboard" },
        { action: "settings", label: "Settings", icon: "sliders-horizontal" },
        { action: "about", label: "About & credits", icon: "info" },
        { separator: true },
        { action: "quit", label: "Quit Aurora Hub", icon: "log-out" }
    ]

    function openFor(anchor) {
        var host = menu.parent
        if (!host || !anchor)
            return
        var p = anchor.mapToItem(host, 0, 0)
        menu.x = Math.max(12, Math.min(host.width - menu.width - 12, p.x))
        menu.y = Math.min(host.height - menu.implicitHeight - 12, p.y + anchor.height + 8)
        menu.open()
    }

    background: Item {
        Rectangle {
            id: shadowSrc
            anchors.fill: parent
            anchors.topMargin: 5
            radius: 16
            color: "#000000"
            opacity: 0.58
            visible: false
            layer.enabled: true
        }
        MultiEffect {
            source: shadowSrc
            anchors.fill: shadowSrc
            blurEnabled: true
            blur: 1.0
            blurMax: 30
            autoPaddingEnabled: true
        }
        Rectangle {
            anchors.fill: parent
            radius: 16
            antialiasing: true
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#F417171E" }
                GradientStop { position: 1.0; color: "#F40F0F14" }
            }
            border.width: 1
            border.color: "#2BFFFFFF"
        }
        Rectangle {
            x: 18
            y: 1
            width: parent.width - 36
            height: 1
            radius: 0.5
            color: "#4DFFFFFF"
        }
    }

    contentItem: Column {
        id: menuCol
        width: menu.width
        topPadding: 8
        bottomPadding: 8

        Repeater {
            model: menu.entries
            delegate: Item {
                width: menuCol.width
                height: modelData.separator === true ? 13 : 40

                // Separator.
                Rectangle {
                    visible: modelData.separator === true
                    anchors.centerIn: parent
                    width: parent.width - 28
                    height: 1
                    color: "#17FFFFFF"
                }

                // Entry.
                Rectangle {
                    visible: modelData.separator !== true
                    x: 8
                    y: 2
                    width: parent.width - 16
                    height: 36
                    radius: 10
                    color: entryHover.hovered ? "#14FFFFFF" : "transparent"
                    Behavior on color { ColorAnimation { duration: 110 } }

                    HoverHandler { id: entryHover; cursorShape: Qt.PointingHandCursor }
                    Glyph {
                        x: 10
                        anchors.verticalCenter: parent.verticalCenter
                        name: modelData.icon || "circle"
                        size: 17
                        stroke: 1.7
                        color: entryHover.hovered ? "#FFFFFF" : Theme.inkSoft
                    }
                    Text {
                        x: 38
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.label || ""
                        color: entryHover.hovered ? "#FFFFFF" : Theme.inkSoft
                        font.family: Theme.font
                        font.pixelSize: 13
                        font.weight: Theme.wMedium
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            menu.close()
                            menu.actionRequested(modelData.action)
                        }
                    }
                }
            }
        }
    }
}
