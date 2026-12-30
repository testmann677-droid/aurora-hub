import QtQuick
import AuroraHub

// Centered glass sheet with Appearance and About & credits pages.
Item {
    id: root

    property bool open: false
    property Item backdrop: null
    property string page: "appearance"
    property string backgroundMode: "topography"
    property bool cursorLight: true
    property string configPath: ""

    signal closeRequested()
    signal backgroundChosen(string mode)
    signal cursorLightToggled(bool value)
    signal pageRequested(string page)

    readonly property var bgOptions: [
        { mode: "topography", name: "Topography" },
        { mode: "fade", name: "Fade" },
        { mode: "plain", name: "Plain" }
    ]

    function backgroundDescription(mode) {
        if (mode === "fade")
            return "Drifting pools of dark grey gradient that slowly move and fade."
        if (mode === "plain")
            return "A quiet, near-black ground with a soft falloff."
        return "Dim contour lines that drift slowly and light up under your pointer."
    }

    // Scrim.
    Rectangle {
        anchors.fill: parent
        color: "#050507"
        opacity: root.open ? 0.6 : 0.0
        visible: opacity > 0.001
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        MouseArea {
            anchors.fill: parent
            enabled: root.open
            onClicked: root.closeRequested()
        }
    }

    GlassPanel {
        id: sheet
        width: Math.min(764, root.width - 48)
        height: Math.min(584, root.height - 36)
        anchors.centerIn: parent
        radius: 24
        blur: 0.6
        backdrop: root.backdrop
        shadow: true
        fillTop: "#F21B1B22"
        fillBottom: "#F2111116"
        borderColor: "#2BFFFFFF"
        opacity: root.open ? 1.0 : 0.0
        scale: root.open ? 1.0 : 0.96
        visible: opacity > 0.001
        enabled: root.open
        Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 360; easing.type: Easing.OutCubic } }

        Item {
            x: 28
            y: 24
            width: sheet.width - 56
            height: sheet.height - 48

            // ——— Header ———
            Text {
                id: heading
                x: 0
                y: 2
                text: "Settings"
                color: Theme.ink
                font.family: Theme.font
                font.pixelSize: 20
                font.weight: Theme.wSemiBold
                font.letterSpacing: -0.2
            }
            Item {
                id: closeBtn
                anchors.right: parent.right
                anchors.verticalCenter: heading.verticalCenter
                width: 34
                height: 34
                HoverHandler { id: closeHover; cursorShape: Qt.PointingHandCursor }
                Rectangle {
                    anchors.fill: parent
                    radius: 17
                    color: closeHover.hovered ? "#1CFFFFFF" : "#0EFFFFFF"
                    border.width: 1
                    border.color: "#1EFFFFFF"
                    Behavior on color { ColorAnimation { duration: 120 } }
                }
                Glyph {
                    anchors.centerIn: parent
                    name: "x"
                    size: 17
                    stroke: 1.8
                    color: Theme.inkSoft
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.closeRequested()
                }
            }

            // ——— Segmented page switch ———
            Rectangle {
                id: seg
                x: 0
                y: 56
                width: 292
                height: 40
                radius: 20
                color: "#29000000"
                border.width: 1
                border.color: "#15FFFFFF"

                Rectangle {
                    id: segPill
                    y: 4
                    height: 32
                    radius: 16
                    width: root.page === "appearance" ? 128 : 152
                    x: root.page === "appearance" ? 4 : 4 + 128
                    antialiasing: true
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "#38FFFFFF" }
                        GradientStop { position: 1.0; color: "#20FFFFFF" }
                    }
                    border.width: 1
                    border.color: "#3BFFFFFF"
                    Behavior on x { SpringAnimation { spring: 3.2; damping: 0.45; mass: 0.7; epsilon: 0.4 } }
                    Behavior on width { SpringAnimation { spring: 3.2; damping: 0.5; mass: 0.7; epsilon: 0.4 } }
                }
                Item {
                    x: 4
                    y: 4
                    width: 128
                    height: 32
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    Text {
                        anchors.centerIn: parent
                        text: "Appearance"
                        color: root.page === "appearance" ? "#FFFFFF" : "#A6A4B3"
                        font.family: Theme.font
                        font.pixelSize: 13
                        font.weight: root.page === "appearance" ? Theme.wSemiBold : Theme.wMedium
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.pageRequested("appearance")
                    }
                }
                Item {
                    x: 132
                    y: 4
                    width: 152
                    height: 32
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    Text {
                        anchors.centerIn: parent
                        text: "About & credits"
                        color: root.page === "about" ? "#FFFFFF" : "#A6A4B3"
                        font.family: Theme.font
                        font.pixelSize: 13
                        font.weight: root.page === "about" ? Theme.wSemiBold : Theme.wMedium
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.pageRequested("about")
                    }
                }
            }

            // ——— Appearance page ———
            Item {
                x: 0
                y: 114
                width: parent.width
                height: parent.height - 114
                visible: root.page === "appearance"
                opacity: root.page === "appearance" ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 180 } }

                Text {
                    id: bgLabel
                    text: "Background"
                    color: Theme.inkSoft
                    font.family: Theme.font
                    font.pixelSize: 13
                    font.weight: Theme.wMedium
                }
                Text {
                    anchors.left: bgLabel.right
                    anchors.leftMargin: 10
                    anchors.baseline: bgLabel.baseline
                    text: "The ground behind your macros."
                    color: Theme.inkDim
                    font.family: Theme.font
                    font.pixelSize: 12
                    font.weight: Theme.wRegular
                }

                Row {
                    id: bgCards
                    y: 28
                    width: parent.width
                    spacing: 12

                    Repeater {
                        model: root.bgOptions
                        delegate: Item {
                            id: bgCard
                            readonly property bool selected: root.backgroundMode === modelData.mode
                            readonly property real cardW: (bgCards.width - 24) / 3
                            width: cardW
                            height: 152
                            HoverHandler { id: cardHover; cursorShape: Qt.PointingHandCursor }

                            Rectangle {
                                anchors.fill: parent
                                radius: 16
                                antialiasing: true
                                color: bgCard.selected ? "#16CDB9FF" : (cardHover.hovered ? "#10FFFFFF" : "#0AFFFFFF")
                                border.width: 1
                                border.color: bgCard.selected ? "#8CCDB9FF" : (cardHover.hovered ? "#32FFFFFF" : "#17FFFFFF")
                                Behavior on color { ColorAnimation { duration: 140 } }
                                Behavior on border.color { ColorAnimation { duration: 140 } }
                            }
                            BackgroundPreview {
                                x: 8
                                y: 8
                                width: parent.width - 16
                                height: 94
                                mode: modelData.mode
                            }
                            Rectangle {
                                x: 8
                                y: 8
                                width: parent.width - 16
                                height: 94
                                radius: 11
                                color: "transparent"
                                border.width: 1
                                border.color: "#1AFFFFFF"
                            }
                            Text {
                                x: 14
                                y: 114
                                text: modelData.name
                                color: bgCard.selected ? Theme.ink : Theme.inkSoft
                                font.family: Theme.font
                                font.pixelSize: 13
                                font.weight: Theme.wMedium
                            }
                            Rectangle {
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                y: 111
                                width: 20
                                height: 20
                                radius: 10
                                color: bgCard.selected ? Theme.accent : "transparent"
                                border.width: 1
                                border.color: bgCard.selected ? "#80FFFFFF" : "#40FFFFFF"
                                Glyph {
                                    anchors.centerIn: parent
                                    visible: bgCard.selected
                                    name: "check"
                                    size: 13
                                    stroke: 2.4
                                    color: Theme.accentInk
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.backgroundChosen(modelData.mode)
                            }
                        }
                    }
                }

                Text {
                    y: bgCards.y + bgCards.height + 12
                    width: parent.width
                    text: root.backgroundDescription(root.backgroundMode)
                    color: Theme.inkMuted
                    font.family: Theme.font
                    font.pixelSize: 13
                    font.weight: Theme.wRegular
                    wrapMode: Text.WordWrap
                }

                // Cursor light switch.
                Rectangle {
                    y: bgCards.y + bgCards.height + 56
                    width: parent.width
                    height: 70
                    radius: 16
                    antialiasing: true
                    color: "#0BFFFFFF"
                    border.width: 1
                    border.color: "#15FFFFFF"

                    Item {
                        x: 16
                        anchors.verticalCenter: parent.verticalCenter
                        width: 34
                        height: 34
                        Rectangle {
                            anchors.fill: parent
                            radius: 11
                            color: "#14FFFFFF"
                            border.width: 1
                            border.color: "#1EFFFFFF"
                        }
                        Glyph {
                            anchors.centerIn: parent
                            name: "sun-moon"
                            size: 18
                            stroke: 1.7
                            color: Theme.inkSoft
                        }
                    }
                    Text {
                        x: 64
                        y: 15
                        text: "Cursor light"
                        color: Theme.ink
                        font.family: Theme.font
                        font.pixelSize: 14
                        font.weight: Theme.wMedium
                    }
                    Text {
                        x: 64
                        y: 38
                        text: "Lights up the background under your pointer and fades with distance."
                        color: Theme.inkMuted
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Theme.wRegular
                    }
                    ToggleSwitch {
                        anchors.right: parent.right
                        anchors.rightMargin: 18
                        anchors.verticalCenter: parent.verticalCenter
                        checked: root.cursorLight
                        onToggled: (value) => root.cursorLightToggled(value)
                    }
                }

                Text {
                    y: parent.height - 26
                    width: parent.width
                    text: root.configPath !== "" ? "Saved automatically  ·  " + root.configPath : "Saved automatically"
                    color: Theme.inkFaint
                    font.family: Theme.font
                    font.pixelSize: 11
                    font.weight: Theme.wRegular
                    elide: Text.ElideMiddle
                }
            }

            // ——— About & credits page ———
            Item {
                x: 0
                y: 114
                width: parent.width
                height: parent.height - 114
                visible: root.page === "about"
                opacity: root.page === "about" ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 180 } }

                Row {
                    id: aboutBrand
                    spacing: 14
                    Item {
                        width: 46
                        height: 46
                        Rectangle {
                            anchors.fill: parent
                            radius: 14
                            antialiasing: true
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: "#38FFFFFF" }
                                GradientStop { position: 1.0; color: "#12FFFFFF" }
                            }
                            border.width: 1
                            border.color: "#40FFFFFF"
                        }
                        Glyph {
                            anchors.centerIn: parent
                            name: "infinity"
                            size: 28
                            stroke: 1.9
                            color: "#FFFFFF"
                        }
                    }
                    Item {
                        width: aboutName.implicitWidth
                        height: 46
                        Text {
                            id: aboutName
                            y: 2
                            text: "Aurora Hub"
                            color: Theme.ink
                            font.family: Theme.font
                            font.pixelSize: 19
                            font.weight: Theme.wSemiBold
                            font.letterSpacing: -0.2
                        }
                        Text {
                            y: 28
                            text: "Version 1.0.0  ·  Windows 10 & 11  ·  Qt 6"
                            color: Theme.inkDim
                            font.family: Theme.font
                            font.pixelSize: 12
                            font.weight: Theme.wRegular
                        }
                    }
                }

                Text {
                    y: 62
                    width: parent.width
                    text: "A quiet, glassy macro hub. The macro tabs, aim chart, key map and tuning sheet are rebuilt in Qt Quick with a backdrop that reacts to your pointer."
                    color: Theme.inkMuted
                    font.family: Theme.font
                    font.pixelSize: 13
                    font.weight: Theme.wRegular
                    wrapMode: Text.WordWrap
                    lineHeight: 1.25
                }

                Rectangle {
                    y: 132
                    width: parent.width
                    height: creditsCol.implicitHeight + 36
                    radius: 16
                    antialiasing: true
                    color: "#0BFFFFFF"
                    border.width: 1
                    border.color: "#15FFFFFF"

                    Column {
                        id: creditsCol
                        x: 18
                        y: 18
                        width: parent.width - 36
                        spacing: 0

                        Repeater {
                            model: [
                                { label: "Icons", value: "Lucide — ISC License" },
                                { label: "Typeface", value: "Inter by Rasmus Andersson — SIL OFL 1.1" },
                                { label: "Notices", value: "Dear ImGui (MIT)  ·  JSON for Modern C++ (MIT)" }
                            ]
                            delegate: Item {
                                width: creditsCol.width
                                height: 34
                                Text {
                                    x: 0
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 108
                                    text: modelData.label
                                    color: Theme.inkDim
                                    font.family: Theme.font
                                    font.pixelSize: 12
                                    font.weight: Theme.wMedium
                                }
                                Text {
                                    x: 112
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 112
                                    text: modelData.value
                                    color: Theme.inkSoft
                                    font.family: Theme.font
                                    font.pixelSize: 13
                                    font.weight: Theme.wRegular
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        Rectangle {
                            width: creditsCol.width
                            height: 1
                            color: "#17FFFFFF"
                        }
                        Item { width: 1; height: 14 }
                        Text {
                            width: creditsCol.width
                            text: "Glass effect: PrismGlass by DENZ Automation. All credits: LICENSES.txt"
                            color: Theme.ink
                            font.family: Theme.font
                            font.pixelSize: 13
                            font.weight: Theme.wMedium
                            wrapMode: Text.WordWrap
                        }
                        Item { width: 1; height: 4 }
                        Text {
                            width: creditsCol.width
                            text: "The full license texts for the glass effect, fonts, icons and third-party libraries ship next to Aurora Hub.exe."
                            color: Theme.inkDim
                            font.family: Theme.font
                            font.pixelSize: 12
                            font.weight: Theme.wRegular
                            wrapMode: Text.WordWrap
                            lineHeight: 1.2
                        }
                    }
                }

                Text {
                    y: parent.height - 26
                    width: parent.width
                    text: "Macro execution is not part of this interface build."
                    color: Theme.inkFaint
                    font.family: Theme.font
                    font.pixelSize: 11
                    font.weight: Theme.wRegular
                }
            }
        }
    }
}
