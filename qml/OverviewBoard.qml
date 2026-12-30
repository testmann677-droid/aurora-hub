import QtQuick
import AuroraHub
import "MacroData.js" as Data

// Compact all-in-one hub: five columns of macros, mini aim chart and bottom dock.
Item {
    id: root

    property Item backdrop: null
    property var stateFor: function(tabId, rowId) { return false }
    property int rev: 0
    property bool running: false
    property int onCount: 0

    signal tabChosen(string tabId)
    signal brandRequested(var anchor)
    signal searchRequested()
    signal exitRequested()

    readonly property var columns: [
        { tabId: "editing", label: "Editing", icon: "layout-grid" },
        { tabId: "building", label: "Building", icon: "grid-2x2" },
        { tabId: "movement", label: "Movement", icon: "chevrons-right" },
        { tabId: "utility", label: "Utility", icon: "zap" },
        { tabId: "aim", label: "Aim", icon: "crosshair" }
    ]

    GlassPanel {
        id: board
        x: (root.width - width) / 2
        y: Math.max(72, (root.height - height) / 2 - 24)
        width: Math.min(root.width - 120, 1092)
        height: 364
        radius: 22
        blur: 0.65
        backdrop: root.backdrop
        shadow: true
        fillTop: "#12FFFFFF"
        fillBottom: "#07FFFFFF"
        borderColor: "#21FFFFFF"

        Row {
            id: colRow
            x: 26
            y: 24
            width: board.width - 52
            spacing: 22

            Repeater {
                model: root.columns
                delegate: Item {
                    id: column
                    readonly property var tabRows: Data.rows[modelData.tabId] || []
                    width: (colRow.width - 4 * 22) / 5
                    height: board.height - 48

                    Item {
                        id: colHeader
                        width: parent.width
                        height: 30
                        HoverHandler { id: headHover; cursorShape: Qt.PointingHandCursor }
                        Text {
                            x: 0
                            y: 2
                            text: modelData.label
                            color: Theme.ink
                            font.family: Theme.font
                            font.pixelSize: 14
                            font.weight: Theme.wSemiBold
                        }
                        Glyph {
                            anchors.right: parent.right
                            anchors.rightMargin: 2
                            y: 4
                            name: "chevron-right"
                            size: 14
                            stroke: 1.8
                            color: headHover.hovered ? Theme.inkSoft : Theme.inkFaint
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.tabChosen(modelData.tabId)
                        }
                    }

                    Column {
                        y: 38
                        width: parent.width
                        spacing: 0

                        Repeater {
                            model: column.tabRows
                            delegate: Item {
                                id: miniRow
                                readonly property bool on: {
                                    root.rev
                                    return root.stateFor(column.tabId, modelData.id)
                                }
                                width: column.width
                                height: 27
                                HoverHandler { id: miniHover; cursorShape: Qt.PointingHandCursor }

                                Rectangle {
                                    x: 1
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 6
                                    height: 6
                                    radius: 3
                                    color: miniRow.on ? Theme.accent : "transparent"
                                    border.width: 1
                                    border.color: miniRow.on ? "#66FFFFFF" : "#4DFFFFFF"
                                }
                                Text {
                                    x: 16
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 18
                                    text: modelData.title
                                    color: miniHover.hovered ? Theme.ink : (miniRow.on ? Theme.inkSoft : "#A5A3B2")
                                    font.family: Theme.font
                                    font.pixelSize: 12
                                    font.weight: miniRow.on ? Theme.wMedium : Theme.wRegular
                                    elide: Text.ElideRight
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.tabChosen(modelData.tabId)
                                }
                            }
                        }
                    }

                    // Aim column gets the mini chart and quick actions.
                    Column {
                        visible: modelData.tabId === "aim"
                        y: 38 + 2 * 27 + 6
                        width: parent.width
                        spacing: 8

                        AimRadar {
                            width: parent.width
                            height: 112
                            progress: 1.0
                        }
                        Row {
                            spacing: 6
                            PillButton {
                                compact: true
                                primary: true
                                text: "Calibrate"
                                onClicked: root.tabChosen("aim")
                            }
                            PillButton {
                                compact: true
                                primary: false
                                text: "Compare"
                                onClicked: root.tabChosen("aim")
                            }
                        }
                    }
                }
            }
        }
    }

    // ——— Bottom dock ———
    GlassPanel {
        id: dock
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height - 74
        width: 564
        height: 50
        radius: 25
        blur: 0.9
        backdrop: root.backdrop
        shadow: true
        fillTop: "#18FFFFFF"
        fillBottom: "#0AFFFFFF"
        borderColor: "#28FFFFFF"

        // Brand chip.
        Item {
            id: dockBrand
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            width: dockBrandRow.implicitWidth + 16
            height: 38
            HoverHandler { id: dockBrandHover; cursorShape: Qt.PointingHandCursor }
            Rectangle {
                anchors.fill: parent
                radius: 13
                color: "#FFFFFF"
                opacity: dockBrandHover.hovered ? 0.065 : 0
                Behavior on opacity { NumberAnimation { duration: 140 } }
            }
            Row {
                id: dockBrandRow
                anchors.centerIn: parent
                spacing: 7
                Item {
                    width: 18
                    height: 18
                    Glyph {
                        anchors.centerIn: parent
                        name: "infinity"
                        size: 17
                        stroke: 2.0
                        color: "#FFFFFF"
                    }
                }
                Item {
                    width: dockBrandLabel.implicitWidth
                    height: 20
                    Text {
                        id: dockBrandLabel
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Aurora Hub"
                        color: Theme.ink
                        font.family: Theme.font
                        font.pixelSize: 13
                        font.weight: Theme.wSemiBold
                    }
                }
                Item {
                    width: 12
                    height: 18
                    Glyph {
                        anchors.verticalCenter: parent.verticalCenter
                        name: "chevron-down"
                        size: 13
                        stroke: 1.8
                        color: Theme.inkMuted
                    }
                }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.brandRequested(dockBrand)
            }
        }

        // Center status.
        Item {
            anchors.centerIn: parent
            width: statusRow.implicitWidth
            height: 24
            Row {
                id: statusRow
                anchors.centerIn: parent
                spacing: 7
                Rectangle {
                    width: 6
                    height: 6
                    radius: 3
                    color: root.running ? Theme.accent : "#6B6976"
                }
                Text {
                    text: root.running ? "Running, " + root.onCount + " on" : "Paused, F8 to start"
                    color: root.running ? Theme.inkSoft : Theme.inkDim
                    font.family: Theme.font
                    font.pixelSize: 12
                    font.weight: Theme.wMedium
                }
            }
        }

        // Quick actions.
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Item {
                width: 32
                height: 32
                HoverHandler { id: dockSearchHover; cursorShape: Qt.PointingHandCursor }
                Rectangle {
                    anchors.fill: parent
                    radius: 16
                    color: "#FFFFFF"
                    opacity: dockSearchHover.hovered ? 0.08 : 0
                    Behavior on opacity { NumberAnimation { duration: 140 } }
                }
                Glyph {
                    anchors.centerIn: parent
                    name: "search"
                    size: 17
                    stroke: 1.7
                    color: Theme.inkSoft
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.searchRequested()
                }
            }
            Item {
                width: 32
                height: 32
                HoverHandler { id: dockExitHover; cursorShape: Qt.PointingHandCursor }
                Rectangle {
                    anchors.fill: parent
                    radius: 16
                    color: "#FFFFFF"
                    opacity: dockExitHover.hovered ? 0.08 : 0
                    Behavior on opacity { NumberAnimation { duration: 140 } }
                }
                Glyph {
                    anchors.centerIn: parent
                    name: "panel-top"
                    size: 17
                    stroke: 1.7
                    color: Theme.inkSoft
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.exitRequested()
                }
            }
        }
    }
}
