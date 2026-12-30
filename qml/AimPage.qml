import QtQuick
import AuroraHub
import "MacroData.js" as Data

// Aim tab: pattern radar, flick feedback, sensitivity helpers.
Item {
    id: root

    property int rev: 0
    property var stateFor: function(rowId) { return false }
    property var onToggle: function(rowId, value) {}
    property var onOpenTune: function(rowId) {}
    property var notify: function(text) {}

    property int flicks: 317
    property bool compareOn: false
    property real radarProgress: 1.0
    property int radarSeed: 0

    readonly property var aimRows: Data.rows.aim
    readonly property real cardWidth: Math.max(336, Math.min(404, root.width * 0.345))

    Text {
        id: title
        x: 28
        y: 8
        text: "Aim"
        color: Theme.ink
        font.family: Theme.font
        font.pixelSize: 20
        font.weight: Theme.wSemiBold
        font.letterSpacing: -0.2
    }

    GlassPanel {
        id: radarCard
        x: 28
        y: 46
        width: root.cardWidth
        height: radar.y + radar.height + 74
        radius: 18
        fillTop: "#11FFFFFF"
        fillBottom: "#08FFFFFF"

        AimRadar {
            id: radar
            x: 12
            y: 12
            width: radarCard.width - 24
            height: radarCard.width - 24
            compareOn: root.compareOn
            progress: root.radarProgress
            seed: root.radarSeed
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: radar.y + radar.height + 10
            text: "651 Hz mouse, 36 µs to correct"
            color: Theme.inkSoft
            font.family: Theme.font
            font.pixelSize: 13
            font.weight: Theme.wMedium
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: radar.y + radar.height + 31
            text: "Grey is your hand, colour is the result"
            color: Theme.inkDim
            font.family: Theme.font
            font.pixelSize: 12
            font.weight: Theme.wRegular
        }
    }

    Column {
        id: side
        x: radarCard.x + radarCard.width + 22
        y: 46
        width: root.width - x - 28
        spacing: 10

        Text {
            width: parent.width
            text: "No reliable pattern in " + root.flicks + " flicks. Your aim looks even."
            color: Theme.inkSoft
            font.family: Theme.font
            font.pixelSize: 14
            font.weight: Theme.wRegular
            wrapMode: Text.WordWrap
        }

        Row {
            width: parent.width
            spacing: 10

            PillButton {
                width: (side.width - 10) / 2
                height: 42
                primary: true
                text: "Add a round"
                onClicked: {
                    root.flicks += 48
                    root.radarSeed += 1
                    root.radarProgress = 0
                    radarAnim.restart()
                    root.notify("Round added")
                }
            }
            PillButton {
                width: (side.width - 10) / 2
                height: 42
                primary: false
                selected: root.compareOn
                text: "Compare with and without"
                onClicked: {
                    root.compareOn = !root.compareOn
                    root.radarProgress = 0
                    radarAnim.restart()
                }
            }
        }

        Item { width: 1; height: 4 }

        Repeater {
            model: root.aimRows
            delegate: MacroRow {
                width: side.width
                height: 66
                icon: modelData.icon
                title: modelData.title
                desc: modelData.desc
                keyLabel: modelData.key
                checked: {
                    root.rev
                    return root.stateFor(modelData.id)
                }
                onToggled: (value) => root.onToggle(modelData.id, value)
                onOpened: root.onOpenTune(modelData.id)
            }
        }

        Item { width: 1; height: 2 }

        Row {
            spacing: 26
            Repeater {
                model: ["Copy curve", "Paste curve", "Start over"]
                delegate: Item {
                    width: linkText.implicitWidth
                    height: 24
                    HoverHandler { id: linkHover; cursorShape: Qt.PointingHandCursor }
                    Text {
                        id: linkText
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData
                        color: linkHover.hovered ? Theme.ink : Theme.inkMuted
                        font.family: Theme.font
                        font.pixelSize: 13
                        font.weight: Theme.wMedium
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (modelData === "Copy curve") {
                                root.notify("Curve copied")
                            } else if (modelData === "Paste curve") {
                                root.notify("Curve pasted")
                            } else {
                                root.flicks = 0
                                root.radarSeed += 1
                                root.radarProgress = 0
                                radarAnim.restart()
                                root.notify("Aim history cleared")
                            }
                        }
                    }
                }
            }
        }
    }

    ParallelAnimation {
        id: radarAnim
        NumberAnimation { target: root; property: "radarProgress"; from: 0.0; to: 1.0; duration: 760; easing.type: Easing.OutCubic }
    }
}
