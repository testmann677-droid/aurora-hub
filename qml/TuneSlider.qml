import QtQuick
import AuroraHub

// Tick-ruler slider used in the tune sheet. Controlled: emits `edited`, the parent owns `value`.
// The number and ticks roll smoothly toward the new value.
Item {
    id: root

    property string label: ""
    property real value: 15
    property real from: 0
    property real to: 60
    property real step: 1
    property string unit: "ms"
    signal edited(real value)

    implicitHeight: 96
    height: implicitHeight

    readonly property real fraction: Math.max(0, Math.min(1, (value - from) / Math.max(0.0001, to - from)))
    readonly property real shownFraction: Math.max(0, Math.min(1, (shownValue - from) / Math.max(0.0001, to - from)))

    // Rolling readout: follows `value` with a short eased animation.
    property real shownValue: value
    Behavior on shownValue {
        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
    }

    onShownValueChanged: ticks.requestPaint()
    onWidthChanged: ticks.requestPaint()

    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }

    Text {
        id: labelText
        x: 0
        y: 0
        text: root.label
        color: Theme.inkSoft
        font.family: Theme.font
        font.pixelSize: 13
        font.weight: Theme.wMedium
    }
    Text {
        id: valueText
        x: 0
        y: labelText.height + 4
        text: Math.round(root.shownValue)
        color: Theme.ink
        font.family: Theme.font
        font.pixelSize: 22
        font.weight: Theme.wSemiBold
        font.letterSpacing: -0.3
        font.features: ({ "tnum": 1 })
    }
    Text {
        anchors.left: valueText.right
        anchors.leftMargin: 5
        anchors.baseline: valueText.baseline
        text: root.unit
        color: Theme.inkDim
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Theme.wRegular
    }

    Canvas {
        id: ticks
        x: 0
        y: valueText.y + valueText.height + 6
        width: root.width
        height: 24
        antialiasing: true
        onPaint: {
            var ctx = getContext("2d")
            var w = width
            var h = height
            if (w <= 0 || h <= 0)
                return
            ctx.clearRect(0, 0, w, h)
            var n = Math.max(8, Math.min(60, Math.round(w / 9)))
            var pad = 2
            var span = w - pad * 2
            var frac = root.shownFraction
            ctx.lineCap = "round"
            for (var i = 0; i < n; i++) {
                var f = i / (n - 1)
                var x = pad + f * span
                var active = f <= frac + 0.0001
                var near = Math.abs(f - frac) < 0.5 / (n - 1)
                ctx.beginPath()
                ctx.lineWidth = near ? 2.6 : 2.0
                ctx.strokeStyle = active
                    ? (near ? "rgba(244,244,244,0.98)" : "rgba(228,228,228," + (0.50 + 0.38 * f).toFixed(3) + ")")
                    : "rgba(255,255,255,0.17)"
                var top = near ? 3 : (active ? 6 : 7)
                ctx.moveTo(x, top)
                ctx.lineTo(x, h - 3)
                ctx.stroke()
            }
        }
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
    }

    MouseArea {
        x: 0
        y: ticks.y - 8
        width: root.width
        height: ticks.height + 16
        cursorShape: Qt.PointingHandCursor
        preventStealing: true

        function apply(mx) {
            var pad = 2
            var span = Math.max(1, ticks.width - pad * 2)
            var f = Math.max(0, Math.min(1, (mx - pad) / span))
            var raw = root.from + f * (root.to - root.from)
            var snapped = Math.round(raw / root.step) * root.step
            snapped = Math.max(root.from, Math.min(root.to, snapped))
            if (snapped !== root.value)
                root.edited(snapped)
        }
        onPressed: (mouse) => apply(mouse.x)
        onPositionChanged: (mouse) => { if (pressed) apply(mouse.x) }
    }
}
