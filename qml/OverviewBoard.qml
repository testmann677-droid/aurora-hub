import QtQuick
import AuroraHub
import "MacroData.js" as Data

// Overview v2 — bento "mission control" board.
// Sits below the always-visible top bar (content starts at y = 88) and ends above the floating dock.
Item {
    id: root

    property Item backdrop: null
    property var stateFor: function(tabId, rowId) { return false }
    property int rev: 0
    property bool running: false
    property int onCount: 0
    property int comboOn: 0
    property int comboTotal: 0

    signal tabChosen(string tabId)
    signal brandRequested(var anchor)
    signal searchRequested()
    signal exitRequested()
    signal runningToggled()

    // ——— Geometry tokens ———
    readonly property real marginX: 22
    readonly property real contentTop: 88
    readonly property real gap: 14
    readonly property bool compact: root.height < 720
    readonly property real contentW: root.width - 44
    readonly property real contentH: root.height - contentTop - 86
    readonly property real heroW: Math.max(268, Math.min(300, Math.round(root.width * 0.26)))
    readonly property real rx: marginX + heroW + gap
    readonly property real rw: contentW - heroW - gap
    readonly property real tileW: (rw - gap) / 2
    readonly property real tileH: (contentH - gap) / 2
    readonly property real dockW: Math.min(root.width - 44, 560)
    readonly property real dockY: root.height - 70

    // ——— Static data ———
    readonly property var tileCats: [
        { tabId: "editing", label: "Editing", icon: "layout-grid" },
        { tabId: "building", label: "Building", icon: "grid-2x2" },
        { tabId: "movement", label: "Movement", icon: "chevrons-right" },
        { tabId: "utility", label: "Utility", icon: "zap" }
    ]
    readonly property var catModel: [
        { tabId: "editing", label: "Editing", icon: "layout-grid" },
        { tabId: "building", label: "Building", icon: "grid-2x2" },
        { tabId: "movement", label: "Movement", icon: "chevrons-right" },
        { tabId: "utility", label: "Utility", icon: "zap" }
    ]
    readonly property int totalModules: {
        var n = 0
        for (var i = 0; i < catModel.length; i++)
            n += rowsOf(catModel[i].tabId).length
        return n + root.comboTotal
    }
    readonly property real ratio: Math.max(0, Math.min(1, root.onCount / Math.max(1, root.totalModules)))

    property bool intro: false
    property bool active: false
    onActiveChanged: {
        if (active) {
            intro = false
            introTimer.restart()
        }
    }
    readonly property real shownProgress: root.intro ? root.ratio : 0
    onShownProgressChanged: if (root.intro && gaugeCanvas) gaugeCanvas.requestPaint()

    // ——— Helpers ———
    function rowsOf(tabId) {
        return Data.rows[tabId] || []
    }
    function countOn(tabId) {
        root.rev
        var list = rowsOf(tabId)
        var n = 0
        for (var i = 0; i < list.length; i++) {
            if (root.stateFor(tabId, list[i].id))
                n += 1
        }
        if (tabId === "utility")
            n += root.comboOn
        return n
    }
    function visibleRows(tabId) {
        var list = rowsOf(tabId)
        var maxRows = root.compact ? 4 : 5
        return list.length > maxRows ? list.slice(0, maxRows) : list
    }
    function moreCount(tabId) {
        var maxRows = root.compact ? 4 : 5
        return Math.max(0, rowsOf(tabId).length - maxRows)
    }
    function accentCss(a) {
        return "rgba(" + Math.round(Theme.accent.r * 255) + ","
                + Math.round(Theme.accent.g * 255) + ","
                + Math.round(Theme.accent.b * 255) + "," + a + ")"
    }
    function paintGauge(ctx) {
        var w = gaugeCanvas.width
        var h = gaugeCanvas.height
        if (w <= 0 || h <= 0)
            return
        ctx.clearRect(0, 0, w, h)
        var cx = w / 2
        var cy = h / 2
        var rad = Math.max(4, Math.min(w, h) / 2 - 6)

        // Faint accent tint inside the ring.
        var g = ctx.createRadialGradient(cx, cy, rad * 0.2, cx, cy, rad)
        g.addColorStop(0.0, root.accentCss(0.10))
        g.addColorStop(1.0, root.accentCss(0.0))
        ctx.fillStyle = g
        ctx.beginPath()
        ctx.arc(cx, cy, rad, 0, Math.PI * 2)
        ctx.fill()

        // Track.
        ctx.lineCap = "round"
        ctx.lineWidth = 8
        ctx.strokeStyle = "rgba(255,255,255,0.10)"
        ctx.beginPath()
        ctx.arc(cx, cy, rad, 0, Math.PI * 2)
        ctx.stroke()

        // Progress arc with a soft glow pass underneath.
        var frac = Math.max(0.0, Math.min(1.0, root.shownProgress))
        if (frac > 0.002) {
            var a0 = -Math.PI / 2
            var a1 = a0 + frac * Math.PI * 2
            ctx.lineWidth = 12
            ctx.strokeStyle = root.accentCss(0.20)
            ctx.beginPath()
            ctx.arc(cx, cy, rad, a0, a1)
            ctx.stroke()
            ctx.lineWidth = 8
            ctx.strokeStyle = root.accentCss(1.0)
            ctx.beginPath()
            ctx.arc(cx, cy, rad, a0, a1)
            ctx.stroke()
        }
    }

    Timer {
        id: introTimer
        interval: 160
        running: root.active
        onTriggered: root.intro = true
    }

    // ————————————————————————— Hero: active modules —————————————————————————
    Item {
        id: hero
        x: root.marginX
        y: root.contentTop
        width: root.heroW
        height: root.contentH
        opacity: root.active ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutQuad } }

        HoverHandler { id: heroHover }

        Item {
            id: heroContent
            x: 0
            y: 0
            width: hero.width
            height: hero.height

            readonly property real pad: 20
            readonly property real innerW: width - pad * 2
            readonly property real gaugeD: root.compact ? 132 : 168

            GlassPanel {
                anchors.fill: parent
                radius: 22
                blur: root.backdrop !== null ? Theme.frost : 0.0
                backdrop: root.backdrop
                shadow: true
                fillTop: "#16FFFFFF"
                fillBottom: "#07FFFFFF"
                borderColor: heroHover.hovered ? "#3AFFFFFF" : "#24FFFFFF"
                liquid: true
                sweep: true
                hoverSweep: false
                Behavior on borderColor { ColorAnimation { duration: 120 } }
            }

            // Header.
            Text {
                x: heroContent.pad
                y: heroContent.pad + 2
                text: "Active modules"
                color: Theme.inkMuted
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: Theme.wMedium
            }
            Rectangle {
                id: heroStatePill
                anchors.right: parent.right
                anchors.rightMargin: heroContent.pad
                y: heroContent.pad - 3
                width: heroPillRow.implicitWidth + 16
                height: 22
                radius: 11
                color: "#0CFFFFFF"
                border.width: 1
                border.color: "#18FFFFFF"

                Row {
                    id: heroPillRow
                    anchors.centerIn: parent
                    spacing: 5
                    Item {
                        width: 6
                        height: 16
                        Rectangle {
                            width: 6
                            height: 6
                            radius: 3
                            anchors.centerIn: parent
                            color: root.running ? Theme.accent : "#6E6E6E"
                            Behavior on color { ColorAnimation { duration: 120 } }
                        }
                    }
                    Text {
                        text: root.running ? "Running" : "Paused"
                        color: root.running ? Theme.inkSoft : Theme.inkDim
                        font.family: Theme.font
                        font.pixelSize: 11
                        font.weight: Theme.wMedium
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }
                }
            }

            // Ring gauge with the big count in the middle.
            Item {
                id: gaugeBox
                x: (heroContent.width - width) / 2
                y: root.compact ? 44 : 52
                width: heroContent.gaugeD
                height: heroContent.gaugeD

                Canvas {
                    id: gaugeCanvas
                    anchors.fill: parent
                    antialiasing: true
                    onPaint: root.paintGauge(getContext("2d"))
                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()
                }
                Column {
                    anchors.centerIn: parent
                    spacing: -2
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.onCount
                        color: Theme.ink
                        font.family: Theme.font
                        font.pixelSize: root.compact ? 40 : 46
                        font.weight: Theme.wSemiBold
                        font.letterSpacing: -1.2
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "of " + root.totalModules + " on"
                        color: Theme.inkMuted
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Theme.wRegular
                    }
                }
            }

            // Status pill.
            Rectangle {
                id: heroStatus
                anchors.horizontalCenter: parent.horizontalCenter
                y: gaugeBox.y + gaugeBox.height + (root.compact ? 10 : 14)
                width: heroStatusRow.implicitWidth + 28
                height: 34
                radius: 17
                color: "#0BFFFFFF"
                border.width: 1
                border.color: "#16FFFFFF"

                Row {
                    id: heroStatusRow
                    anchors.centerIn: parent
                    spacing: 7
                    Item {
                        width: 7
                        height: 18
                        Rectangle {
                            width: 7
                            height: 7
                            radius: 3.5
                            anchors.centerIn: parent
                            color: root.running ? Theme.accent : "#6E6E6E"
                            Behavior on color { ColorAnimation { duration: 120 } }
                        }
                    }
                    Text {
                        text: root.running ? "Running, " + root.onCount + " on" : "Paused, F8 to start"
                        color: root.running ? Theme.inkSoft : Theme.inkDim
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Theme.wMedium
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }
                }
            }

            // Primary action.
            PillButton {
                id: heroRunBtn
                x: heroContent.pad
                y: heroStatus.y + heroStatus.height + (root.compact ? 10 : 12)
                width: heroContent.innerW
                height: 42
                primary: true
                icon: root.running ? "pause" : "play"
                text: root.running ? "Pause macros" : "Run macros"
                onClicked: root.runningToggled()
            }

            // Breakdown by tab (regular size only).
            Text {
                id: heroByTab
                visible: !root.compact
                x: heroContent.pad
                y: heroRunBtn.y + heroRunBtn.height + 18
                text: "By tab"
                color: Theme.inkDim
                font.family: Theme.font
                font.pixelSize: 11
                font.weight: Theme.wMedium
            }
            Column {
                id: heroBreak
                visible: !root.compact
                x: heroContent.pad
                y: heroByTab.y + 22
                width: heroContent.innerW
                spacing: 0

                Repeater {
                    model: root.catModel
                    delegate: Item {
                        id: breakRow
                        readonly property int n: { root.rev; return root.countOn(modelData.tabId) }
                        readonly property int t: root.rowsOf(modelData.tabId).length
                        width: heroBreak.width
                        height: 28

                        HoverHandler { id: breakHover; cursorShape: Qt.PointingHandCursor }

                        Rectangle {
                            anchors.fill: parent
                            radius: 8
                            color: "#FFFFFF"
                            opacity: breakHover.hovered ? 0.055 : 0.0
                            Behavior on opacity { NumberAnimation { duration: 120 } }
                        }
                        Glyph {
                            x: 8
                            anchors.verticalCenter: parent.verticalCenter
                            name: modelData.icon
                            size: 14
                            stroke: 1.7
                            color: breakRow.n > 0 ? Theme.accent : Theme.inkMuted
                        }
                        Text {
                            x: 30
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label
                            color: Theme.inkSoft
                            font.family: Theme.font
                            font.pixelSize: 12
                            font.weight: Theme.wMedium
                        }
                        Text {
                            id: breakCount
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            text: breakRow.n + "/" + breakRow.t
                            color: Theme.inkDim
                            font.family: Theme.font
                            font.pixelSize: 11
                            font.weight: Theme.wRegular
                        }
                        Rectangle {
                            anchors.right: breakCount.left
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            width: 56
                            height: 4
                            radius: 2
                            color: "#14FFFFFF"
                            Rectangle {
                                width: breakRow.t > 0 ? Math.round(56 * breakRow.n / breakRow.t) : 0
                                height: 4
                                radius: 2
                                color: Theme.accent
                                Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutQuad } }
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.tabChosen(modelData.tabId)
                        }
                    }
                }
            }

            // Compact caption.
            Text {
                visible: root.compact
                anchors.horizontalCenter: parent.horizontalCenter
                y: heroRunBtn.y + heroRunBtn.height + 14
                text: "Across 4 tabs · " + root.totalModules + " modules"
                color: Theme.inkDim
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: Theme.wRegular
            }
        }
    }

    // ————————————————————————— Category tiles —————————————————————————
    Repeater {
        model: root.tileCats
        delegate: Item {
            id: tile
            readonly property string tabId: modelData.tabId
            readonly property string label: modelData.label
            readonly property string icon: modelData.icon
            readonly property int onN: { root.rev; return root.countOn(tabId) }
            readonly property real rowH: root.compact ? 24 : 26
            property bool hovered: false

            x: root.rx + (index % 2) * (root.tileW + root.gap)
            y: root.contentTop + Math.floor(index / 2) * (root.tileH + root.gap)
            width: root.tileW
            height: root.tileH
            opacity: root.active ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutQuad } }

            HoverHandler {
                id: tileHover
                onHoveredChanged: tile.hovered = hovered
            }

            Item {
                id: tileContent
                x: 0
                y: 0
                width: tile.width
                height: tile.height

                readonly property real pad: 16
                readonly property real innerW: width - pad * 2
                readonly property real innerH: height - pad * 2

                GlassPanel {
                    anchors.fill: parent
                    radius: 22
                    blur: root.backdrop !== null ? Theme.frost : 0.0
                    backdrop: root.backdrop
                    shadow: false
                    fillTop: "#16FFFFFF"
                    fillBottom: "#07FFFFFF"
                    borderColor: tile.hovered ? "#40FFFFFF" : "#24FFFFFF"
                    liquid: true
                    sweep: false
                    hoverSweep: false
                    Behavior on borderColor { ColorAnimation { duration: 120 } }
                }

                // Header row.
                Item {
                    id: tileHeader
                    x: tileContent.pad
                    y: tileContent.pad
                    width: tileContent.innerW
                    height: 34

                    Rectangle {
                        x: 0
                        anchors.verticalCenter: parent.verticalCenter
                        width: 28
                        height: 28
                        radius: 10
                        antialiasing: true
                        color: tile.onN > 0 ? "#1FFFFFFF" : "#12FFFFFF"
                        border.width: 1
                        border.color: tile.onN > 0 ? "#55FFFFFF" : "#1CFFFFFF"
                        Glyph {
                            anchors.centerIn: parent
                            name: tile.icon
                            size: 16
                            stroke: 1.7
                            color: tile.onN > 0 ? Theme.accent : Theme.inkSoft
                        }
                    }
                    Text {
                        x: 38
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(0, parent.width - 38 - 68)
                        text: tile.label
                        color: Theme.ink
                        font.family: Theme.font
                        font.pixelSize: 14
                        font.weight: Theme.wSemiBold
                        elide: Text.ElideRight
                    }
                    Glyph {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        name: "chevron-right"
                        size: 14
                        stroke: 1.8
                        color: tile.hovered ? Theme.inkSoft : Theme.inkFaint
                        Behavior on color { ColorAnimation { duration: 140 } }
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 18
                        anchors.verticalCenter: parent.verticalCenter
                        text: tile.onN + " on"
                        color: Theme.inkMuted
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Theme.wMedium
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.tabChosen(tile.tabId)
                    }
                }

                // Mini rows.
                Item {
                    id: tileRows
                    x: tileContent.pad
                    y: tileContent.pad + 34 + 8
                    width: tileContent.innerW
                    height: Math.max(0, tileContent.innerH - 42)

                    Repeater {
                        model: root.visibleRows(tile.tabId)
                        delegate: Item {
                            id: miniRow
                            readonly property bool on: { root.rev; return root.stateFor(tile.tabId, modelData.id) }
                            y: index * tile.rowH
                            width: tileRows.width
                            height: tile.rowH

                            HoverHandler { id: miniHover; cursorShape: Qt.PointingHandCursor }

                            Rectangle {
                                anchors.fill: parent
                                radius: 8
                                color: "#FFFFFF"
                                opacity: miniHover.hovered ? 0.05 : 0.0
                                Behavior on opacity { NumberAnimation { duration: 120 } }
                            }
                            Rectangle {
                                x: 2
                                anchors.verticalCenter: parent.verticalCenter
                                width: 6
                                height: 6
                                radius: 3
                                color: miniRow.on ? Theme.accent : "transparent"
                                border.width: miniRow.on ? 0 : 1
                                border.color: "#59FFFFFF"
                            }
                            Text {
                                x: 16
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.max(0, parent.width - 20)
                                text: modelData.title
                                color: miniHover.hovered ? Theme.ink : (miniRow.on ? Theme.inkSoft : "#A8A8A8")
                                font.family: Theme.font
                                font.pixelSize: 12
                                font.weight: miniRow.on ? Theme.wMedium : Theme.wRegular
                                elide: Text.ElideRight
                                Behavior on color { ColorAnimation { duration: 120 } }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.tabChosen(tile.tabId)
                            }
                        }
                    }

                    Text {
                        visible: root.rowsOf(tile.tabId).length === 0
                        x: 16
                        y: 4
                        text: "No modules"
                        color: Theme.inkDim
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Theme.wRegular
                    }

                    Item {
                        id: moreRow
                        visible: root.moreCount(tile.tabId) > 0
                        x: 0
                        y: root.visibleRows(tile.tabId).length * tile.rowH
                        width: tileRows.width
                        height: 18

                        HoverHandler { id: moreHover; cursorShape: Qt.PointingHandCursor }

                        Text {
                            x: 16
                            anchors.verticalCenter: parent.verticalCenter
                            text: "+" + root.moreCount(tile.tabId) + " more"
                            color: moreHover.hovered ? Theme.inkSoft : Theme.inkDim
                            font.family: Theme.font
                            font.pixelSize: 11
                            font.weight: Theme.wRegular
                            Behavior on color { ColorAnimation { duration: 120 } }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.tabChosen(tile.tabId)
                        }
                    }
                }
            }
        }
    }

    // ————————————————————————— Bottom dock —————————————————————————
    Item {
        id: dockWrap
        x: (root.width - root.dockW) / 2
        y: root.dockY
        width: root.dockW
        height: 50
        opacity: root.active ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutQuad } }

        Item {
            id: dockContent
            x: 0
            y: 0
            width: dockWrap.width
            height: dockWrap.height

            GlassPanel {
                anchors.fill: parent
                radius: 25
                blur: root.backdrop !== null ? Theme.frost : 0.0
                backdrop: root.backdrop
                shadow: true
                fillTop: "#17FFFFFF"
                fillBottom: "#09FFFFFF"
                borderColor: "#28FFFFFF"
                liquid: true
                sweep: true
                hoverSweep: false
            }

            // Brand chip.
            Item {
                id: dockBrand
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                width: dockBrandRow.implicitWidth + 18
                height: 38

                HoverHandler { id: dockBrandHover; cursorShape: Qt.PointingHandCursor }

                Rectangle {
                    anchors.fill: parent
                    radius: 13
                    color: "#FFFFFF"
                    opacity: dockBrandHover.hovered ? 0.07 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 140 } }
                }
                Row {
                    id: dockBrandRow
                    anchors.centerIn: parent
                    spacing: 8
                    Image {
                        width: 20
                        height: 20
                        source: "qrc:/assets/icons/app-64.png"
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        mipmap: true
                    }
                    Item {
                        width: brandWord.implicitWidth
                        height: 20
                        Text {
                            id: brandWord
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Aurora Hub"
                            color: Theme.ink
                            font.family: Theme.font
                            font.pixelSize: 13
                            font.weight: Theme.wSemiBold
                        }
                    }
                    Item {
                        width: 13
                        height: 20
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
                width: dockStatusRow.implicitWidth
                height: 24

                Row {
                    id: dockStatusRow
                    anchors.centerIn: parent
                    spacing: 7
                    Item {
                        width: 6
                        height: 16
                        Rectangle {
                            width: 6
                            height: 6
                            radius: 3
                            anchors.centerIn: parent
                            color: root.running ? Theme.accent : "#6E6E6E"
                            Behavior on color { ColorAnimation { duration: 120 } }
                        }
                    }
                    Item {
                        width: dockStatusText.implicitWidth
                        height: 16
                        Text {
                            id: dockStatusText
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.running ? "Running, " + root.onCount + " on" : "Paused, F8 to start"
                            color: root.running ? Theme.inkSoft : Theme.inkDim
                            font.family: Theme.font
                            font.pixelSize: 12
                            font.weight: Theme.wMedium
                            Behavior on color { ColorAnimation { duration: 120 } }
                        }
                    }
                }
            }

            // Right cluster: search, hairline, back to hub.
            Row {
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Item {
                    width: 32
                    height: 32
                    HoverHandler { id: dockSearchHover; cursorShape: Qt.PointingHandCursor }
                    Rectangle {
                        anchors.fill: parent
                        radius: 16
                        color: "#FFFFFF"
                        opacity: dockSearchHover.hovered ? 0.08 : 0.0
                        Behavior on opacity { NumberAnimation { duration: 140 } }
                    }
                    Glyph {
                        anchors.centerIn: parent
                        name: "search"
                        size: 17
                        stroke: 1.7
                        color: dockSearchHover.hovered ? Theme.ink : Theme.inkSoft
                        Behavior on color { ColorAnimation { duration: 140 } }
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
                        opacity: dockExitHover.hovered ? 0.08 : 0.0
                        Behavior on opacity { NumberAnimation { duration: 140 } }
                    }
                    Glyph {
                        anchors.centerIn: parent
                        name: "panel-top"
                        size: 17
                        stroke: 1.7
                        color: dockExitHover.hovered ? Theme.ink : Theme.inkSoft
                        Behavior on color { ColorAnimation { duration: 140 } }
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
}
