import QtQuick
import AuroraHub

// Centered liquid-glass settings sheet: background, topography colour, glass,
// cursor light, motion speed and glass frost. Controlled by Main.qml.
Item {
    id: root

    property bool open: false
    property Item backdrop: null
    property string backgroundMode: "tame"
    property color topoColor: "#E4E4E4"
    property bool glassSheen: true
    property bool cursorLight: true
    property real cursorStrength: 1.0
    property real motionSpeed: 1.0
    property real tabFrost: 0.35
    property bool colorPickerOpen: false
    property string pauseKey: "F8"
    property string menuKey: ""

    signal closeRequested()
    signal backgroundChosen(string mode)
    signal topoColorChosen(color value)
    signal glassSheenToggled(bool value)
    signal cursorLightToggled(bool value)
    signal cursorStrengthChosen(real value)
    signal motionSpeedChosen(real value)
    signal tabFrostChosen(real value)
    signal hotkeyCaptureRequested(string field)
    signal hotkeyCleared(string field)

    readonly property var bgOptions: [
        { mode: "tame", name: "Tame" },
        { mode: "vivid", name: "Wild" },
        { mode: "fade", name: "Fade" },
        { mode: "waves", name: "Waves" },
        { mode: "plain", name: "Plain" }
    ]

    readonly property var colorPresets: [
        { name: "Silver", hex: "#E4E4E4" },
        { name: "White", hex: "#F4F4F4" },
        { name: "Ash", hex: "#C9C9C9" },
        { name: "Slate", hex: "#A8A8A8" },
        { name: "Graphite", hex: "#8C8C8C" },
        { name: "Charcoal", hex: "#6E6E6E" }
    ]

    function canonicalMode(m) {
        if (m === "topography")
            return "tame"
        if (m === "wild")
            return "vivid"
        return m
    }

    function backgroundDescription(mode) {
        var m = canonicalMode(mode)
        if (m === "vivid")
            return "Dense contour lines with finer detail, like the first build."
        if (m === "fade")
            return "Black, dark grey and grey patches that slowly drift and blend."
        if (m === "waves")
            return "Bold flowing ridges from black to silver that slowly move."
        if (m === "plain")
            return "A quiet, near-black ground with a soft falloff."
        return "Soft contour lines that stay visible and lift under your pointer."
    }

    function colorNear(a, b) {
        return Math.abs(a.r - b.r) < 0.02 && Math.abs(a.g - b.g) < 0.02 && Math.abs(a.b - b.b) < 0.02
    }

    function isPresetActive(hex) {
        return colorNear(root.topoColor, Qt.color(hex))
    }

    function neutralColor(c) {
        var v = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
        return Qt.rgba(v, v, v, 1.0)
    }

    // Global hotkey row: click the key chip to set a key, or press x to remove it.
    component HotkeyRow: Item {
        id: hkRow
        property string label: ""
        property string hint: ""
        property string keyText: ""
        property Item backdrop: null
        readonly property bool hasKey: keyText !== "" && keyText !== "None"
        signal captureRequested()
        signal cleared()

        width: 400
        height: 50

        HoverHandler { id: hkHover; cursorShape: Qt.PointingHandCursor }

        GlassPanel {
            anchors.fill: parent
            radius: 14
            blur: Theme.frost
            backdrop: hkRow.backdrop
            liquid: true
            sweep: false
            hoverSweep: false
            fillTop: "#16FFFFFF"
            fillBottom: "#09FFFFFF"
            borderColor: hkHover.hovered ? "#3AFFFFFF" : "#26FFFFFF"
        }

        Column {
            x: 16
            anchors.verticalCenter: parent.verticalCenter
            width: hkRow.width - 190
            spacing: 2
            Text {
                width: parent.width
                text: hkRow.label
                color: Theme.ink
                font.family: Theme.font
                font.pixelSize: 13
                font.weight: Theme.wMedium
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                text: hkRow.hint
                color: Theme.inkDim
                font.family: Theme.font
                font.pixelSize: 11
                font.weight: Theme.wRegular
                elide: Text.ElideRight
            }
        }

        Item {
            id: keyChip
            anchors.right: hkClear.visible ? hkClear.left : parent.right
            anchors.rightMargin: hkClear.visible ? 8 : 12
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(54, hkKeyTxt.implicitWidth + 26)
            height: 32
            HoverHandler { id: chipHover; cursorShape: Qt.PointingHandCursor }
            Rectangle {
                anchors.fill: parent
                radius: 10
                antialiasing: true
                color: chipHover.hovered ? "#2EFFFFFF" : "#1AFFFFFF"
                border.width: 1
                border.color: chipHover.hovered ? "#6AFFFFFF" : "#30FFFFFF"
                Behavior on color { ColorAnimation { duration: 100 } }
            }
            Text {
                id: hkKeyTxt
                anchors.centerIn: parent
                text: hkRow.hasKey ? hkRow.keyText : "None"
                color: hkRow.hasKey ? Theme.ink : Theme.inkDim
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: Theme.wSemiBold
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: hkRow.captureRequested()
            }
        }

        Item {
            id: hkClear
            visible: hkRow.hasKey
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            width: visible ? 28 : 0
            height: 28
            HoverHandler { id: hkClearHover; cursorShape: Qt.PointingHandCursor }
            Rectangle {
                anchors.fill: parent
                radius: 14
                color: hkClearHover.hovered ? "#26FFFFFF" : "transparent"
                border.width: 1
                border.color: hkClearHover.hovered ? "#4AFFFFFF" : "transparent"
            }
            Glyph {
                anchors.centerIn: parent
                name: "x"
                size: 12
                stroke: 2.0
                color: hkClearHover.hovered ? "#FFFFFF" : Theme.inkSoft
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: hkRow.cleared()
            }
        }
    }

    onOpenChanged: {
        if (!root.open) {
            root.colorPickerOpen = false
        } else {
            // Keep older saved tints neutral (monochrome UI only).
            var g = neutralColor(root.topoColor)
            if (!colorNear(root.topoColor, g))
                root.topoColorChosen(g)
        }
    }

    // ————————————————————————— Scrim —————————————————————————
    Rectangle {
        anchors.fill: parent
        color: "#050505"
        opacity: root.open && Theme.frost > 0.001 ? 0.6 : 0.0
        visible: opacity > 0.001
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
    }
    // Click-outside catcher stays active even when the scrim is fully transparent.
    MouseArea {
        anchors.fill: parent
        enabled: root.open
        onClicked: (mouse) => {
            var px = mouse.x
            var py = mouse.y
            if (px < sheet.x || px > sheet.x + sheet.width || py < sheet.y || py > sheet.y + sheet.height)
                root.closeRequested()
        }
    }

    // ————————————————————————— Sheet —————————————————————————
    GlassPanel {
        id: sheet

        width: Math.min(880, root.width - 48)
        height: Math.min(624, root.height - 32)
        x: (root.width - width) / 2
        y: (root.height - height) / 2 + (root.open ? 0 : 14)
        radius: 24
        blur: Theme.frost
        backdrop: root.backdrop
        shadow: Theme.frost > 0.001
        fillTop: "#8C1A1A1A"
        fillBottom: "#800F0F0F"
        borderColor: "#38FFFFFF"
        liquid: true
        sweep: true
        hoverSweep: false

        opacity: root.open ? 1.0 : 0.0
        visible: opacity > 0.001
        enabled: root.open
        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        // Blank areas of the sheet must not let clicks reach the scrim behind it.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            hoverEnabled: true
            preventStealing: true
            onPressed: (mouse) => { mouse.accepted = true }
            onWheel: (wheel) => { wheel.accepted = true }
        }

        Item {
            id: inner
            x: 30
            y: 24
            width: sheet.width - 60
            height: sheet.height - 48

            // ——— Header ———
            Text {
                id: heading
                x: 0
                y: 0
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
                    antialiasing: true
                    color: closeHover.hovered ? "#1CFFFFFF" : "#0EFFFFFF"
                    border.width: 1
                    border.color: closeHover.hovered ? "#36FFFFFF" : "#20FFFFFF"
                    Behavior on color { ColorAnimation { duration: 130 } }
                    Behavior on border.color { ColorAnimation { duration: 130 } }
                }
                Glyph {
                    anchors.centerIn: parent
                    name: "x"
                    size: 16
                    stroke: 1.8
                    color: closeHover.hovered ? Theme.ink : Theme.inkSoft
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.closeRequested()
                }
            }

            // ——— Content area ———
            Item {
                id: content
                x: 0
                y: 56
                width: parent.width
                height: parent.height - 56

                // ————————— Left column: background —————————
                Item {
                    id: leftCol
                    x: 0
                    y: 0
                    width: 396
                    height: content.height

                    Text {
                        id: bgLabel
                        x: 0
                        y: 0
                        text: "Background"
                        color: Theme.ink
                        font.family: Theme.font
                        font.pixelSize: 13
                        font.weight: Theme.wMedium
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.baseline: bgLabel.baseline
                        text: "The ground behind your macros."
                        color: Theme.inkDim
                        font.family: Theme.font
                        font.pixelSize: 11
                        font.weight: Theme.wRegular
                    }

                    Grid {
                        id: bgGrid
                        x: 0
                        y: 24
                        width: parent.width
                        columns: 2
                        columnSpacing: 12
                        rowSpacing: 12

                        Repeater {
                            model: root.bgOptions
                            delegate: Item {
                                id: bgCard
                                readonly property bool selected: root.canonicalMode(root.backgroundMode) === modelData.mode
                                width: (bgGrid.width - 12) / 2
                                height: 106
                                HoverHandler { id: bgHover; cursorShape: Qt.PointingHandCursor }

                                GlassPanel {
                                    anchors.fill: parent
                                    radius: 14
                                    blur: Theme.frost
                                    backdrop: root.backdrop
                                    liquid: true
                                    sweep: false
                                    hoverSweep: false
                                    borderColor: bgCard.selected ? Theme.alpha(Theme.accent, 0.72)
                                                                 : (bgHover.hovered ? "#40FFFFFF" : "#28FFFFFF")
                                    fillTop: bgCard.selected ? Theme.alpha(Theme.accent, 0.13) : "#18FFFFFF"
                                    fillBottom: bgCard.selected ? Theme.alpha(Theme.accent, 0.04) : "#0BFFFFFF"
                                    Behavior on borderColor { ColorAnimation { duration: 150 } }

                                    BackgroundPreview {
                                        x: 7
                                        y: 7
                                        width: parent.width - 14
                                        height: 62
                                        mode: modelData.mode
                                        tint: root.topoColor
                                    }
                                    Rectangle {
                                        x: 7
                                        y: 7
                                        width: parent.width - 14
                                        height: 62
                                        radius: 10
                                        antialiasing: true
                                        color: "transparent"
                                        border.width: 1
                                        border.color: "#22FFFFFF"
                                    }
                                    Text {
                                        x: 12
                                        y: 78
                                        text: modelData.name
                                        color: bgCard.selected ? Theme.ink : Theme.inkSoft
                                        font.family: Theme.font
                                        font.pixelSize: 13
                                        font.weight: bgCard.selected ? Theme.wSemiBold : Theme.wMedium
                                    }
                                    Rectangle {
                                        x: parent.width - 32
                                        y: 76
                                        width: 20
                                        height: 20
                                        radius: 10
                                        antialiasing: true
                                        color: bgCard.selected ? Theme.accent : "transparent"
                                        border.width: 1
                                        border.color: bgCard.selected ? Theme.alpha(Theme.accent, 0.9) : "#40FFFFFF"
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
                                        onClicked: {
                                            root.colorPickerOpen = false
                                            root.backgroundChosen(modelData.mode)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        y: bgGrid.y + bgGrid.height + 10
                        width: parent.width
                        text: root.backgroundDescription(root.backgroundMode)
                        color: Theme.inkMuted
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Theme.wRegular
                        wrapMode: Text.WordWrap
                        lineHeight: 1.2
                    }
                }

                // ————————— Right column: mode, colour, glass controls —————————
                Item {
                    id: rightCol
                    x: 420
                    y: 0
                    width: 400
                    height: content.height

                    // Topography colour
                    Text {
                        id: colorLabel
                        x: 0
                        y: 0
                        text: "Topography colour"
                        color: Theme.ink
                        font.family: Theme.font
                        font.pixelSize: 13
                        font.weight: Theme.wMedium
                    }
                    Text {
                        x: 0
                        y: 19
                        width: parent.width
                        text: "Sets the contour lines and the light around your pointer."
                        color: Theme.inkDim
                        font.family: Theme.font
                        font.pixelSize: 11
                        font.weight: Theme.wRegular
                        elide: Text.ElideRight
                    }

                    Item {
                        id: colorRow
                        x: 0
                        y: 40
                        width: parent.width
                        height: 28

                        Row {
                            id: presetRow
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 9

                            Repeater {
                                model: root.colorPresets
                                delegate: Item {
                                    id: presetDot
                                    readonly property bool active: root.isPresetActive(modelData.hex)
                                    width: 24
                                    height: 24
                                    HoverHandler { id: dotHover; cursorShape: Qt.PointingHandCursor }

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: parent.width + 4
                                        height: width
                                        radius: width / 2
                                        antialiasing: true
                                        color: "transparent"
                                        border.width: presetDot.active ? 1.5 : 1
                                        border.color: presetDot.active ? Theme.accent
                                                      : (dotHover.hovered ? "#66FFFFFF" : "transparent")
                                        Behavior on border.color { ColorAnimation { duration: 120 } }
                                    }
                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 18
                                        height: 18
                                        radius: 9
                                        antialiasing: true
                                        color: modelData.hex
                                        border.width: 1
                                        border.color: "#40FFFFFF"
                                    }
                                    Rectangle {
                                        x: 6
                                        y: 5
                                        width: 12
                                        height: 4
                                        radius: 2
                                        color: "#38FFFFFF"
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            root.colorPickerOpen = false
                                            root.topoColorChosen(Qt.color(modelData.hex))
                                        }
                                    }
                                }
                            }
                        }

                        // Custom colour pill.
                        Item {
                            id: customBtn
                            anchors.left: presetRow.right
                            anchors.leftMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            width: customRow.implicitWidth + 24
                            height: 28
                            HoverHandler { id: customHover; cursorShape: Qt.PointingHandCursor }

                            Rectangle {
                                anchors.fill: parent
                                radius: 14
                                antialiasing: true
                                color: root.colorPickerOpen ? Theme.alpha(Theme.accent, 0.16)
                                       : (customHover.hovered ? "#1AFFFFFF" : "#0FFFFFFF")
                                border.width: 1
                                border.color: root.colorPickerOpen ? Theme.alpha(Theme.accent, 0.7)
                                               : (customHover.hovered ? "#3AFFFFFF" : "#1FFFFFFF")
                                Behavior on color { ColorAnimation { duration: 130 } }
                                Behavior on border.color { ColorAnimation { duration: 130 } }
                            }
                            Row {
                                id: customRow
                                anchors.centerIn: parent
                                spacing: 6

                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 14
                                    height: 14
                                    radius: 4
                                    antialiasing: true
                                    gradient: Gradient {
                                        orientation: Gradient.Horizontal
                                        GradientStop { position: 0.0; color: "#F4F4F4" }
                                        GradientStop { position: 0.35; color: "#C9C9C9" }
                                        GradientStop { position: 0.65; color: "#8C8C8C" }
                                        GradientStop { position: 1.0; color: "#4A4A4A" }
                                    }
                                    border.width: 1
                                    border.color: "#55FFFFFF"
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Custom"
                                    color: root.colorPickerOpen ? Theme.ink : Theme.inkSoft
                                    font.family: Theme.font
                                    font.pixelSize: 12
                                    font.weight: Theme.wMedium
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.colorPickerOpen = !root.colorPickerOpen
                            }
                        }
                    }

                    // ——— Glass and light controls: 2 x 3 frosted cells ———
                    Text {
                        id: glassLabel
                        x: 0
                        y: 86
                        text: "Glass & light"
                        color: Theme.ink
                        font.family: Theme.font
                        font.pixelSize: 13
                        font.weight: Theme.wMedium
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.baseline: glassLabel.baseline
                        text: "Frost blurs every panel evenly."
                        color: Theme.inkDim
                        font.family: Theme.font
                        font.pixelSize: 11
                        font.weight: Theme.wRegular
                    }
                    Item {
                        id: controls
                        x: 0
                        y: 108
                        width: parent.width
                        height: 190

                        // Light sweeps (toggle).
                        GlassPanel {
                            x: 0
                            y: 0
                            width: (controls.width - 8) / 2
                            height: 58
                            radius: 14
                            blur: Theme.frost
                            backdrop: root.backdrop
                            liquid: true
                            sweep: false
                            hoverSweep: false
                            fillTop: "#16FFFFFF"
                            fillBottom: "#09FFFFFF"
                            borderColor: "#26FFFFFF"

                            Item {
                                x: 12
                                anchors.verticalCenter: parent.verticalCenter
                                width: 26
                                height: 26
                                Rectangle {
                                    anchors.fill: parent
                                    radius: 8
                                    color: "#14FFFFFF"
                                    border.width: 1
                                    border.color: "#1FFFFFFF"
                                }
                                Glyph {
                                    anchors.centerIn: parent
                                    name: "sparkles"
                                    size: 14
                                    stroke: 1.8
                                    color: Theme.inkSoft
                                }
                            }
                            Text {
                                x: 46
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Light sweeps"
                                color: Theme.ink
                                font.family: Theme.font
                                font.pixelSize: 13
                                font.weight: Theme.wMedium
                            }
                            ToggleSwitch {
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                checked: root.glassSheen
                                onToggled: (value) => root.glassSheenToggled(value)
                            }
                        }

                        // Cursor light (toggle).
                        GlassPanel {
                            x: (controls.width - 8) / 2 + 8
                            y: 0
                            width: (controls.width - 8) / 2
                            height: 58
                            radius: 14
                            blur: Theme.frost
                            backdrop: root.backdrop
                            liquid: true
                            sweep: false
                            hoverSweep: false
                            fillTop: "#16FFFFFF"
                            fillBottom: "#09FFFFFF"
                            borderColor: "#26FFFFFF"

                            Item {
                                x: 12
                                anchors.verticalCenter: parent.verticalCenter
                                width: 26
                                height: 26
                                Rectangle {
                                    anchors.fill: parent
                                    radius: 8
                                    color: "#14FFFFFF"
                                    border.width: 1
                                    border.color: "#1FFFFFFF"
                                }
                                Glyph {
                                    anchors.centerIn: parent
                                    name: "sun-moon"
                                    size: 14
                                    stroke: 1.8
                                    color: Theme.inkSoft
                                }
                            }
                            Text {
                                x: 46
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Cursor light"
                                color: Theme.ink
                                font.family: Theme.font
                                font.pixelSize: 13
                                font.weight: Theme.wMedium
                            }
                            ToggleSwitch {
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                checked: root.cursorLight
                                onToggled: (value) => root.cursorLightToggled(value)
                            }
                        }

                        // Cursor light strength (slider, 0..100%).
                        GlassPanel {
                            id: strengthCell
                            x: 0
                            y: 66
                            width: (controls.width - 8) / 2
                            height: 58
                            radius: 14
                            blur: Theme.frost
                            backdrop: root.backdrop
                            liquid: true
                            sweep: false
                            hoverSweep: false
                            fillTop: "#16FFFFFF"
                            fillBottom: "#09FFFFFF"
                            borderColor: "#26FFFFFF"
                            opacity: root.cursorLight ? 1.0 : 0.45
                            Behavior on opacity { NumberAnimation { duration: 140 } }

                            Item {
                                x: 12
                                y: 16
                                width: 26
                                height: 26
                                Rectangle {
                                    anchors.fill: parent
                                    radius: 8
                                    color: "#14FFFFFF"
                                    border.width: 1
                                    border.color: "#1FFFFFFF"
                                }
                                Glyph {
                                    anchors.centerIn: parent
                                    name: "orbit"
                                    size: 14
                                    stroke: 1.8
                                    color: Theme.inkSoft
                                }
                            }
                            Text {
                                x: 46
                                y: 9
                                text: "Cursor strength"
                                color: Theme.ink
                                font.family: Theme.font
                                font.pixelSize: 12
                                font.weight: Theme.wMedium
                            }
                            MiniSlider {
                                id: cursorSlider
                                x: 46
                                y: 31
                                width: 82
                                from: 0.1
                                to: 1.0
                                step: 0.05
                                value: root.cursorStrength
                                onEdited: (v) => root.cursorStrengthChosen(v)
                            }
                            Text {
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                y: 31
                                width: 38
                                horizontalAlignment: Text.AlignRight
                                text: Math.round(cursorSlider.visualValue * 100) + "%"
                                color: Theme.inkSoft
                                font.family: Theme.font
                                font.pixelSize: 11
                                font.weight: Theme.wMedium
                                font.features: ({ "tnum": 1 })
                            }
                        }

                        // Motion speed (slider, 0.25..3.0).
                        GlassPanel {
                            id: speedCell
                            x: (controls.width - 8) / 2 + 8
                            y: 66
                            width: (controls.width - 8) / 2
                            height: 58
                            radius: 14
                            blur: Theme.frost
                            backdrop: root.backdrop
                            liquid: true
                            sweep: false
                            hoverSweep: false
                            fillTop: "#16FFFFFF"
                            fillBottom: "#09FFFFFF"
                            borderColor: "#26FFFFFF"

                            Item {
                                x: 12
                                y: 16
                                width: 26
                                height: 26
                                Rectangle {
                                    anchors.fill: parent
                                    radius: 8
                                    color: "#14FFFFFF"
                                    border.width: 1
                                    border.color: "#1FFFFFFF"
                                }
                                Glyph {
                                    anchors.centerIn: parent
                                    name: "move-vertical"
                                    size: 14
                                    stroke: 1.8
                                    color: Theme.inkSoft
                                }
                            }
                            Text {
                                x: 46
                                y: 9
                                text: "Motion speed"
                                color: Theme.ink
                                font.family: Theme.font
                                font.pixelSize: 12
                                font.weight: Theme.wMedium
                            }
                            MiniSlider {
                                id: speedSlider
                                x: 46
                                y: 31
                                width: 82
                                from: 0.25
                                to: 3.0
                                step: 0.05
                                value: root.motionSpeed
                                onEdited: (v) => root.motionSpeedChosen(v)
                            }
                            Text {
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                y: 31
                                width: 38
                                horizontalAlignment: Text.AlignRight
                                text: speedSlider.visualValue.toFixed(2) + "\u00D7"
                                color: Theme.inkSoft
                                font.family: Theme.font
                                font.pixelSize: 11
                                font.weight: Theme.wMedium
                                font.features: ({ "tnum": 1 })
                            }
                        }

                        // Glass frost (slider, 0..100%).
                        GlassPanel {
                            id: frostCell
                            x: 0
                            y: 132
                            width: (controls.width - 8) / 2
                            height: 58
                            radius: 14
                            blur: Theme.frost
                            backdrop: root.backdrop
                            liquid: true
                            sweep: false
                            hoverSweep: false
                            fillTop: "#16FFFFFF"
                            fillBottom: "#09FFFFFF"
                            borderColor: "#26FFFFFF"

                            Item {
                                x: 12
                                y: 16
                                width: 26
                                height: 26
                                Rectangle {
                                    anchors.fill: parent
                                    radius: 8
                                    color: "#14FFFFFF"
                                    border.width: 1
                                    border.color: "#1FFFFFFF"
                                }
                                Glyph {
                                    anchors.centerIn: parent
                                    name: "layers"
                                    size: 14
                                    stroke: 1.8
                                    color: Theme.inkSoft
                                }
                            }
                            Text {
                                x: 46
                                y: 9
                                text: "Glass frost"
                                color: Theme.ink
                                font.family: Theme.font
                                font.pixelSize: 12
                                font.weight: Theme.wMedium
                            }
                            MiniSlider {
                                id: frostSlider
                                x: 46
                                y: 31
                                width: 82
                                from: 0.0
                                to: 1.0
                                step: 0.05
                                value: root.tabFrost
                                onEdited: (v) => root.tabFrostChosen(v)
                            }
                            Text {
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                y: 31
                                width: 38
                                horizontalAlignment: Text.AlignRight
                                text: Math.round(frostSlider.visualValue * 100) + "%"
                                color: Theme.inkSoft
                                font.family: Theme.font
                                font.pixelSize: 11
                                font.weight: Theme.wMedium
                                font.features: ({ "tnum": 1 })
                            }
                        }
                    }

                    // ——— Hotkeys ———
                    Text {
                        id: hotkeyLabel
                        x: 0
                        y: 312
                        text: "Hotkeys"
                        color: Theme.ink
                        font.family: Theme.font
                        font.pixelSize: 13
                        font.weight: Theme.wMedium
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.baseline: hotkeyLabel.baseline
                        text: "Work while the game has focus."
                        color: Theme.inkDim
                        font.family: Theme.font
                        font.pixelSize: 11
                        font.weight: Theme.wRegular
                    }
                    HotkeyRow {
                        x: 0
                        y: 338
                        width: parent.width
                        backdrop: root.backdrop
                        label: "Pause macros"
                        hint: "Start or pause every macro"
                        keyText: root.pauseKey
                        onCaptureRequested: root.hotkeyCaptureRequested("pauseKey")
                        onCleared: root.hotkeyCleared("pauseKey")
                    }
                    HotkeyRow {
                        x: 0
                        y: 396
                        width: parent.width
                        backdrop: root.backdrop
                        label: "Toggle menu"
                        hint: "Show or hide the Aurora Hub window"
                        keyText: root.menuKey
                        onCaptureRequested: root.hotkeyCaptureRequested("menuKey")
                        onCleared: root.hotkeyCleared("menuKey")
                    }
                }

                // Click anywhere outside the custom picker to close it.
                MouseArea {
                    x: 0
                    y: 0
                    width: content.width
                    height: content.height
                    z: 5
                    visible: root.colorPickerOpen
                    enabled: root.colorPickerOpen
                    hoverEnabled: true
                    onClicked: root.colorPickerOpen = false
                }

                // Custom colour flyout (overlays the right column so nothing shifts).
                GlassPanel {
                    id: pickerFlyout
                    z: 10
                    x: 512
                    y: 78
                    width: 308
                    height: 226
                    radius: 16
                    blur: Theme.frost
                    backdrop: root.backdrop
                    shadow: Theme.frost > 0.001
                    fillTop: "#B31E1E1E"
                    fillBottom: "#B3121212"
                    borderColor: "#38FFFFFF"
                    liquid: true
                    sweep: false
                    hoverSweep: false

                    opacity: root.colorPickerOpen ? 1.0 : 0.0
                    visible: opacity > 0.001
                    enabled: root.colorPickerOpen
                    Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.AllButtons
                        onPressed: (mouse) => { mouse.accepted = true }
                    }

                    Text {
                        x: 16
                        y: 15
                        text: "Custom colour"
                        color: Theme.inkSoft
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Theme.wMedium
                    }
                    Item {
                        id: flyoutClose
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        y: 10
                        width: 26
                        height: 26
                        HoverHandler { id: flyHover; cursorShape: Qt.PointingHandCursor }
                        Rectangle {
                            anchors.fill: parent
                            radius: 13
                            color: flyHover.hovered ? "#1CFFFFFF" : "transparent"
                            border.width: 1
                            border.color: flyHover.hovered ? "#2EFFFFFF" : "transparent"
                        }
                        Glyph {
                            anchors.centerIn: parent
                            name: "x"
                            size: 13
                            stroke: 1.9
                            color: Theme.inkSoft
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.colorPickerOpen = false
                        }
                    }

                    ColorPicker {
                        id: picker
                        x: 14
                        y: 40
                        width: parent.width - 28
                        height: 172
                        color: root.topoColor
                        onPicked: (value) => root.topoColorChosen(value)
                    }
                }
            }
        }
    }
}
