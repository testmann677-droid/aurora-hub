import QtQuick
import AuroraHub
import QtQuick.Window

// Floating glass shelf: brand menu, liquid tab pills, search, window controls.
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
            var w = Math.max(56, Math.round(tabMetrics.width) + 34)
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
                if (it.kind === "tab" || it.kind === "settings" || it.kind === "about")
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
        font.weight: Theme.wMedium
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
        blur: 0.92
        backdrop: root.backdrop
        shadow: true
        fillTop: "#17FFFFFF"
        fillBottom: "#09FFFFFF"
        borderColor: "#26FFFFFF"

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
                opacity: brandHover.hovered ? 0.065 : 0.0
                Behavior on opacity { NumberAnimation { duration: 150 } }
            }
            Row {
                id: brandRow
                anchors.centerIn: parent
                spacing: 9

                Item {
                    width: 28
                    height: 28
                    Rectangle {
                        anchors.fill: parent
                        radius: 9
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
                        size: 19
                        stroke: 2.0
                        color: "#FFFFFF"
                    }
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
        Rectangle {
            id: track
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            width: root.trackWidth
            height: 44
            radius: 22
            antialiasing: true
            color: "#2A000000"
            border.width: 1
            border.color: "#14FFFFFF"
            opacity: root.searchOpen ? 0.0 : 1.0
            scale: root.searchOpen ? 0.94 : 1.0
            enabled: !root.searchOpen
            Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

            // Sliding active pill.
            Rectangle {
                id: activePill
                visible: root.tabWidths.length > 0
                y: 4
                height: 36
                radius: 18
                antialiasing: true
                width: root.tabWidths.length > 0 ? root.tabWidths[Math.min(root.activeIndex(), root.tabWidths.length - 1)] : 0
                x: root.tabXs.length > 0 ? root.tabXs[Math.min(root.activeIndex(), root.tabXs.length - 1)] : 0
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#3AFFFFFF" }
                    GradientStop { position: 0.55; color: "#2AEADFFF" }
                    GradientStop { position: 1.0; color: "#22C6B1FF" }
                }
                border.width: 1
                border.color: "#42FFFFFF"

                Behavior on x { SpringAnimation { spring: 3.2; damping: 0.42; mass: 0.7; epsilon: 0.4 } }
                Behavior on width { SpringAnimation { spring: 3.2; damping: 0.46; mass: 0.7; epsilon: 0.4 } }

                Rectangle {
                    x: 12
                    y: 1.5
                    width: parent.width - 24
                    height: 1
                    radius: 0.5
                    color: "#5CFFFFFF"
                }
            }

            Repeater {
                model: root.tabsModel
                delegate: Item {
                    x: root.tabXs.length > index ? root.tabXs[index] : 0
                    y: 4
                    width: root.tabWidths.length > index ? root.tabWidths[index] : 60
                    height: 36

                    readonly property bool active: modelData.id === root.currentTab
                    HoverHandler { id: tabHover; cursorShape: Qt.PointingHandCursor }

                    Rectangle {
                        anchors.fill: parent
                        radius: 18
                        color: "#FFFFFF"
                        opacity: (!parent.active && tabHover.hovered) ? 0.055 : 0.0
                        Behavior on opacity { NumberAnimation { duration: 130 } }
                    }
                    Text {
                        anchors.centerIn: parent
                        text: modelData.label
                        color: parent.active ? "#FFFFFF" : "#A6A4B3"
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

        // ——— Window controls ———
        Item {
            id: rightCluster
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 112
            height: 40

            Row {
                anchors.centerIn: parent
                spacing: 2

                // Search lens.
                Item {
                    width: 36
                    height: 36
                    HoverHandler { id: searchHover; cursorShape: Qt.PointingHandCursor }
                    Rectangle {
                        anchors.fill: parent
                        radius: 18
                        color: "#FFFFFF"
                        opacity: root.searchOpen ? 0.11 : (searchHover.hovered ? 0.075 : 0.0)
                        Behavior on opacity { NumberAnimation { duration: 150 } }
                    }
                    Glyph {
                        anchors.centerIn: parent
                        name: "search"
                        size: 19
                        stroke: 1.6
                        color: root.searchOpen ? "#FFFFFF" : "#F1F0F5"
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
                    HoverHandler { id: minHover; cursorShape: Qt.PointingHandCursor }
                    Rectangle {
                        anchors.fill: parent
                        radius: 18
                        color: "#FFFFFF"
                        opacity: minHover.hovered ? 0.075 : 0.0
                        Behavior on opacity { NumberAnimation { duration: 150 } }
                    }
                    Glyph {
                        anchors.centerIn: parent
                        name: "minus"
                        size: 19
                        stroke: 1.6
                        color: "#F1F0F5"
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
                    HoverHandler { id: closeHover; cursorShape: Qt.PointingHandCursor }
                    Rectangle {
                        anchors.fill: parent
                        radius: 18
                        color: "#FFFFFF"
                        opacity: closeHover.hovered ? 0.075 : 0.0
                        Behavior on opacity { NumberAnimation { duration: 150 } }
                    }
                    Glyph {
                        anchors.centerIn: parent
                        name: "x"
                        size: 19
                        stroke: 1.6
                        color: "#F1F0F5"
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
        Rectangle {
            id: searchField
            anchors.right: rightCluster.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            height: 36
            width: root.searchOpen ? 360 : 0
            radius: 18
            antialiasing: true
            clip: true
            visible: width > 0.5
            color: "transparent"
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#24FFFFFF" }
                GradientStop { position: 1.0; color: "#0FFFFFFF" }
            }
            border.width: 1
            border.color: "#33FFFFFF"
            opacity: root.searchOpen ? 1.0 : 0.0
            Behavior on width { NumberAnimation { duration: 460; easing.type: Easing.OutExpo } }
            Behavior on opacity { NumberAnimation { duration: 180 } }

            Rectangle {
                x: 14
                y: 1.5
                width: parent.width - 28
                height: 1
                radius: 0.5
                color: "#4DFFFFFF"
                opacity: root.searchOpen ? 1 : 0
            }

            Item {
                anchors.fill: parent
                opacity: root.searchOpen ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: root.searchOpen ? 220 : 100 } }

                TextInput {
                    id: searchInput
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 50
                    height: implicitHeight
                    color: Theme.ink
                    selectionColor: "#66A98CF0"
                    selectedTextColor: "#FFFFFF"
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
                        opacity: clearHover.hovered ? 0.10 : 0.04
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
        width: 360
        x: shelf.x + rightCluster.x - width - 8
        y: root.shelfY + root.shelfH + 8 + (root.searchOpen ? 0 : -8)
        height: panelCol.implicitHeight + 16
        radius: 18
        blur: 0.9
        backdrop: root.backdrop
        shadow: true
        fillTop: "#DB17171E"
        fillBottom: "#DB0F0F14"
        borderColor: "#2BFFFFFF"
        opacity: root.searchOpen ? 1.0 : 0.0
        visible: opacity > 0.001
        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }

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
                    Component.onCompleted: {
                        rowIn.start()
                    }
                    ParallelAnimation {
                        id: rowIn
                        NumberAnimation { target: resultRow; property: "opacity"; from: 0; to: 1; duration: 240; easing.type: Easing.OutCubic }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: 12
                        color: "#FFFFFF"
                        opacity: resultRow.hovered ? 0.065 : 0.0
                        Behavior on opacity { NumberAnimation { duration: 120 } }
                    }
                    Rectangle {
                        x: 10
                        anchors.verticalCenter: parent.verticalCenter
                        width: 32
                        height: 32
                        radius: 10
                        color: resultRow.hovered ? "#1FFFFFFF" : "#12FFFFFF"
                        border.width: 1
                        border.color: "#18FFFFFF"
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
                    color: "#0FFFFFFF"
                    border.width: 1
                    border.color: "#16FFFFFF"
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
