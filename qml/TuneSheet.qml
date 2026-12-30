import QtQuick
import AuroraHub
import "MacroData.js" as Data

// Right-hand glass sheet for tuning one macro's timing.
Item {
    id: root

    property bool open: false
    property Item backdrop: null
    property string tabId: "editing"
    property string rowId: ""
    property var rowData: null
    property bool checked: false
    property var notify: function(text) {}

    signal closeRequested()
    signal toggledRequested(bool value)

    property int tiles: 0
    property int waitMs: 15
    property int holdMs: 1
    property var extraState: [false, false, false]

    readonly property int totalMs: 53 + waitMs + holdMs + tiles * 4
    readonly property var extras: Data.extraOptions

    function loadFromRow() {
        if (!rowData)
            return
        tiles = rowData.tiles !== undefined ? rowData.tiles : 0
        waitMs = rowData.wait !== undefined ? rowData.wait : 15
        holdMs = rowData.hold !== undefined ? rowData.hold : 1
        extraState = [false, false, false]
    }

    function toggleExtra(i) {
        var next = extraState.slice()
        next[i] = !next[i]
        extraState = next
    }

    onRowDataChanged: loadFromRow()
    Component.onCompleted: loadFromRow()

    // Scrim.
    Rectangle {
        anchors.fill: parent
        color: "#050507"
        opacity: root.open ? 0.58 : 0.0
        visible: opacity > 0.001
        Behavior on opacity { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
        MouseArea {
            anchors.fill: parent
            enabled: root.open
            onClicked: root.closeRequested()
        }
    }

    GlassPanel {
        id: sheet
        width: Math.min(676, root.width - 48)
        height: root.height - 28
        y: 14
        x: root.open ? root.width - width - 14 : root.width - 4
        radius: 24
        blur: 0.6
        backdrop: root.backdrop
        shadow: true
        fillTop: "#EE1B1B22"
        fillBottom: "#EE111116"
        borderColor: "#2BFFFFFF"
        Behavior on x { NumberAnimation { duration: 440; easing.type: Easing.OutCubic } }

        enabled: root.open

        Column {
            x: 28
            y: 24
            width: sheet.width - 56
            spacing: 0

            // ——— Header ———
            Item {
                width: parent.width
                height: 54

                Item {
                    id: backButton
                    x: 0
                    anchors.verticalCenter: parent.verticalCenter
                    width: 36
                    height: 36
                    HoverHandler { id: backHover; cursorShape: Qt.PointingHandCursor }
                    Rectangle {
                        anchors.fill: parent
                        radius: 18
                        color: backHover.hovered ? "#1FFFFFFF" : "#10FFFFFF"
                        border.width: 1
                        border.color: "#22FFFFFF"
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }
                    Glyph {
                        anchors.centerIn: parent
                        name: "arrow-left"
                        size: 18
                        stroke: 1.8
                        color: Theme.inkSoft
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.closeRequested()
                    }
                }

                Column {
                    x: 50
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3
                    Text {
                        text: "Tune  ·  " + Data.tabLabel(root.tabId)
                        color: Theme.inkDim
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Theme.wMedium
                    }
                    Text {
                        text: root.rowData ? root.rowData.title : "Macro"
                        color: Theme.ink
                        font.family: Theme.font
                        font.pixelSize: 19
                        font.weight: Theme.wSemiBold
                        font.letterSpacing: -0.2
                    }
                }

                Text {
                    id: keyLabel
                    anchors.right: tuneSwitch.left
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.rowData ? root.rowData.key : ""
                    color: Theme.inkMuted
                    font.family: Theme.font
                    font.pixelSize: 13
                    font.weight: Theme.wMedium
                }
                ToggleSwitch {
                    id: tuneSwitch
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    checked: root.checked
                    onToggled: (value) => root.toggledRequested(value)
                }
            }

            Item { width: 1; height: 18 }

            // ——— Timing overview ———
            Rectangle {
                width: parent.width
                height: 94
                radius: 16
                antialiasing: true
                color: "#0AFFFFFF"
                border.width: 1
                border.color: "#15FFFFFF"

                Text {
                    x: 16
                    y: 13
                    text: "Timing"
                    color: Theme.inkDim
                    font.family: Theme.font
                    font.pixelSize: 12
                    font.weight: Theme.wMedium
                }
                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    y: 12
                    text: "at " + root.totalMs + " ms"
                    color: Theme.inkSoft
                    font.family: Theme.font
                    font.pixelSize: 13
                    font.weight: Theme.wMedium
                }

                Row {
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    y: 50
                    spacing: 10

                    Rectangle {
                        width: 62 + root.tiles * 18
                        height: 5
                        radius: 2.5
                        antialiasing: true
                        opacity: 0.55
                        gradient: barGradient
                        Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    }
                    Rectangle {
                        width: 26 + root.waitMs * 2.1
                        height: 5
                        radius: 2.5
                        antialiasing: true
                        gradient: barGradient
                        Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    }
                    Rectangle {
                        width: Math.max(14, 12 + root.holdMs * 3.4)
                        height: 5
                        radius: 2.5
                        antialiasing: true
                        opacity: 0.86
                        gradient: barGradient
                        Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    }
                    Rectangle {
                        width: 44
                        height: 5
                        radius: 2.5
                        antialiasing: true
                        opacity: 0.42
                        gradient: barGradient
                    }
                }
                // Soft tick row under the bars.
                Rectangle {
                    x: 16
                    y: 66
                    width: parent.width - 32
                    height: 1
                    color: "#12FFFFFF"
                }
                Rectangle {
                    x: 16
                    y: 66
                    width: Math.min(parent.width - 32, 150 + root.waitMs * 3.6 + root.holdMs * 5)
                    height: 1
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "#00CDB9FF" }
                        GradientStop { position: 0.5; color: "#CCCDB9FF" }
                        GradientStop { position: 1.0; color: "#00CDB9FF" }
                    }
                    Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                }
            }

            Item { width: 1; height: 16 }

            // ——— Select tiles stepper ———
            Item {
                width: parent.width
                height: 58

                Text {
                    x: 0
                    y: 0
                    text: "Select tiles"
                    color: Theme.inkSoft
                    font.family: Theme.font
                    font.pixelSize: 13
                    font.weight: Theme.wMedium
                }

                Rectangle {
                    id: stepper
                    x: 0
                    y: 24
                    width: 156
                    height: 36
                    radius: 12
                    color: "#0CFFFFFF"
                    border.width: 1
                    border.color: "#18FFFFFF"

                    Item {
                        id: minus
                        x: 2
                        y: 2
                        width: 34
                        height: 32
                        HoverHandler { id: minusHover; cursorShape: Qt.PointingHandCursor }
                        Rectangle {
                            anchors.fill: parent
                            radius: 9
                            color: minusHover.hovered ? "#18FFFFFF" : "transparent"
                        }
                        Glyph {
                            anchors.centerIn: parent
                            name: "minus"
                            size: 15
                            stroke: 1.9
                            color: root.tiles > 0 ? Theme.inkSoft : Theme.inkFaint
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (root.tiles > 0) root.tiles -= 1
                        }
                    }
                    Text {
                        anchors.centerIn: parent
                        text: root.tiles
                        color: Theme.ink
                        font.family: Theme.font
                        font.pixelSize: 14
                        font.weight: Theme.wSemiBold
                    }
                    Item {
                        x: parent.width - 36
                        y: 2
                        width: 34
                        height: 32
                        HoverHandler { id: plusHover; cursorShape: Qt.PointingHandCursor }
                        Rectangle {
                            anchors.fill: parent
                            radius: 9
                            color: plusHover.hovered ? "#18FFFFFF" : "transparent"
                        }
                        Glyph {
                            anchors.centerIn: parent
                            name: "plus"
                            size: 15
                            stroke: 1.9
                            color: root.tiles < 4 ? Theme.inkSoft : Theme.inkFaint
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (root.tiles < 4) root.tiles += 1
                        }
                    }
                }

                Text {
                    anchors.left: stepper.right
                    anchors.leftMargin: 16
                    anchors.verticalCenter: stepper.verticalCenter
                    text: "How many tiles the macro selects before it acts."
                    color: Theme.inkDim
                    font.family: Theme.font
                    font.pixelSize: 12
                    font.weight: Theme.wRegular
                }
            }

            // ——— Sliders ———
            TuneSlider {
                width: parent.width
                label: "Wait between presses"
                value: root.waitMs
                from: 0
                to: 60
                step: 1
                unit: "ms"
                onEdited: (v) => root.waitMs = Math.round(v)
            }
            Item { width: 1; height: 4 }
            TuneSlider {
                width: parent.width
                label: "How long"
                value: root.holdMs
                from: 0
                to: 20
                step: 1
                unit: "ms"
                onEdited: (v) => root.holdMs = Math.round(v)
            }

            Item { width: 1; height: 14 }

            // ——— Extras ———
            Text {
                text: "Extras"
                color: Theme.inkSoft
                font.family: Theme.font
                font.pixelSize: 13
                font.weight: Theme.wMedium
            }
            Item { width: 1; height: 10 }

            Flow {
                width: parent.width
                spacing: 8

                Repeater {
                    model: root.extras
                    delegate: Rectangle {
                        id: extraChip
                        readonly property bool active: root.extraState[index] === true
                        implicitWidth: extraRow.implicitWidth + 30
                        implicitHeight: 36
                        width: implicitWidth
                        height: implicitHeight
                        radius: 12
                        antialiasing: true
                        gradient: active ? activeGradient : idleGradient
                        border.width: 1
                        border.color: active ? "#66FFFFFF" : (extraHover.hovered ? "#2EFFFFFF" : "#18FFFFFF")

                        HoverHandler { id: extraHover; cursorShape: Qt.PointingHandCursor }

                        Row {
                            id: extraRow
                            anchors.centerIn: parent
                            spacing: 7
                            Item {
                                width: active ? 14 : 0
                                height: 14
                                visible: active
                                Glyph {
                                    anchors.centerIn: parent
                                    name: "check"
                                    size: 14
                                    stroke: 2.2
                                    color: Theme.accentInk
                                }
                            }
                            Text {
                                text: modelData
                                color: active ? Theme.accentInk : Theme.inkSoft
                                font.family: Theme.font
                                font.pixelSize: 13
                                font.weight: active ? Theme.wSemiBold : Theme.wMedium
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.toggleExtra(index)
                        }
                    }
                }
            }

            Item { width: 1; height: 20 }

            // ——— Footer ———
            Item {
                width: parent.width
                height: 30
                Item {
                    x: 0
                    anchors.verticalCenter: parent.verticalCenter
                    width: resetText.implicitWidth
                    height: 26
                    HoverHandler { id: resetHover; cursorShape: Qt.PointingHandCursor }
                    Text {
                        id: resetText
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Reset to defaults"
                        color: resetHover.hovered ? Theme.ink : Theme.inkMuted
                        font.family: Theme.font
                        font.pixelSize: 13
                        font.weight: Theme.wMedium
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.loadFromRow()
                            root.notify("Timing reset")
                        }
                    }
                }
                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Values apply live"
                    color: Theme.inkFaint
                    font.family: Theme.font
                    font.pixelSize: 12
                    font.weight: Theme.wRegular
                }
            }
        }

        Gradient {
            id: barGradient
            GradientStop { position: 0.0; color: "#F3ECFF" }
            GradientStop { position: 1.0; color: "#B99FF5" }
        }
        Gradient {
            id: activeGradient
            GradientStop { position: 0.0; color: "#F2EAFF" }
            GradientStop { position: 1.0; color: "#CCB9FA" }
        }
        Gradient {
            id: idleGradient
            GradientStop { position: 0.0; color: "#14FFFFFF" }
            GradientStop { position: 1.0; color: "#09FFFFFF" }
        }
    }
}
