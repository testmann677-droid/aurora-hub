import QtQuick
import AuroraHub
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Effects
import "MacroData.js" as Data

Window {
    id: win

    visible: true
    width: 1200
    height: 780
    minimumWidth: 1040
    minimumHeight: 680
    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"
    title: "Aurora Hub"

    readonly property real outer: 10

    // ——————————————— Persisted state ———————————————
    property var toggles: Data.defaultToggles()
    property int stateRev: 0
    property string backgroundMode: "topography"
    property bool cursorLight: true
    property string currentTab: "editing"
    property string view: "tabs"
    property bool running: false
    property bool hydrated: false

    // ——————————————— Transient UI state ———————————————
    property bool searchOpen: false
    property bool settingsOpen: false
    property string settingsPage: "appearance"
    property bool tuneOpen: false
    property string tuneTabId: "editing"
    property string tuneRowId: "dragEdit"
    property string qaSearchText: ""

    property var searchIndex: Data.buildSearchIndex()

    readonly property var tuningRow: Data.findRow(win.tuneTabId, win.tuneRowId)
    readonly property bool tuningChecked: {
        win.stateRev
        return win.isOnAt(win.tuneTabId, win.tuneRowId)
    }

    // ——————————————— State helpers ———————————————
    function isOnAt(tabId, rowId) {
        return win.toggles[tabId + "." + rowId] === true
    }
    function setToggleAt(tabId, rowId, value) {
        var next = {}
        for (var k in win.toggles)
            next[k] = win.toggles[k]
        next[tabId + "." + rowId] = value === true
        win.toggles = next
        win.stateRev += 1
        win.scheduleSave()
    }
    function countOn(tabId) {
        win.stateRev
        var list = Data.rows[tabId] || []
        var n = 0
        for (var i = 0; i < list.length; i++) {
            if (win.isOnAt(tabId, list[i].id))
                n += 1
        }
        return n
    }
    function totalOn() {
        win.stateRev
        var n = 0
        for (var t = 0; t < Data.tabs.length; t++)
            n += win.countOn(Data.tabs[t].id)
        return n
    }

    function switchTab(id) {
        win.searchOpen = false
        win.view = "tabs"
        if (win.currentTab !== id)
            win.currentTab = id
    }
    function openTune(tabId, rowId) {
        win.view = "tabs"
        win.searchOpen = false
        win.currentTab = tabId
        win.tuneTabId = tabId
        win.tuneRowId = rowId
        win.tuneOpen = true
    }
    function openSettings(page) {
        win.searchOpen = false
        win.settingsPage = page
        win.settingsOpen = true
    }
    function activateSearchResult(kind, tabId, rowId) {
        if (kind === "tab")
            win.switchTab(tabId)
        else if (kind === "macro")
            win.openTune(tabId, rowId)
        else if (kind === "settings")
            win.openSettings("appearance")
        else if (kind === "about")
            win.openSettings("about")
    }
    function handleBrandAction(action) {
        if (action === "overview") {
            win.searchOpen = false
            win.view = "overview"
        } else if (action === "settings") {
            win.openSettings("appearance")
        } else if (action === "about") {
            win.openSettings("about")
        } else if (action === "quit") {
            App.quit()
        }
    }
    function handleEscape() {
        if (win.settingsOpen)
            win.settingsOpen = false
        else if (win.tuneOpen)
            win.tuneOpen = false
        else if (win.searchOpen)
            win.searchOpen = false
        else if (win.view === "overview")
            win.view = "tabs"
    }

    // ——————————————— Config persistence ———————————————
    function hydrate() {
        // UI review runs (AURORA_QA_MODE) always start from clean defaults and never save.
        var cfg = App.qaMode === "" ? App.loadConfig() : ({})
        if (cfg && typeof cfg === "object") {
            var d = Data.defaultToggles()
            if (cfg.toggles && typeof cfg.toggles === "object") {
                for (var k in d) {
                    if (cfg.toggles[k] !== undefined)
                        d[k] = cfg.toggles[k] === true
                }
            }
            win.toggles = d

            var ap = cfg.appearance || {}
            if (ap.background === "fade" || ap.background === "plain" || ap.background === "topography")
                win.backgroundMode = ap.background
            if (ap.cursorLight === false)
                win.cursorLight = false
            if (cfg.running === true)
                win.running = true

            var knownTab = false
            for (var i = 0; i < Data.tabs.length; i++) {
                if (Data.tabs[i].id === cfg.currentTab)
                    knownTab = true
            }
            if (knownTab)
                win.currentTab = cfg.currentTab

            if (cfg.window && cfg.window.width >= win.minimumWidth && cfg.window.height >= win.minimumHeight) {
                win.width = Math.round(cfg.window.width)
                win.height = Math.round(cfg.window.height)
            }
        }
        win.stateRev += 1
        win.hydrated = true
    }
    function snapshot() {
        return {
            version: 1,
            appearance: { background: win.backgroundMode, cursorLight: win.cursorLight },
            running: win.running,
            currentTab: win.currentTab,
            toggles: win.toggles,
            window: { width: Math.round(win.width), height: Math.round(win.height) }
        }
    }
    function scheduleSave() {
        if (win.hydrated && App.qaMode === "")
            saveTimer.restart()
    }
    Timer {
        id: saveTimer
        interval: 320
        onTriggered: App.saveConfig(win.snapshot())
    }
    onWidthChanged: scheduleSave()
    onHeightChanged: scheduleSave()
    onRunningChanged: scheduleSave()
    onBackgroundModeChanged: scheduleSave()
    onCursorLightChanged: scheduleSave()
    onCurrentTabChanged: scheduleSave()
    onClosing: {
        if (win.hydrated && App.qaMode === "") {
            saveTimer.stop()
            App.saveConfig(win.snapshot())
        }
    }

    // ——————————————— Internal QA states (env AURORA_QA_MODE) ———————————————
    function applyQa() {
        var mode = App.qaMode
        if (!mode)
            return
        var p = mode.split(":")
        if (p[0] === "tab") {
            win.view = "tabs"
            if (p[1])
                win.currentTab = p[1]
        } else if (mode === "overview") {
            win.view = "overview"
        } else if (mode === "settings") {
            win.settingsPage = "appearance"
            win.settingsOpen = true
        } else if (mode === "about") {
            win.settingsPage = "about"
            win.settingsOpen = true
        } else if (p[0] === "tune") {
            win.view = "tabs"
            if (p[1])
                win.currentTab = p[1]
            win.tuneTabId = p[1] || win.currentTab
            win.tuneRowId = p[2] || "dragEdit"
            win.tuneOpen = true
        } else if (p[0] === "search") {
            win.view = "tabs"
            win.searchOpen = true
            win.qaSearchText = p[1] || ""
        } else if (mode === "bgfade") {
            win.backgroundMode = "fade"
        } else if (mode === "bgplain") {
            win.backgroundMode = "plain"
        } else if (p[0] === "running") {
            win.running = true
            win.view = "tabs"
            if (p[1])
                win.currentTab = p[1]
        } else if (p[0] === "light") {
            win.cursorLight = true
            bg.lightX = p[1] ? Number(p[1]) : 0.62
            bg.lightY = p[2] ? Number(p[2]) : 0.42
            bg.lightStrength = 1.0
        }
    }
    onQaSearchTextChanged: {
        if (win.qaSearchText !== "")
            topBar.setSearchText(win.qaSearchText)
    }
    Component.onCompleted: {
        hydrate()
        applyQa()
    }

    // ——————————————— Shortcuts ———————————————
    Shortcut {
        sequence: "F8"
        onActivated: {
            win.running = !win.running
            toast.show(win.running ? "Macros running" : "Macros paused")
        }
    }
    Shortcut {
        sequence: "F12"
        onActivated: {
            win.running = false
            toast.show("All macros stopped")
        }
    }
    Shortcut { sequence: "Escape"; onActivated: win.handleEscape() }
    Shortcut {
        sequence: "Ctrl+K"
        onActivated: {
            win.view = "tabs"
            topBar.openSearch()
        }
    }

    Item {
        id: frame
        anchors.fill: parent

        // ——— Soft elevation under the window card ———
        Rectangle {
            id: shadowSrc
            x: card.x
            y: card.y + 7
            width: card.width
            height: card.height
            radius: card.radius
            color: "#000000"
            opacity: 0.68
            visible: false
            layer.enabled: true
        }
        MultiEffect {
            source: shadowSrc
            anchors.fill: shadowSrc
            blurEnabled: true
            blur: 1.0
            blurMax: 48
            autoPaddingEnabled: true
        }

        // ——— Window card ———
        Rectangle {
            id: card
            x: win.outer
            y: win.outer
            width: win.width - win.outer * 2
            height: win.height - win.outer * 2
            radius: 24
            antialiasing: true
            color: Theme.ground
        }

        Backdrop {
            id: bg
            x: card.x
            y: card.y
            width: card.width
            height: card.height
            mode: win.backgroundMode
            cursorLight: win.cursorLight
            cornerRadius: card.radius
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
            border.color: "#24FFFFFF"
        }

        // ——— Pointer light ———
        HoverHandler {
            id: pointerHover
            onPointChanged: {
                if (App.qaMode.indexOf("light") === 0)
                    return
                var p = point.position
                bg.lightX = Math.max(0.0, Math.min(1.0, (p.x - card.x) / card.width))
                bg.lightY = Math.max(0.0, Math.min(1.0, (p.y - card.y) / card.height))
            }
            onHoveredChanged: {
                if (App.qaMode.indexOf("light") !== 0)
                    bg.lightStrength = pointerHover.hovered ? 1.0 : 0.0
            }
        }

        // ——————————————— Tabs view ———————————————
        Item {
            id: tabsLayer
            x: card.x
            y: card.y
            width: card.width
            height: card.height
            visible: win.view === "tabs"

            TopBar {
                id: topBar
                x: 0
                y: 0
                width: card.width
                height: 84
                z: 10
                tabsModel: Data.tabs
                currentTab: win.currentTab
                backdrop: bg
                searchIndex: win.searchIndex
                searchOpen: win.searchOpen
                onTabSelected: (id) => win.switchTab(id)
                onSearchOpenRequested: (open) => { win.searchOpen = open }
                onResultActivated: (kind, tabId, rowId) => win.activateSearchResult(kind, tabId, rowId)
                onBrandRequested: (anchor) => brandMenu.openFor(anchor)
            }

            Item {
                id: pages
                x: 0
                y: 74
                width: card.width
                height: card.height - 74

                Loader {
                    id: pageLoader
                    anchors.fill: parent
                    sourceComponent: win.currentTab === "aim" ? aimComp : (win.currentTab === "keys" ? keysComp : listComp)
                }
            }

            // Status line.
            Item {
                id: statusPill
                anchors.horizontalCenter: parent.horizontalCenter
                y: card.height - 46
                z: 6
                width: statusRow.implicitWidth + 30
                height: 30
                HoverHandler { id: statusHover; cursorShape: Qt.PointingHandCursor }
                Rectangle {
                    anchors.fill: parent
                    radius: 15
                    antialiasing: true
                    color: "#0AFFFFFF"
                    border.width: 1
                    border.color: statusHover.hovered ? "#20FFFFFF" : "#12FFFFFF"
                    Behavior on border.color { ColorAnimation { duration: 140 } }
                }
                Row {
                    id: statusRow
                    anchors.centerIn: parent
                    spacing: 8
                    Item {
                        width: 6
                        height: 14
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 6
                            height: 6
                            radius: 3
                            color: win.running ? Theme.accent : "#6B6976"
                            Behavior on color { ColorAnimation { duration: 200 } }
                        }
                    }
                    Text {
                        text: win.running ? "Running, " + win.totalOn() + " on" : "Paused, F8 to start"
                        color: win.running ? Theme.inkSoft : Theme.inkDim
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Theme.wMedium
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: win.running = !win.running
                }
            }
        }

        // ——————————————— Overview view ———————————————
        Item {
            id: overviewLayer
            x: card.x
            y: card.y
            width: card.width
            height: card.height
            z: 8
            visible: opacity > 0.001
            opacity: win.view === "overview" ? 1.0 : 0.0
            Behavior on opacity { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }

            OverviewBoard {
                id: overview
                anchors.fill: parent
                backdrop: bg
                rev: win.stateRev
                running: win.running
                onCount: win.totalOn()
                stateFor: function(tabId, rowId) { return win.isOnAt(tabId, rowId) }
                onTabChosen: (tabId) => win.switchTab(tabId)
                onBrandRequested: (anchor) => brandMenu.openFor(anchor)
                onSearchRequested: {
                    win.view = "tabs"
                    topBar.openSearch()
                }
                onExitRequested: win.view = "tabs"
            }
        }

        // ——— Toast ———
        Toast {
            id: toast
            z: 70
            x: card.x + (card.width - width) / 2
            y: card.y + card.height - 94 + (shown ? 0 : 8)
        }

        // ——— Tune sheet ———
        TuneSheet {
            id: tuneSheet
            x: card.x
            y: card.y
            width: card.width
            height: card.height
            z: 40
            open: win.tuneOpen
            backdrop: bg
            tabId: win.tuneTabId
            rowId: win.tuneRowId
            rowData: win.tuningRow
            checked: win.tuningChecked
            notify: function(t) { toast.show(t) }
            onCloseRequested: win.tuneOpen = false
            onToggledRequested: (value) => win.setToggleAt(win.tuneTabId, win.tuneRowId, value)
        }

        // ——— Settings sheet ———
        SettingsSheet {
            id: settingsSheet
            x: card.x
            y: card.y
            width: card.width
            height: card.height
            z: 42
            open: win.settingsOpen
            backdrop: bg
            page: win.settingsPage
            backgroundMode: win.backgroundMode
            cursorLight: win.cursorLight
            configPath: App.configPath
            onCloseRequested: win.settingsOpen = false
            onBackgroundChosen: (mode) => win.backgroundMode = mode
            onCursorLightToggled: (value) => win.cursorLight = value
            onPageRequested: (page) => win.settingsPage = page
        }

        // ——— Brand menu ———
        BrandMenu {
            id: brandMenu
            parent: frame
            onActionRequested: (action) => win.handleBrandAction(action)
        }

        // ——— Resize edges ———
        Item {
            anchors.fill: parent
            z: 80

            MouseArea {
                x: 0
                y: card.y + 14
                width: win.outer + 3
                height: card.height - 28
                cursorShape: Qt.SizeHorCursor
                onPressed: App.startSystemResize(Window.window, Qt.LeftEdge)
            }
            MouseArea {
                anchors.right: parent.right
                y: card.y + 14
                width: win.outer + 3
                height: card.height - 28
                cursorShape: Qt.SizeHorCursor
                onPressed: App.startSystemResize(Window.window, Qt.RightEdge)
            }
            MouseArea {
                x: card.x + 14
                y: 0
                width: card.width - 28
                height: win.outer + 3
                cursorShape: Qt.SizeVerCursor
                onPressed: App.startSystemResize(Window.window, Qt.TopEdge)
            }
            MouseArea {
                x: card.x + 14
                y: parent.height - win.outer - 3
                width: card.width - 28
                height: win.outer + 3
                cursorShape: Qt.SizeVerCursor
                onPressed: App.startSystemResize(Window.window, Qt.BottomEdge)
            }
            MouseArea {
                x: 0
                y: 0
                width: win.outer + 14
                height: win.outer + 14
                cursorShape: Qt.SizeFDiagCursor
                onPressed: App.startSystemResize(Window.window, Qt.LeftEdge | Qt.TopEdge)
            }
            MouseArea {
                anchors.right: parent.right
                y: 0
                width: win.outer + 14
                height: win.outer + 14
                cursorShape: Qt.SizeBDiagCursor
                onPressed: App.startSystemResize(Window.window, Qt.RightEdge | Qt.TopEdge)
            }
            MouseArea {
                x: 0
                anchors.bottom: parent.bottom
                width: win.outer + 14
                height: win.outer + 14
                cursorShape: Qt.SizeBDiagCursor
                onPressed: App.startSystemResize(Window.window, Qt.LeftEdge | Qt.BottomEdge)
            }
            MouseArea {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                width: win.outer + 14
                height: win.outer + 14
                cursorShape: Qt.SizeFDiagCursor
                onPressed: App.startSystemResize(Window.window, Qt.RightEdge | Qt.BottomEdge)
            }
        }
    }

    // ——————————————— Page components ———————————————
    Component {
        id: listComp
        MacroListPage {
            anchors.fill: parent
            tabId: win.currentTab
            pageTitle: Data.tabLabel(win.currentTab)
            rowsModel: Data.rows[win.currentTab] || []
            rev: win.stateRev
            stateFor: function(rowId) { return win.isOnAt(win.currentTab, rowId) }
            onToggle: function(rowId, value) { win.setToggleAt(win.currentTab, rowId, value) }
            onOpenTune: function(rowId) { win.openTune(win.currentTab, rowId) }
        }
    }
    Component {
        id: aimComp
        AimPage {
            anchors.fill: parent
            rev: win.stateRev
            stateFor: function(rowId) { return win.isOnAt("aim", rowId) }
            onToggle: function(rowId, value) { win.setToggleAt("aim", rowId, value) }
            onOpenTune: function(rowId) { win.openTune("aim", rowId) }
            notify: function(t) { toast.show(t) }
        }
    }
    Component {
        id: keysComp
        KeysPage {
            anchors.fill: parent
            notify: function(t) { toast.show(t) }
        }
    }
}
