import QtQuick
import AuroraHub
import QtQuick.Window
import QtQuick.Effects
import QtQuick.Dialogs

// Aurora Hub Setup — the matching installer window.
// Root object when aurora_hub.exe runs with --setup --payload <dir>.
// Three steps (welcome / copying / done) plus an error step, in the same glass shell as Main.
Window {
    id: root

    visible: true
    width: 860
    height: 580
    minimumWidth: 860
    minimumHeight: 580
    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"
    title: "Aurora Hub Setup"

    readonly property real outer: 0

    // ——————————————— Installer state ———————————————
    property int step: 0                 // 0 welcome, 1 progress, 2 done, 3 error
    property bool stepBack: false        // direction of the last step change
    property bool ready: false           // suppresses step animation before the first frame
    property string targetDir: ""
    property bool desktopShortcut: true
    property bool launchAfter: true
    property real fraction: 0
    property string currentFile: ""
    property real copiedBytes: 0
    property real totalBytes: 0
    property string errorText: ""
    property bool installOk: false
    property bool qa: false
    property bool launchHandled: false
    property bool copyNote: false
    property bool keepSettings: true
    property bool hadConfig: false
    readonly property string settingsOutcome: !root.keepSettings ? "Cleared" : (root.hadConfig ? "Kept" : "Default")

    // Smoothly counted fraction drives the big percent number, so digits never jump.
    // A short timer eases it toward `fraction` (clean counting, never snaps).
    property real shownFraction: 0
    readonly property int percent: Math.round(Math.max(0.0, Math.min(1.0, shownFraction)) * 100)

    Timer {
        id: countTimer
        interval: 16
        repeat: true
        running: root.visible && root.step === 1
        onTriggered: {
            var target = Math.max(0.0, Math.min(1.0, root.fraction))
            var diff = target - root.shownFraction
            if (Math.abs(diff) < 0.0004) {
                if (root.shownFraction !== target)
                    root.shownFraction = target
                return
            }
            if (target >= 1.0 && diff < 0.005) {
                root.shownFraction = target
                return
            }
            root.shownFraction = root.shownFraction + diff * 0.16
        }
    }
    readonly property bool payloadOk: Setup.payloadDir !== "" && Setup.payloadBytes > 0
    readonly property bool targetWritable: root.qa ? true : (root.targetDir !== "" && Setup.dirIsWritable(root.targetDir))
    readonly property bool canInstall: root.targetDir !== "" && root.targetWritable && (root.payloadOk || root.qa)
    readonly property bool helperDanger: (!root.payloadOk && !root.qa) || !root.targetWritable
    readonly property string helperText: {
        if (!root.payloadOk && !root.qa)
            return "Setup files are missing. Run AuroraHub-Setup.exe again."
        if (!root.targetWritable)
            return "This folder can’t be written to. Pick another folder."
        return "Installs for your account. No admin rights needed."
    }
    readonly property string diskText: {
        if (!root.payloadOk)
            return "Setup files are missing. Run AuroraHub-Setup.exe again."
        var need = Setup.humanBytes(Setup.payloadBytes)
        if (root.targetDir === "")
            return "Needs " + need
        return "Needs " + need + "  ·  " + Setup.humanBytes(Setup.freeBytes(root.targetDir)) + " free on this drive"
    }

    // ——————————————— Helpers ———————————————
    function localPath(u) {
        var s = u.toString()
        if (s.indexOf("file://") === 0)
            s = s.substring(7)
        try {
            s = decodeURIComponent(s)
        } catch (e) {
        }
        if (Setup.windows) {
            if (s.length > 2 && s.charAt(0) === "/" && s.charAt(2) === ":")
                s = s.substring(1)
            s = s.replace(/\//g, "\\")
        }
        return s
    }
    function folderUrl(p) {
        var s = p
        if (!Setup.windows)
            return "file://" + (s.charAt(0) === "/" ? s : "/" + s)
        s = s.replace(/\\/g, "/")
        if (s.charAt(0) !== "/")
            s = "/" + s
        return "file://" + s
    }

    function startInstall() {
        if (!root.canInstall)
            return
        root.errorText = ""
        root.fraction = 0
        root.shownFraction = 0
        root.copiedBytes = 0
        root.totalBytes = Setup.payloadBytes > 0 ? Setup.payloadBytes : 88000000
        root.currentFile = ""
        root.installOk = false
        root.stepBack = false
        root.hadConfig = root.qa ? false : Setup.hasExistingConfig()
        root.step = 1
        if (!root.qa)
            Setup.install(root.targetDir, root.desktopShortcut, root.launchAfter, root.keepSettings)
    }
    function cancelWelcome() {
        if (!root.qa)
            Setup.quitApp()
    }
    function cancelCopy() {
        if (root.qa) {
            root.fraction = 0
            root.copiedBytes = 0
            root.currentFile = ""
            root.stepBack = true
            root.step = 0
            return
        }
        Setup.cancel()
    }
    function openInstallFolder() {
        if (!root.qa)
            Setup.openFolder(root.targetDir)
    }
    function finishSetup() {
        if (root.qa)
            return
        root.launchHandled = true
        if (root.launchAfter)
            Setup.launchApp(root.targetDir)
        Setup.quitApp()
    }
    function requestClose() {
        if (root.step === 1 && !root.qa) {
            root.copyNote = true
            noteTimer.restart()
            return
        }
        if (root.installOk && root.launchAfter && !root.qa && !root.launchHandled) {
            root.launchHandled = true
            Setup.launchApp(root.targetDir)
        }
        if (!root.qa)
            Setup.quitApp()
    }
    function applyQa() {
        var mode = App.qaMode
        if (!mode || mode.indexOf("installer") !== 0)
            return
        root.qa = true
        var p = mode.split(":")
        if (p[1] === "progress") {
            var f = p[2] !== undefined ? Number(p[2]) : 0.5
            if (!(f >= 0))
                f = 0
            root.fraction = Math.max(0, Math.min(1, f))
            root.shownFraction = root.fraction
            root.totalBytes = Setup.payloadBytes > 0 ? Setup.payloadBytes : 88000000
            root.copiedBytes = root.fraction * root.totalBytes
            root.currentFile = "Qt6Quick.dll"
            root.step = 1
        } else if (p[1] === "done") {
            root.installOk = true
            root.totalBytes = Setup.payloadBytes
            root.fraction = 1
            root.shownFraction = 1
            root.copiedBytes = root.totalBytes
            root.desktopShortcut = true
            root.hadConfig = false
            root.keepSettings = true
            root.targetDir = Setup.defaultTargetDir
            root.step = 2
        } else {
            root.step = 0
        }
        // Deterministic, flattering pointer light for review captures.
        bg.lightX = 0.72
        bg.lightY = 0.30
        bg.lightStrength = 0.85
    }

    Component.onCompleted: {
        root.totalBytes = Setup.payloadBytes
        root.hadConfig = Setup.hasExistingConfig()
        applyQa()
        root.targetDir = Setup.defaultTargetDir
        root.ready = true
        fadeIn.restart()
    }

    onStepChanged: {
        if (!root.ready)
            return
        stepLayer.x = 0
        stepLayer.opacity = 0
        fadeIn.restart()
    }

    onClosing: (close) => {
        if (root.step === 1 && !root.qa)
            Setup.cancel()
        if (root.installOk && root.launchAfter && !root.qa && !root.launchHandled) {
            root.launchHandled = true
            Setup.launchApp(root.targetDir)
        }
    }

    // ——————————————— Step transition animations ———————————————
    NumberAnimation {
        id: fadeIn
        target: stepLayer
        property: "opacity"
        to: 1
        duration: 140
        easing.type: Easing.OutCubic
    }

    Timer {
        id: noteTimer
        interval: 2400
        onTriggered: root.copyNote = false
    }

    // ——————————————— Controller wiring ———————————————
    Connections {
        target: Setup
        function onProgress(f, file, bytes) {
            if (root.qa)
                return
            root.fraction = Math.max(0, Math.min(1, f))
            root.currentFile = file
            root.copiedBytes = bytes
        }
        function onFinished(ok, message) {
            if (root.qa)
                return
            if (ok) {
                root.installOk = true
                root.fraction = 1
                root.copiedBytes = root.totalBytes
                root.stepBack = false
                root.step = 2
            } else if (message === "Setup was canceled.") {
                root.installOk = false
                root.fraction = 0
                root.copiedBytes = 0
                root.currentFile = ""
                root.stepBack = true
                root.step = 0
            } else {
                root.errorText = message
                root.stepBack = false
                root.step = 3
            }
        }
    }

    FolderDialog {
        id: folderDialog
        title: "Install location"
        currentFolder: root.folderUrl(root.targetDir !== "" ? root.targetDir : Setup.defaultTargetDir)
        onAccepted: {
            var picked = root.localPath(selectedFolder)
            if (picked !== "")
                root.targetDir = picked
        }
    }

    // ——————————————— Frame ———————————————
    Item {
        id: frame
        anchors.fill: parent

        // Window card: floats alone with slight rounded edges.
        Rectangle {
            id: card
            x: root.outer
            y: root.outer
            width: root.width - root.outer * 2
            height: root.height - root.outer * 2
            radius: 16
            antialiasing: true
            color: Theme.ground
        }

        Backdrop {
            id: bg
            x: card.x
            y: card.y
            width: card.width
            height: card.height
            mode: "tame"
            cursorLight: true
            lineColor: Theme.topoInk
            cornerRadius: card.radius
            motion: true
        }

        // Setup has no Main.qml, so it drives the shared clock itself.
        // This makes the topography drift while the installer is open.
        Timer {
            interval: 42
            repeat: true
            running: root.visible
            onTriggered: {
                var c = Theme.clock + 0.042
                if (c >= 7200)
                    c -= 7200
                Theme.clock = c
            }
        }

        // Thin glass rim around the card.
        Rectangle {
            x: card.x
            y: card.y
            width: card.width
            height: card.height
            radius: card.radius
            antialiasing: true
            color: "transparent"
            border.width: 1
            border.color: "#26FFFFFF"
        }

        // Pointer light: follows the pointer and only lights the ground.
        HoverHandler {
            id: pointerHover
            onPointChanged: {
                var p = point.position
                bg.lightX = Math.max(0.0, Math.min(1.0, (p.x - card.x) / card.width))
                bg.lightY = Math.max(0.0, Math.min(1.0, (p.y - card.y) / card.height))
            }
            onHoveredChanged: {
                if (!root.qa)
                    bg.lightStrength = pointerHover.hovered ? 1.0 : 0.0
            }
        }

        // ——————————————— Title bar ———————————————
        Item {
            id: titleBar
            x: card.x
            y: card.y
            width: card.width
            height: 50
            z: 20

            MouseArea {
                x: 0
                y: 0
                width: parent.width - rightControls.width - 28
                height: parent.height
                acceptedButtons: Qt.LeftButton
                onPressed: App.startSystemMove(root)
            }

            Row {
                x: 20
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                Image {
                    width: 22
                    height: 22
                    anchors.verticalCenter: parent.verticalCenter
                    source: "qrc:/assets/icons/app-64.png"
                    sourceSize.width: 44
                    sourceSize.height: 44
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Aurora Hub Setup"
                    color: Theme.ink
                    font.family: Theme.font
                    font.pixelSize: 13
                    font.weight: Theme.wSemiBold
                    font.letterSpacing: -0.1
                }
            }

            Row {
                id: rightControls
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                // Minimize.
                Item {
                    width: 34
                    height: 34
                    HoverHandler { id: minHover; cursorShape: Qt.PointingHandCursor }
                    Rectangle {
                        anchors.fill: parent
                        radius: 17
                        color: "#FFFFFF"
                        opacity: minHover.hovered ? 0.08 : 0.0
                        Behavior on opacity { NumberAnimation { duration: 140 } }
                    }
                    Glyph {
                        anchors.centerIn: parent
                        name: "minus"
                        size: 16
                        stroke: 1.6
                        color: "#E9E9E9"
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: App.minimizeWindow(root)
                    }
                }

                // Close.
                Item {
                    width: 34
                    height: 34
                    HoverHandler { id: closeHover; cursorShape: Qt.PointingHandCursor }
                    Rectangle {
                        anchors.fill: parent
                        radius: 17
                        color: "#FFFFFF"
                        opacity: closeHover.hovered ? 0.08 : 0.0
                        Behavior on opacity { NumberAnimation { duration: 140 } }
                    }
                    Glyph {
                        anchors.centerIn: parent
                        name: "x"
                        size: 17
                        stroke: 1.6
                        color: "#E9E9E9"
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.requestClose()
                    }
                }
            }
        }

        // ——————————————— Content ———————————————
        Item {
            id: content
            x: card.x + 44
            y: card.y + 50
            width: card.width - 88
            height: card.height - 50

            Item {
                id: stepLayer
                anchors.fill: parent
                opacity: 0.0

                // ——————————————————————— Step 0 · Welcome ———————————————————————
                Item {
                    anchors.fill: parent
                    visible: root.step === 0

                    // Hero: icon, title, version, subtitle.
                    Item {
                        id: hero
                        x: 0
                        y: 16
                        width: parent.width
                        height: 108

                        Item {
                            id: heroIcon
                            x: 0
                            y: 0
                            width: 84
                            height: 84

                            Rectangle {
                                id: heroGlowSrc
                                anchors.centerIn: parent
                                width: 60
                                height: 60
                                radius: 30
                                color: Theme.accent
                                opacity: 0.34
                                visible: false
                                layer.enabled: true
                            }
                            MultiEffect {
                                source: heroGlowSrc
                                anchors.fill: heroGlowSrc
                                blurEnabled: true
                                blur: 1.0
                                blurMax: 40
                                autoPaddingEnabled: true
                                saturation: 0.2
                            }
                            Image {
                                anchors.centerIn: parent
                                width: 84
                                height: 84
                                source: "qrc:/assets/icons/app-256.png"
                                sourceSize.width: 168
                                sourceSize.height: 168
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                                mipmap: true
                            }
                        }

                        Column {
                            x: 106
                            y: 2
                            width: parent.width - 106

                            Text {
                                text: "Install Aurora Hub"
                                color: Theme.ink
                                font.family: Theme.font
                                font.pixelSize: 28
                                font.weight: Theme.wSemiBold
                                font.letterSpacing: -0.4
                            }
                            Item { width: 1; height: 8 }
                            Text {
                                text: Setup.windows ? "Version " + App.version + "  ·  Windows 10 & 11  ·  Qt 6" : "Version " + App.version + "  ·  Qt 6"
                                color: Theme.inkDim
                                font.family: Theme.font
                                font.pixelSize: 13
                                font.weight: Theme.wRegular
                            }
                            Item { width: 1; height: 10 }
                            Text {
                                width: Math.min(parent.width, 560)
                                text: "A glass macro hub for Windows 10 & 11. Setup copies the app and adds shortcuts."
                                color: Theme.inkMuted
                                font.family: Theme.font
                                font.pixelSize: 13
                                font.weight: Theme.wRegular
                                wrapMode: Text.WordWrap
                                lineHeight: 1.22
                            }
                        }
                    }

                    // Options card.
                    GlassPanel {
                        id: optionsCard
                        x: 0
                        y: 128
                        width: parent.width
                        height: 252
                        radius: 18
                        blur: 0.55
                        backdrop: bg
                        fillTop: "#16FFFFFF"
                        fillBottom: "#0AFFFFFF"
                        borderColor: "#2AFFFFFF"

                        Text {
                            x: 20
                            y: 16
                            text: "Install location"
                            color: Theme.inkDim
                            font.family: Theme.font
                            font.pixelSize: 12
                            font.weight: Theme.wMedium
                        }

                        // Path field.
                        Rectangle {
                            id: pathField
                            x: 20
                            y: 38
                            width: optionsCard.width - 40 - 10 - browseBtn.width
                            height: 40
                            radius: 12
                            antialiasing: true
                            color: "#0DFFFFFF"
                            border.width: 1
                            border.color: pathInput.activeFocus ? Theme.alpha(Theme.accent, 0.65)
                                          : (fieldHover.hovered ? "#33FFFFFF" : "#1FFFFFFF")
                            Behavior on border.color { ColorAnimation { duration: 140 } }

                            HoverHandler { id: fieldHover }

                            TextInput {
                                id: pathInput
                                x: 12
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 24
                                height: implicitHeight
                                color: Theme.ink
                                selectionColor: Theme.alpha(Theme.accent, 0.35)
                                selectedTextColor: "#FFFFFF"
                                font.family: Theme.font
                                font.pixelSize: 13
                                font.weight: Theme.wRegular
                                selectByMouse: true
                                clip: true
                                text: root.targetDir
                                onTextEdited: root.targetDir = text
                                onEditingFinished: {
                                    var t = text.trim()
                                    if (t !== "")
                                        root.targetDir = t
                                    text = root.targetDir
                                }
                            }
                            Text {
                                visible: pathInput.text === ""
                                x: 12
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 24
                                text: "Choose a folder"
                                color: Theme.inkDim
                                font.family: Theme.font
                                font.pixelSize: 13
                                font.weight: Theme.wRegular
                                elide: Text.ElideRight
                            }
                        }

                        Connections {
                            target: root
                            function onTargetDirChanged() {
                                if (!pathInput.activeFocus && pathInput.text !== root.targetDir)
                                    pathInput.text = root.targetDir
                            }
                        }

                        PillButton {
                            id: browseBtn
                            anchors.right: parent.right
                            anchors.rightMargin: 20
                            anchors.verticalCenter: pathField.verticalCenter
                            compact: true
                            primary: false
                            text: "Browse…"
                            onClicked: folderDialog.open()
                        }

                        // Helper line under the field.
                        Text {
                            x: 20
                            y: 86
                            width: optionsCard.width - 40
                            text: root.helperText
                            color: root.helperDanger ? Theme.inkSoft : Theme.inkFaint
                            font.family: Theme.font
                            font.pixelSize: 12
                            font.weight: Theme.wRegular
                            elide: Text.ElideRight
                        }

                        // Checkbox: desktop shortcut.
                        Item {
                            id: checkShortcut
                            x: 20
                            y: 122
                            width: optionsCard.width - 40
                            height: 34
                            HoverHandler { id: shortcutHover; cursorShape: Qt.PointingHandCursor }

                            Rectangle {
                                x: 0
                                anchors.verticalCenter: parent.verticalCenter
                                width: 20
                                height: 20
                                radius: 6
                                antialiasing: true
                                color: root.desktopShortcut ? Theme.accent : "#10FFFFFF"
                                border.width: 1
                                border.color: root.desktopShortcut ? "#80FFFFFF"
                                              : (shortcutHover.hovered ? "#4DFFFFFF" : "#2BFFFFFF")
                                Behavior on color { ColorAnimation { duration: 150 } }
                                Behavior on border.color { ColorAnimation { duration: 150 } }
                                Glyph {
                                    anchors.centerIn: parent
                                    visible: root.desktopShortcut
                                    name: "check"
                                    size: 14
                                    stroke: 2.4
                                    color: Theme.accentInk
                                }
                            }
                            Text {
                                x: 32
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Add a desktop shortcut"
                                color: shortcutHover.hovered ? Theme.ink : Theme.inkSoft
                                font.family: Theme.font
                                font.pixelSize: 13
                                font.weight: Theme.wMedium
                                Behavior on color { ColorAnimation { duration: 130 } }
                            }
                            Text {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: "A Start menu shortcut is always added."
                                color: Theme.inkMuted
                                font.family: Theme.font
                                font.pixelSize: 11
                                font.weight: Theme.wRegular
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.desktopShortcut = !root.desktopShortcut
                            }
                        }

                        // Checkbox: launch after setup.
                        Item {
                            id: checkLaunch
                            x: 20
                            y: 152
                            width: optionsCard.width - 40
                            height: 34
                            HoverHandler { id: launchHover; cursorShape: Qt.PointingHandCursor }

                            Rectangle {
                                x: 0
                                anchors.verticalCenter: parent.verticalCenter
                                width: 20
                                height: 20
                                radius: 6
                                antialiasing: true
                                color: root.launchAfter ? Theme.accent : "#10FFFFFF"
                                border.width: 1
                                border.color: root.launchAfter ? "#80FFFFFF"
                                              : (launchHover.hovered ? "#4DFFFFFF" : "#2BFFFFFF")
                                Behavior on color { ColorAnimation { duration: 150 } }
                                Behavior on border.color { ColorAnimation { duration: 150 } }
                                Glyph {
                                    anchors.centerIn: parent
                                    visible: root.launchAfter
                                    name: "check"
                                    size: 14
                                    stroke: 2.4
                                    color: Theme.accentInk
                                }
                            }
                            Text {
                                x: 32
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Start Aurora Hub after setup"
                                color: launchHover.hovered ? Theme.ink : Theme.inkSoft
                                font.family: Theme.font
                                font.pixelSize: 13
                                font.weight: Theme.wMedium
                                Behavior on color { ColorAnimation { duration: 130 } }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.launchAfter = !root.launchAfter
                            }
                        }

                        // Divider between install options and settings choice.
                        Rectangle {
                            x: 20
                            y: 190
                            width: optionsCard.width - 40
                            height: 1
                            color: "#14FFFFFF"
                        }

                        // Settings choice: keep existing settings or clear them.
                        Item {
                            id: settingsRow
                            x: 20
                            y: 198
                            width: optionsCard.width - 40
                            height: 30

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Settings"
                                color: Theme.inkSoft
                                font.family: Theme.font
                                font.pixelSize: 13
                                font.weight: Theme.wMedium
                            }

                            Item {
                                id: settingsSeg
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                width: 272
                                height: 30

                                Rectangle {
                                    anchors.fill: parent
                                    radius: 15
                                    antialiasing: true
                                    color: "#26000000"
                                    border.width: 1
                                    border.color: "#18FFFFFF"
                                }
                                Rectangle {
                                    x: root.keepSettings ? 3 : 137
                                    y: 3
                                    width: 132
                                    height: 24
                                    radius: 12
                                    antialiasing: true
                                    gradient: Gradient {
                                        GradientStop { position: 0.0; color: "#40FFFFFF" }
                                        GradientStop { position: 0.55; color: Theme.alpha(Theme.accent, 0.30) }
                                        GradientStop { position: 1.0; color: Theme.alpha(Theme.accent, 0.16) }
                                    }
                                    border.width: 1
                                    border.color: "#4DFFFFFF"
                                    Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                                }

                                Row {
                                    x: 3
                                    y: 3
                                    spacing: 2

                                    Item {
                                        width: 132
                                        height: 24
                                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                                        Text {
                                            anchors.centerIn: parent
                                            text: "Keep my settings"
                                            color: root.keepSettings ? "#FFFFFF" : Theme.inkMuted
                                            font.family: Theme.font
                                            font.pixelSize: 12
                                            font.weight: root.keepSettings ? Theme.wSemiBold : Theme.wMedium
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.keepSettings = true
                                        }
                                    }
                                    Item {
                                        width: 132
                                        height: 24
                                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                                        Text {
                                            anchors.centerIn: parent
                                            text: "Clear settings"
                                            color: !root.keepSettings ? "#FFFFFF" : Theme.inkMuted
                                            font.family: Theme.font
                                            font.pixelSize: 12
                                            font.weight: !root.keepSettings ? Theme.wSemiBold : Theme.wMedium
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.keepSettings = false
                                        }
                                    }
                                }
                            }
                        }

                        Text {
                            x: 20
                            y: 231
                            width: optionsCard.width - 40
                            text: Setup.hasExistingConfig()
                                  ? "Aurora Hub already has saved settings. Keep them or start clean."
                                  : "No saved settings yet. Keep is used when you update."
                            color: Theme.inkFaint
                            font.family: Theme.font
                            font.pixelSize: 11
                            font.weight: Theme.wRegular
                            elide: Text.ElideRight
                        }
                    }

                    // Disk space line.
                    Text {
                        x: 2
                        y: 388
                        text: root.diskText
                        color: root.payloadOk ? Theme.inkDim : Theme.inkSoft
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Theme.wRegular
                    }

                    // Bottom actions.
                    Item {
                        x: 0
                        y: 452
                        width: parent.width
                        height: 42

                        Row {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 10

                            PillButton {
                                text: "Cancel"
                                primary: false
                                onClicked: root.cancelWelcome()
                            }
                            PillButton {
                                text: "Install"
                                primary: true
                                opacity: root.canInstall ? 1.0 : 0.45
                                onClicked: root.startInstall()
                                Behavior on opacity { NumberAnimation { duration: 120 } }
                            }
                        }
                    }
                }

                // ——————————————————————— Step 1 · Progress ———————————————————————
                Item {
                    anchors.fill: parent
                    visible: root.step === 1

                    Text {
                        x: 0
                        y: 26
                        text: "Installing Aurora Hub"
                        color: Theme.ink
                        font.family: Theme.font
                        font.pixelSize: 24
                        font.weight: Theme.wSemiBold
                        font.letterSpacing: -0.3
                    }
                    Text {
                        x: 0
                        y: 62
                        text: "Copying the app and adding shortcuts."
                        color: Theme.inkMuted
                        font.family: Theme.font
                        font.pixelSize: 13
                        font.weight: Theme.wRegular
                    }

                    GlassPanel {
                        id: progressCard
                        x: 0
                        y: 96
                        width: parent.width
                        height: 160
                        radius: 18
                        blur: 0.55
                        backdrop: bg
                        fillTop: "#14FFFFFF"
                        fillBottom: "#08FFFFFF"
                        borderColor: "#26FFFFFF"

                        Text {
                            id: pctNum
                            x: 22
                            y: 12
                            text: root.percent
                            color: Theme.ink
                            font.family: Theme.font
                            font.pixelSize: 54
                            font.weight: Theme.wSemiBold
                            font.letterSpacing: -1.6
                            font.features: ({ "tnum": 1 })
                        }
                        Text {
                            anchors.left: pctNum.right
                            anchors.leftMargin: 6
                            anchors.baseline: pctNum.baseline
                            text: "%"
                            color: Theme.inkDim
                            font.family: Theme.font
                            font.pixelSize: 22
                            font.weight: Theme.wMedium
                        }
                        Text {
                            anchors.right: parent.right
                            anchors.rightMargin: 22
                            anchors.baseline: pctNum.baseline
                            text: "This takes a few seconds."
                            color: Theme.inkDim
                            font.family: Theme.font
                            font.pixelSize: 12
                            font.weight: Theme.wRegular
                        }

                        // Liquid progress track.
                        Item {
                            id: track
                            x: 22
                            y: 98
                            width: progressCard.width - 44
                            height: 10

                            Rectangle {
                                anchors.fill: parent
                                radius: 5
                                antialiasing: true
                                color: "#12FFFFFF"
                                border.width: 1
                                border.color: "#22FFFFFF"
                            }
                            Rectangle {
                                id: fill
                                x: 1
                                y: 1
                                height: parent.height - 2
                                width: Math.max(0, (track.width - 2) * root.shownFraction)
                                radius: 4
                                antialiasing: true
                                clip: true
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0.0; color: "#8E8E8E" }
                                    GradientStop { position: 0.55; color: "#C9C9C9" }
                                    GradientStop { position: 1.0; color: "#F2F2F2" }
                                }
                            }
                            // Leading edge dot.
                            Rectangle {
                                visible: root.shownFraction > 0.004 && root.shownFraction < 0.996
                                width: 10
                                height: 10
                                radius: 5
                                y: 0
                                x: Math.max(0, Math.min(track.width - width, (track.width - 2) * root.shownFraction - width + 1))
                                antialiasing: true
                                color: "#F2F2F2"
                                border.width: 1
                                border.color: "#CCFFFFFF"
                            }
                        }

                        Text {
                            x: 22
                            y: 122
                            width: progressCard.width - 44 - 230
                            text: root.currentFile !== "" ? "Copying " + root.currentFile : "Preparing files…"
                            color: Theme.inkMuted
                            font.family: Theme.font
                            font.pixelSize: 12
                            font.weight: Theme.wRegular
                            elide: Text.ElideRight
                        }
                        Text {
                            anchors.right: parent.right
                            anchors.rightMargin: 22
                            y: 122
                            text: Setup.humanBytes(root.shownFraction * root.totalBytes) + " of " + Setup.humanBytes(root.totalBytes)
                                      + "  ·  " + root.percent + "%"
                            color: Theme.inkDim
                            font.family: Theme.font
                            font.pixelSize: 12
                            font.weight: Theme.wRegular
                            font.features: ({ "tnum": 1 })
                        }
                    }

                    Text {
                        visible: root.copyNote
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 278
                        text: "Setup is still copying files. Wait for it to finish."
                        color: Theme.inkSoft
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Theme.wMedium
                    }

                    Item {
                        x: 0
                        y: 452
                        width: parent.width
                        height: 42

                        PillButton {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Cancel"
                            primary: false
                            onClicked: root.cancelCopy()
                        }
                    }
                }

                // ——————————————————————— Step 2 · Done ———————————————————————
                Item {
                    anchors.fill: parent
                    visible: root.step === 2

                    Item {
                        id: checkRing
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 62
                        width: 78
                        height: 78
                        opacity: 0.0

                        function play() {
                            fadeAnim.restart()
                        }
                        onVisibleChanged: {
                            if (visible)
                                play()
                        }

                        NumberAnimation {
                            id: fadeAnim
                            target: checkRing
                            property: "opacity"
                            from: 0.0
                            to: 1.0
                            duration: 140
                            easing.type: Easing.OutCubic
                        }

                        Rectangle {
                            id: ringGlow
                            anchors.centerIn: parent
                            width: 64
                            height: 64
                            radius: 32
                            color: Theme.accent
                            opacity: 0.35
                            visible: false
                            layer.enabled: true
                        }
                        MultiEffect {
                            source: ringGlow
                            anchors.fill: ringGlow
                            blurEnabled: true
                            blur: 1.0
                            blurMax: 40
                            autoPaddingEnabled: true
                            saturation: 0.2
                        }
                        Rectangle {
                            anchors.fill: parent
                            radius: 39
                            antialiasing: true
                            color: "#14FFFFFF"
                            border.width: 1
                            border.color: "#3AFFFFFF"
                        }
                        Glyph {
                            anchors.centerIn: parent
                            name: "check"
                            size: 34
                            stroke: 2.2
                            color: Theme.accent
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 164
                        text: "Aurora Hub is installed"
                        color: Theme.ink
                        font.family: Theme.font
                        font.pixelSize: 26
                        font.weight: Theme.wSemiBold
                        font.letterSpacing: -0.3
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 206
                        width: Math.min(parent.width, 660)
                        horizontalAlignment: Text.AlignHCenter
                        text: "Version " + App.version + "  ·  " + root.targetDir
                        color: Theme.inkMuted
                        font.family: Theme.font
                        font.pixelSize: 13
                        font.weight: Theme.wRegular
                        elide: Text.ElideMiddle
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 230
                        text: root.desktopShortcut
                              ? "Start it from the Start menu or the desktop shortcut."
                              : "Start it from the Start menu."
                        color: Theme.inkDim
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Theme.wRegular
                    }

                    GlassPanel {
                        id: doneCard
                        x: 0
                        y: 268
                        width: parent.width
                        height: 148
                        radius: 16
                        blur: 0.5
                        backdrop: bg
                        fillTop: "#12FFFFFF"
                        fillBottom: "#08FFFFFF"
                        borderColor: "#24FFFFFF"
                        sweep: false

                        Column {
                            x: 20
                            y: 16
                            width: doneCard.width - 40
                            spacing: 10

                            Repeater {
                                model: [
                                    { label: "App files", value: "Aurora Hub and the Qt runtime" },
                                    { label: "Start menu", value: "Aurora Hub" },
                                    { label: "Desktop shortcut", value: root.desktopShortcut ? "Aurora Hub" : "Skipped" },
                                    { label: "Settings", value: root.settingsOutcome }
                                ]
                                delegate: Item {
                                    width: parent.width
                                    height: 20

                                    Glyph {
                                        x: 0
                                        anchors.verticalCenter: parent.verticalCenter
                                        name: "check"
                                        size: 14
                                        stroke: 2.2
                                        color: Theme.accent
                                    }
                                    Text {
                                        x: 24
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: modelData.label
                                        color: Theme.inkSoft
                                        font.family: Theme.font
                                        font.pixelSize: 13
                                        font.weight: Theme.wMedium
                                    }
                                    Text {
                                        anchors.right: parent.right
                                        anchors.rightMargin: 0
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: modelData.value
                                        color: Theme.inkDim
                                        font.family: Theme.font
                                        font.pixelSize: 13
                                        font.weight: Theme.wRegular
                                    }
                                }
                            }
                        }
                    }

                    Item {
                        x: 0
                        y: 452
                        width: parent.width
                        height: 42

                        PillButton {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Open folder"
                            primary: false
                            onClicked: root.openInstallFolder()
                        }
                        PillButton {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Finish"
                            primary: true
                            onClicked: root.finishSetup()
                        }
                    }
                }

                // ——————————————————————— Step 3 · Error ———————————————————————
                Item {
                    anchors.fill: parent
                    visible: root.step === 3

                    Text {
                        x: 0
                        y: 70
                        text: "Setup could not finish"
                        color: Theme.ink
                        font.family: Theme.font
                        font.pixelSize: 24
                        font.weight: Theme.wSemiBold
                        font.letterSpacing: -0.3
                    }
                    Text {
                        x: 0
                        y: 116
                        width: Math.min(parent.width, 660)
                        text: root.errorText !== ""
                              ? root.errorText
                              : "Setup stopped because of an error. Run AuroraHub-Setup.exe again."
                        color: Theme.inkMuted
                        font.family: Theme.font
                        font.pixelSize: 13
                        font.weight: Theme.wRegular
                        wrapMode: Text.WordWrap
                        lineHeight: 1.25
                    }

                    Item {
                        x: 0
                        y: 452
                        width: parent.width
                        height: 42

                        Row {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 10

                            PillButton {
                                text: "Back"
                                primary: false
                                onClicked: {
                                    root.stepBack = true
                                    root.step = 0
                                }
                            }
                            PillButton {
                                text: "Close"
                                primary: true
                                onClicked: root.requestClose()
                            }
                        }
                    }
                }
            }

            // Step dots (centered under the content, visible for the three main steps).
            Row {
                id: stepDots
                anchors.horizontalCenter: parent.horizontalCenter
                y: 464
                spacing: 16
                visible: root.step <= 2

                Repeater {
                    model: ["Install", "Copying", "Done"]
                    delegate: Row {
                        readonly property bool active: index === root.step
                        readonly property bool done: index < root.step
                        height: 18
                        spacing: 7

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.active ? 18 : 6
                            height: 6
                            radius: 3
                            antialiasing: true
                            color: (parent.active || parent.done) ? Theme.accent : "#535353"
                            Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                            Behavior on color { ColorAnimation { duration: 140 } }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData
                            color: (parent.active || parent.done) ? Theme.inkSoft : Theme.inkFaint
                            font.family: Theme.font
                            font.pixelSize: 11
                            font.weight: parent.active ? Theme.wSemiBold : Theme.wMedium
                            Behavior on color { ColorAnimation { duration: 140 } }
                        }
                    }
                }
            }
        }
    }
}
