import QtQuick
import AuroraHub
import "MacroData.js" as Data

// Keys tab: keyboard map with lit binds, plus the readable action list.
Item {
    id: root

    property var notify: function(text) {}

    Text {
        id: title
        x: 28
        y: 8
        text: "Keys"
        color: Theme.ink
        font.family: Theme.font
        font.pixelSize: 20
        font.weight: Theme.wSemiBold
        font.letterSpacing: -0.2
    }
    Text {
        anchors.right: parent.right
        anchors.rightMargin: 28
        anchors.baseline: title.baseline
        text: Data.tabHints.keys
        color: Theme.inkDim
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Theme.wRegular
    }

    GlassPanel {
        id: kbCard
        x: 28
        y: 46
        width: parent.width - 56
        height: 326
        radius: 18
        fillTop: "#0FFFFFFF"
        fillBottom: "#07FFFFFF"

        Column {
            id: kb
            anchors.verticalCenter: parent.verticalCenter
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - 48
            spacing: 6

            Repeater {
                model: Data.keyboardRows
                delegate: Row {
                    id: keyRow
                    readonly property var keys: modelData
                    readonly property real gap: 6
                    readonly property real unit: (kb.width - 14 * gap) / 15.0
                    width: kb.width
                    height: 42
                    spacing: gap

                    Repeater {
                        model: keyRow.keys
                        delegate: Rectangle {
                            readonly property bool lit: Data.keyLights[modelData.l] === true
                            width: modelData.u * keyRow.unit + (modelData.u - 1) * keyRow.gap
                            height: 42
                            radius: 10
                            antialiasing: true
                            gradient: lit ? litGrad : offGrad
                            border.width: 1
                            border.color: lit ? "#8CFFFFFF" : "#14FFFFFF"

                            Rectangle {
                                visible: parent.lit
                                x: 7
                                y: 1.5
                                width: parent.width - 14
                                height: 1
                                radius: 0.5
                                color: "#66FFFFFF"
                            }
                            Text {
                                anchors.centerIn: parent
                                text: modelData.l
                                color: parent.lit ? "#1B1629" : "#8F8D9C"
                                font.family: Theme.font
                                font.pixelSize: modelData.l.length > 2 ? 11 : 12
                                font.weight: parent.lit ? Theme.wSemiBold : Theme.wMedium
                            }
                        }
                    }
                }
            }
        }

        Gradient {
            id: litGrad
            GradientStop { position: 0.0; color: "#F3ECFF" }
            GradientStop { position: 0.55; color: "#DCCDFC" }
            GradientStop { position: 1.0; color: "#BFA8F5" }
        }
        Gradient {
            id: offGrad
            GradientStop { position: 0.0; color: "#12FFFFFF" }
            GradientStop { position: 1.0; color: "#07FFFFFF" }
        }
    }

    Flow {
        id: flow
        x: 28
        y: kbCard.y + kbCard.height + 14
        width: parent.width - 56
        spacing: 8

        Repeater {
            model: Data.actions
            delegate: Rectangle {
                id: chip
                readonly property bool hovered: chipHover.hovered
                implicitWidth: chipRow.implicitWidth + 24
                implicitHeight: 35
                width: implicitWidth
                height: implicitHeight
                radius: 11
                antialiasing: true
                color: hovered ? "#16FFFFFF" : "#0CFFFFFF"
                border.width: 1
                border.color: hovered ? "#2AFFFFFF" : "#14FFFFFF"

                HoverHandler { id: chipHover; cursorShape: Qt.PointingHandCursor }
                Behavior on color { ColorAnimation { duration: 120 } }

                Rectangle {
                    x: 8
                    y: 1.5
                    width: parent.width - 16
                    height: 1
                    radius: 0.5
                    color: "#1FFFFFFF"
                }
                Row {
                    id: chipRow
                    anchors.centerIn: parent
                    spacing: 7
                    Text {
                        text: modelData.label
                        color: Theme.inkSoft
                        font.family: Theme.font
                        font.pixelSize: 13
                        font.weight: Theme.wMedium
                    }
                    Text {
                        text: modelData.key
                        color: hovered ? Theme.inkSoft : Theme.inkDim
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Theme.wRegular
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.notify(modelData.label + " · " + modelData.key)
                }
            }
        }
    }
}
