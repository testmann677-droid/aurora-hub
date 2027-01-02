import QtQuick
import AuroraHub
import QtQuick.Window

// Floating liquid-glass shelf: brand chip, frosted tab pills, search lens + field +
// results, and window controls. Hub only.
Item {
    id: root

    property var tabsModel: []
    property string currentTab: "editing"
    property var searchIndex: []
    property Item backdrop: null
    property bool searchOpen: false

    signal tabSelected(string tabId)
    signal searchOpenRequested(bool open)
    signal resultActivated(string kind, string tabId, string rowId)
    signal brandRequested(var anchor)

    readonly property real shelfX: 14
    readonly property real shelfY: 12
    readonly property real shelfH: 58

    property real trackWidth: 0
    property var tabWidths: []
    property var tabXs: []

    property string query: ""
    property string panelTitle: "Quick jump"
    property var displayItems: []

    height: 84

    // Track sits centered when there is room, otherwise slides left between brand and controls.
    readonly property real trackX: {
        var center = (shelf.width - root.trackWidth) / 2
        var leftLimit = brandButton.x + brandButton.width + 8
        var rightLimit = rightCluster.x - 8 - root.trackWidth
        return Math.max(leftLimit, Math.min(rightLimit, center))
    }

    function activeIndex() {
        for (var i = 0; i < root.tabsModel.length; i++) {
            if (root.tabsModel[i].id === root.currentTab)
                return i
        }
        return 0
    }

    function computeTabs() {
        var widths = []
        var xs = []
        var acc = 4
        for (var i = 0; i < root.tabsModel.length; i++) {
            tabMetrics.text = root.tabsModel[i].label
            var w = Math.max(54, Math.round(tabMetrics.width) + 30)
            widths.push(w)
            xs.push(acc)
            acc += w
        }
        root.tabWidths = widths
        root.tabXs = xs
        root.trackWidth = acc + 4
    }

    function refresh() {
        var q = root.query.trim().toLowerCase()
        var items = []
        if (q === "") {
            for (var i = 0; i < root.searchIndex.length && items.length < 6; i++) {
                var it = root.searchIndex[i]
                if (it.kind === "tab" || it.kind === "settings")
                    items.push(it)
            }
            root.panelTitle = "Quick jump"
            root.displayItems = items
            return
        }
        for (var j = 0; j < root.searchIndex.length && items.length < 7; j++) {
            var item = root.searchIndex[j]
            var hay = (item.title + " " + item.desc + " " + item.keyLabel + " " + item.tabLabel).toLowerCase()
            if (hay.indexOf(q) >= 0)
                items.push(item)
        }
        root.panelTitle = items.length === 0 ? "No matches" : (items.length === 1 ? "1 match" : items.length + " matches")
        root.displayItems = items
    }

    function activate(item) {
        root.searchOpenRequested(false)
        root.resultActivated(item.kind, item.tabId, item.rowId)
    }

    function openSearch() {
        root.searchOpenRequested(true)
    }

    function closeSearch() {
        root.searchOpenRequested(false)
    }

    function setSearchText(t) {
        searchInput.text = t
        root.query = t
        refresh()
    }

    function openBrandMenu() {
        root.brandRequested(brandButton)
    }

    onTabsModelChanged: computeTabs()
    Component.onCompleted: computeTabs()
    onSearchOpenChanged: {
        if (root.searchOpen) {
            refresh()
            Qt.callLater(function() { searchInput.forceActiveFocus() })
        } else {
            searchInput.focus = false
            if (searchInput.text !== "")
                searchInput.text = ""
            root.query = ""
            refresh()
        }
    }

    TextMetrics {
        id: tabMetrics
        font.family: Theme.font
        font.pixelSize: 13
        font.weight: Theme.wSemiBold
        text: "Movement"
    }

    // ————————————————————————— Glass shelf —————————————————————————
    GlassPanel {
        id: shelf
        x: root.shelfX
        y: root.shelfY
        width: root.width - root.shelfX * 2
        height: root.shelfH
        radius: 22
        blur: Theme.frost
        backdrop: root.backdrop
        shadow: true
        liquid: true
        sweep: true
        hoverSweep: false
        highlight: true
        fillTop: "#1EFFFFFF"
        fillBottom: "#08FFFFFF"
        borderColor: "#30FFFFFF"

        // Native drag anywhere on the shelf that is not a control.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton
            onPressed: App.startSystemMove(Window.window)
        }

        // ——— Brand ———
        Item {
            id: brandButton
            x: 9
            anchors.verticalCenter: parent.verticalCenter
            width: brandRow.implicitWidth + 18
            height: 42

            HoverHandler { id: brandHover; cursorShape: Qt.PointingHandCursor }
            Rectangle {
                anchors.fill: parent
                radius: 14
                color: "#FFFFFF"
                opacity: brandHover.hovered ? 0.07 : 0.0
                Behavior on opacity { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
            }
            Row {
                id: brandRow
                anchors.centerIn: parent
                spacing: 9

                Image {
                    width: 26
                    height: 26
                    anchors.verticalCenter: parent.verticalCenter
                    source: "qrc:/assets/icons/app-256.png"
                    sourceSize.width: 52
                    sourceSize.height: 52
                    smooth: true
                    mipmap: true
                    fillMode: Image.PreserveAspectFit
                }
                Item {
                    width: brandLabel.implicitWidth
                    height: 28
                    Text {
                        id: brandLabel
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Aurora Hub"
                        color: Theme.ink
                        font.family: Theme.font
                        font.pixelSize: 14
                        font.weight: Theme.wSemiBold
                        font.letterSpacing: -0.1
                    }
                }
                Item {
                    width: 14
                    height: 28
                    Glyph {
                        anchors.verticalCenter: parent.verticalCenter
                        name: "chevron-down"
                        size: 14
                        stroke: 1.8
                        color: brandHover.hovered ? Theme.inkSoft : Theme.inkMuted
                    }
                }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.brandRequested(brandButton)
            }
        }

        // ——— Tab pills ———
        Item {
            id: trackWrap
            x: root.trackX
            y: 7
            width: root.trackWidth
            height: 44
            opacity: root.searchOpen ? 0.0 : 1.0
            enabled: !root.searchOpen
            visible: !root.searchOpen
            z: 2

            // Frosted tab track. Same blur and glass weight as the shelf so the
            // tabs and top bar frosted evenly at every frost level.
            GlassPanel {
                id: track
                anchors.fill: parent
                radius: 22
                blur: Theme.frost
                backdrop: root.backdrop
                fillTop: "#14FFFFFF"
                fillBottom: "#06FFFFFF"
                borderColor: "#22FFFFFF"
                liquid: true
                sweep: false
                hoverSweep: false
                highlight: true

                // Sliding active pill.
                Rectangle {
                    id: activePill
                    visible: root.tabWidths.length > 0 && Theme.frost > 0.001
                    y: 4
                    height: 36
                    radius: 18
                    antialiasing: true
                    width: root.tabWidths.length > 0 ? root.tabWidths[Math.min(root.activeIndex(), root.tabWidths.length - 1)] : 0
                    x: root.tabXs.length > 0 ? root.tabXs[Math.min(root.activeIndex(), root.tabXs.length - 1)] : 0
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "#48FFFFFF" }
                        GradientStop { position: 0.55; color: Theme.alpha(Theme.accent, 0.34) }
                        GradientStop { position: 1.0; color: Theme.alpha(Theme.accent, 0.18) }
                    }
                    border.width: 1
                    border.color: "#66FFFFFF"

                    Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                    Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                }

                Repeater {
                    model: root.tabsModel
                    delegate: Item {
                        x: root.tabXs.length > index ? root.tabXs[index] : 0
                        y: 4
                        width: root.tabWidths.length > index ? root.tabWidths[index] : 60
                        height: 36
                        z: 1

                        readonly property bool active: modelData.id === root.currentTab
                        HoverHandler { id: tabHover; cursorShape: Qt.PointingHandCursor }

                        Rectangle {
                            anchors.fill: parent
                            radius: 18
                            color: "#FFFFFF"
                            opacity: (!parent.active && tabHover.hovered) ? 0.06 : 0.0
                            Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                        }
                        Text {
                            anchors.centerIn: parent
                            text: modelData.label
                            color: parent.active ? "#FFFFFF" : (tabHover.hovered ? Theme.inkSoft : Theme.inkMuted)
                            font.family: Theme.font
                            font.pixelSize: 13
                            font.weight: parent.active ? Theme.wSemiBold : Theme.wMedium
                            Behavior on color { ColorAnimation { duration: 190 } }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.tabSelected(modelData.id)
                        }
                    }
                }
            }
        }

        // ——— Right cluster: search + window controls ———
        Item {
            id: rightCluster
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 124
            height: 36
            z: 3

            Row {
                anchors.centerIn: parent
                spacing: 4

                // Divider.
                Rectangle {
                    width: 1
                    height: 18
                    anchors.verticalCenter: parent.verticalCenter
                    color: "#1FFFFFFF"
                }

                // Search lens.
                Item {
                    width: 36
                    height: 36
                    anchors.verticalCenter: parent.verticalCenter
                    HoverHandler { id: searchHover; cursorShape: Qt.PointingHandCursor }
                    Rectangle {
                        anchors.fill: parent
                        radius: 18
                        color: "#FFFFFF"
                        opacity: root.searchOpen ? 0.12 : (searchHover.hovered ? 0.08 : 0.0)
                        Behavior on opacity { NumberAnimation { duration: 150 } }
                    }
                    Glyph {
                        anchors.centerIn: parent
                        name: "search"
                        size: 19
                        stroke: 1.6
                        color: root.searchOpen ? "#FFFFFF" : "#F1F1F1"
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.searchOpen ? root.closeSearch() : root.openSearch()
                    }
                }

                // Minimize.
                Item {
                    width: 36
                    height: 36
                    anchors.verticalCenter: parent.verticalCenter
                    HoverHandler { id: minHover; cursorShape: Qt.PointingHandCursor }
                    Rectangle {
                        anchors.fill: parent
                        radius: 18
                        color: "#FFFFFF"
                        opacity: minHover.hovered ? 0.08 : 0.0
                        Behavior on opacity { NumberAnimation { duration: 150 } }
                    }
                    Glyph {
                        anchors.centerIn: parent
                        name: "minus"
                        size: 19
                        stroke: 1.6
                        color: "#F1F1F1"
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: App.minimizeWindow(Window.window)
                    }
                }

                // Close.
                Item {
                    width: 36
                    height: 36
                    anchors.verticalCenter: parent.verticalCenter
                    HoverHandler { id: closeHover; cursorShape: Qt.PointingHandCursor }
                    Rectangle {
                        anchors.fill: parent
                        radius: 18
                        color: "#FFFFFF"
                        opacity: closeHover.hovered ? 0.08 : 0.0
                        Behavior on opacity { NumberAnimation { duration: 150 } }
                    }
                    Glyph {
                        anchors.centerIn: parent
                        name: "x"
                        size: 19
                        stroke: 1.6
                        color: "#F1F1F1"
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: App.closeWindow(Window.window)
                    }
                }
            }
        }

        // ——— Expanding glass search field ———
        GlassPanel {
            id: searchField
            anchors.right: rightCluster.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            height: 36
            width: root.searchOpen ? 340 : 0
            radius: 18
            clip: true
            visible: width > 0.5
            z: 4
            blur: Theme.frost
            backdrop: root.backdrop
            fillTop: "#2BFFFFFF"
            fillBottom: "#12FFFFFF"
            borderColor: "#3BFFFFFF"
            liquid: false
            sweep: false
            highlight: false
            opacity: root.searchOpen ? 1.0 : 0.0
            Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 120 } }

            Item {
                anchors.fill: parent
                opacity: root.searchOpen ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: root.searchOpen ? 120 : 90 } }

                TextInput {
                    id: searchInput
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 50
                    height: implicitHeight
                    color: Theme.ink
                    selectionColor: Theme.alpha(Theme.accent, 0.45)
                    selectedTextColor: Theme.accentInk
                    font.family: Theme.font
                    font.pixelSize: 13
                    font.weight: Theme.wRegular
                    selectByMouse: true
                    clip: true
                    onTextChanged: {
                        root.query = text
                        refresh()
                    }
                    onAccepted: {
                        if (root.displayItems.length > 0)
                            root.activate(root.displayItems[0])
                    }
                }
                Text {
                    visible: searchInput.text === ""
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Search macros, keys, settings…"
                    color: Theme.inkDim
                    font.family: Theme.font
                    font.pixelSize: 13
                    font.weight: Theme.wRegular
                }
                Item {
                    visible: searchInput.text !== ""
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    width: 26
                    height: 26
                    HoverHandler { id: clearHover; cursorShape: Qt.PointingHandCursor }
                    Rectangle {
                        anchors.fill: parent
                        radius: 13
                        color: "#FFFFFF"
                        opacity: clearHover.hovered ? 0.12 : 0.05
                        Behavior on opacity { NumberAnimation { duration: 120 } }
                    }
                    Glyph {
                        anchors.centerIn: parent
                        name: "x"
                        size: 13
                        stroke: 1.8
                        color: Theme.inkSoft
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            searchInput.text = ""
                            searchInput.forceActiveFocus()
                        }
                    }
                }
            }
        }
    }

    // ————————————————————————— Search results —————————————————————————
    GlassPanel {
        id: resultsPanel
        z: 20
        width: 392
        x: shelf.x + rightCluster.x - width - 8
        y: root.shelfY + root.shelfH + 8
        height: panelCol.implicitHeight + 16
        radius: 18
        blur: Theme.frost
        backdrop: root.backdrop
        shadow: true
        liquid: true
        sweep: true
        hoverSweep: false
        highlight: true
        fillTop: "#BF141414"
        fillBottom: "#B00A0A0A"
        borderColor: "#33FFFFFF"
        opacity: root.searchOpen ? 1.0 : 0.0
        visible: opacity > 0.001
        Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

        Column {
            id: panelCol
            x: 8
            y: 8
            width: parent.width - 16
            spacing: 0

            Item {
                width: parent.width
                height: 32
                Text {
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.panelTitle
                    color: Theme.inkDim
                    font.family: Theme.font
                    font.pixelSize: 12
                    font.weight: Theme.wMedium
                }
                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.query !== "" && root.displayItems.length > 0
                    text: "Enter to open"
                    color: Theme.inkFaint
                    font.family: Theme.font
                    font.pixelSize: 11
                    font.weight: Theme.wRegular
                }
            }

            Repeater {
                model: root.displayItems
                delegate: Rectangle {
                    id: resultRow
                    width: panelCol.width
                    height: 52
                    radius: 12
                    color: "transparent"
                    opacity: 0

                    readonly property bool hovered: rowHover.hovered

                    HoverHandler { id: rowHover; cursorShape: Qt.PointingHandCursor }
                    Component.onCompleted: rowIn.start()
                    NumberAnimation {
                        id: rowIn
                        target: resultRow
                        property: "opacity"
                        from: 0
                        to: 1
                        duration: 120
                        easing.type: Easing.OutCubic
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: 12
                        color: "#FFFFFF"
                        opacity: resultRow.hovered ? 0.07 : 0.0
                        Behavior on opacity { NumberAnimation { duration: 120 } }
                    }
                    Rectangle {
                        x: 10
                        anchors.verticalCenter: parent.verticalCenter
                        width: 32
                        height: 32
                        radius: 10
                        color: resultRow.hovered ? Theme.alpha(Theme.accent, 0.24) : "#14FFFFFF"
                        border.width: 1
                        border.color: resultRow.hovered ? Theme.alpha(Theme.accent, 0.48) : "#1CFFFFFF"
                        Behavior on color { ColorAnimation { duration: 140 } }
                        Glyph {
                            anchors.centerIn: parent
                            name: modelData.icon
                            size: 16
                            stroke: 1.7
                            color: resultRow.hovered ? "#FFFFFF" : Theme.inkSoft
                        }
                    }
                    Text {
                        x: 54
                        y: 9
                        width: parent.width - 54 - 92
                        text: modelData.title
                        color: Theme.ink
                        font.family: Theme.font
                        font.pixelSize: 13
                        font.weight: Theme.wMedium
                        elide: Text.ElideRight
                    }
                    Text {
                        x: 54
                        y: 27
                        width: parent.width - 54 - 92
                        text: modelData.desc
                        color: Theme.inkMuted
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Theme.wRegular
                        elide: Text.ElideRight
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.tabLabel
                        color: Theme.inkDim
                        font.family: Theme.font
                        font.pixelSize: 11
                        font.weight: Theme.wRegular
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.activate(modelData)
                    }
                }
            }

            // Empty state.
            Item {
                visible: root.query !== "" && root.displayItems.length === 0
                width: panelCol.width
                height: 74
                Rectangle {
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    width: 32
                    height: 32
                    radius: 10
                    color: "#10FFFFFF"
                    border.width: 1
                    border.color: "#1AFFFFFF"
                    Glyph {
                        anchors.centerIn: parent
                        name: "search"
                        size: 16
                        stroke: 1.7
                        color: Theme.inkDim
                    }
                }
                Text {
                    x: 54
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 70
                    text: "Nothing matches “" + root.query + "”"
                    color: Theme.inkMuted
                    font.family: Theme.font
                    font.pixelSize: 13
                    font.weight: Theme.wRegular
                    elide: Text.ElideRight
                }
            }
        }
    }
}
