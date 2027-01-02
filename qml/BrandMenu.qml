import QtQuick
import AuroraHub
import QtQuick.Controls

// Dark neutral glass menu below the brand chip. Popup API kept: openFor(anchor), actionRequested(action).
Popup {
    id: menu

    modal: true
    focus: true
    dim: false
    padding: 0
    background: null
    width: 236
    implicitHeight: contentRoot.implicitHeight
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    signal actionRequested(string action)
    property Item backdrop: null

    property var entries: [
        { action: "overview", label: "Overview", icon: "layout-dashboard" },
        { action: "settings", label: "Settings", icon: "sliders-horizontal" },
        { action: "checkUpdates", label: "Check for updates", icon: "refresh-cw" },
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

    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: 130; easing.type: Easing.OutCubic }
    }
    exit: Transition {
        NumberAnimation { property: "opacity"; from: 1.0; to: 0.0; duration: 90; easing.type: Easing.InQuad }
    }

    contentItem: Item {
        id: contentRoot
        implicitWidth: menu.width
        implicitHeight: menuCol.implicitHeight + 16

        GlassPanel {
            anchors.fill: parent
            radius: 16
            blur: Theme.frost
            backdrop: menu.backdrop
            liquid: true
            sweep: false
            hoverSweep: false
            shadow: true
            fillTop: "#B3171717"
            fillBottom: "#B30E0E0E"
            borderColor: "#36FFFFFF"
        }

        Column {
            id: menuCol
            x: 6
            y: 8
            width: parent.width - 12
            spacing: 0

            Repeater {
                model: menu.entries
                delegate: Item {
                    id: entry
                    readonly property bool isSep: modelData.separator === true
                    width: menuCol.width
                    height: entry.isSep ? 9 : 38

                    Rectangle {
                        id: rowBg
                        visible: !entry.isSep
                        x: 0
                        y: 1
                        width: parent.width
                        height: 36
                        radius: 10
                        antialiasing: true
                        color: rowHover.hovered ? "#1AFFFFFF" : "transparent"
                        border.width: 1
                        border.color: rowHover.hovered ? "#1FFFFFFF" : "#00000000"
                        Behavior on color { ColorAnimation { duration: 110 } }
                        Behavior on border.color { ColorAnimation { duration: 110 } }

                        HoverHandler { id: rowHover; cursorShape: Qt.PointingHandCursor }

                        Glyph {
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            name: modelData.icon || "circle"
                            size: 16
                            stroke: 1.7
                            color: rowHover.hovered ? "#FFFFFF" : Theme.inkSoft
                            Behavior on color { ColorAnimation { duration: 110 } }
                        }
                        Text {
                            x: 38
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label || ""
                            color: rowHover.hovered ? "#FFFFFF" : Theme.inkSoft
                            font.family: Theme.font
                            font.pixelSize: 13
                            font.weight: Theme.wMedium
                            Behavior on color { ColorAnimation { duration: 110 } }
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
}
