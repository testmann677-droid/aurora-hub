import QtQuick
import AuroraHub

// Compact monochrome picker: brightness pad plus grey preset swatches.
// Strictly neutral: it only emits greys (R = G = B).
// Controlled: `color` comes from the parent; `picked(color)` fires on every user change.
Item {
    id: root

    property color color: "#E4E4E4"
    signal picked(color value)

    readonly property real padHeight: 104
    readonly property real hueHeight: 0
    readonly property real swatchSize: 22
    readonly property var presets: ["#E4E4E4", "#C9C9C9", "#A8A8A8", "#F4F4F4", "#8C8C8C", "#6E6E6E"]

    // Brightness 0..1. Kept as hsvV for compatibility with the previous picker.
    property real hsvH: 0.0
    property real hsvS: 0.0
    property real hsvV: 0.92

    // Guard against feedback loops when the parent writes back the colour we just emitted.
    property bool hasEmitted: false
    property real emittedR: 0
    property real emittedG: 0
    property real emittedB: 0

    implicitWidth: 280
    implicitHeight: padHeight + 14 + swatchSize + 4

    onColorChanged: {
        if (hasEmitted
                && Math.abs(color.r - emittedR) < 0.005
                && Math.abs(color.g - emittedG) < 0.005
                && Math.abs(color.b - emittedB) < 0.005)
            return
        syncFromColor(color)
    }

    Component.onCompleted: syncFromColor(color)

    function clamp01(x) {
        return Math.max(0, Math.min(1, x))
    }

    function syncFromColor(c) {
        var v = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
        hsvH = 0
        hsvS = 0
        hsvV = clamp01(v)
        padCanvas.requestPaint()
    }

    function emitCurrent() {
        var v = clamp01(root.hsvV)
        hasEmitted = true
        emittedR = v
        emittedG = v
        emittedB = v
        root.picked(Qt.rgba(v, v, v, 1.0))
    }

    function pickPreset(hex) {
        syncFromColor(Qt.color(hex))
        emitCurrent()
    }

    function colorMatches(hex) {
        var p = Qt.color(hex)
        var pv = 0.2126 * p.r + 0.7152 * p.g + 0.0722 * p.b
        var cv = 0.2126 * color.r + 0.7152 * color.g + 0.0722 * color.b
        return Math.abs(cv - pv) < 0.02
    }

    function roundRectPath(ctx, x, y, w, h, r) {
        var rr = Math.min(r, w / 2, h / 2)
        ctx.beginPath()
        ctx.moveTo(x + rr, y)
        ctx.lineTo(x + w - rr, y)
        ctx.arcTo(x + w, y, x + w, y + rr, rr)
        ctx.lineTo(x + w, y + h - rr)
        ctx.arcTo(x + w, y + h, x + w - rr, y + h, rr)
        ctx.lineTo(x + rr, y + h)
        ctx.arcTo(x, y + h, x, y + h - rr, rr)
        ctx.lineTo(x, y + rr)
        ctx.arcTo(x, y, x + rr, y, rr)
        ctx.closePath()
    }

    // ————————————————————————— Brightness pad —————————————————————————
    Item {
        id: pad
        x: 0
        y: 0
        width: root.width
        height: root.padHeight

        Canvas {
            id: padCanvas
            anchors.fill: parent
            antialiasing: true
            onPaint: {
                var ctx = getContext("2d")
                var w = width
                var h = height
                if (w <= 0 || h <= 0)
                    return
                ctx.clearRect(0, 0, w, h)
                ctx.save()
                root.roundRectPath(ctx, 0, 0, w, h, 12)
                ctx.clip()

                // Black to white, left to right. Top gloss adds the glass feel.
                var gv = ctx.createLinearGradient(0, 0, w, 0)
                gv.addColorStop(0.0, "#050505")
                gv.addColorStop(0.5, "#808080")
                gv.addColorStop(1.0, "#F4F4F4")
                ctx.fillStyle = gv
                ctx.fillRect(0, 0, w, h)

                var gg = ctx.createLinearGradient(0, 0, 0, h)
                gg.addColorStop(0.0, "rgba(255,255,255,0.16)")
                gg.addColorStop(0.35, "rgba(255,255,255,0.0)")
                gg.addColorStop(1.0, "rgba(0,0,0,0.18)")
                ctx.fillStyle = gg
                ctx.fillRect(0, 0, w, h)
                ctx.restore()
            }
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
        }

        Rectangle {
            anchors.fill: parent
            radius: 12
            antialiasing: true
            color: "transparent"
            border.width: 1
            border.color: "#2EFFFFFF"
        }

        // Draggable brightness thumb.
        Item {
            id: svDot
            width: 18
            height: 26
            x: Math.max(11, Math.min(pad.width - 11, pad.width * root.hsvV)) - width / 2
            y: (pad.height - height) / 2

            Rectangle {
                anchors.centerIn: parent
                width: 20
                height: 28
                radius: 10
                color: "#55000000"
            }
            Rectangle {
                anchors.centerIn: parent
                width: 14
                height: 22
                radius: 7
                color: Qt.rgba(root.hsvV, root.hsvV, root.hsvV, 1.0)
                border.width: 2
                border.color: "#FFFFFF"
                antialiasing: true
            }
            Rectangle {
                anchors.centerIn: parent
                width: 18
                height: 26
                radius: 9
                color: "transparent"
                border.width: 1
                border.color: "#66000000"
                antialiasing: true
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            preventStealing: true

            function apply(mx) {
                root.hsvS = 0
                root.hsvH = 0
                root.hsvV = root.clamp01(mx / Math.max(1, pad.width))
                padCanvas.requestPaint()
                root.emitCurrent()
            }
            onPressed: (mouse) => apply(mouse.x)
            onPositionChanged: (mouse) => {
                if (pressed)
                    apply(mouse.x)
            }
        }
    }

    // ————————————————————————— Grey preset swatches —————————————————————————
    Item {
        id: presetRow
        x: 0
        y: pad.height + 16
        width: root.width
        height: root.swatchSize + 2

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            Repeater {
                model: root.presets
                delegate: Item {
                    id: swatch
                    readonly property bool active: root.colorMatches(modelData)
                    width: root.swatchSize
                    height: root.swatchSize

                    HoverHandler { id: swatchHover; cursorShape: Qt.PointingHandCursor }

                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width + 6
                        height: width
                        radius: width / 2
                        color: "transparent"
                        border.width: 1
                        border.color: swatch.active ? "#D9FFFFFF"
                                      : (swatchHover.hovered ? "#59FFFFFF" : "transparent")
                        Behavior on border.color { ColorAnimation { duration: 130 } }
                    }
                    Rectangle {
                        anchors.centerIn: parent
                        width: root.swatchSize
                        height: root.swatchSize
                        radius: width / 2
                        antialiasing: true
                        color: modelData
                        border.width: 1
                        border.color: "#33FFFFFF"
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.pickPreset(modelData)
                    }
                }
            }
        }
    }
}
