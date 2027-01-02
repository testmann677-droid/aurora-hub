import QtQuick
import AuroraHub

// Small non-interactive preview of a background style for the settings sheet.
// Modes: "tame" (default), "vivid", "fade", "waves", "plain". `tint` is the topography line colour.
Item {
    id: root

    property string mode: "tame"
    property color tint: "#E4E4E4"

    onModeChanged: canvas.requestPaint()
    onTintChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()

    // Monochrome only: fold any tint down to its grey luminance before drawing.
    function rgba(c, a) {
        var v = Math.round((0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b) * 255)
        return "rgba(" + v + "," + v + "," + v + "," + a.toFixed(3) + ")"
    }

    Canvas {
        id: canvas
        anchors.fill: parent
        antialiasing: true
        Component.onCompleted: requestPaint()
        onPaint: {
            var ctx = getContext("2d")
            var w = width
            var h = height
            if (w <= 0 || h <= 0)
                return
            ctx.clearRect(0, 0, w, h)

            if (root.mode === "vivid") {
                // Busy warped contours with fine micro lines, tinted.
                ctx.fillStyle = "#0C0C0C"
                ctx.fillRect(0, 0, w, h)

                var g = ctx.createRadialGradient(w * 0.66, h * 0.45, 4, w * 0.66, h * 0.45, w * 0.45)
                g.addColorStop(0.0, root.rgba(root.tint, 0.34))
                g.addColorStop(0.55, root.rgba(root.tint, 0.12))
                g.addColorStop(1.0, "rgba(12,12,12,0.0)")
                ctx.fillStyle = g
                ctx.fillRect(0, 0, w, h)

                var lines = 11
                for (var i = 0; i < lines; i++) {
                    var base = 0.04 + i * 0.088
                    ctx.beginPath()
                    for (var x = 0; x <= w; x += 2) {
                        var u = x / w
                        var y = h * (base
                            + 0.070 * Math.sin(u * 5.6 + i * 0.72 + 0.4)
                            + 0.042 * Math.sin(u * 11.0 - i * 0.55 + 1.3)
                            + 0.020 * Math.sin(u * 19.0 + i * 1.20 + 2.1))
                        if (x === 0)
                            ctx.moveTo(x, y)
                        else
                            ctx.lineTo(x, y)
                    }
                    var near = Math.exp(-Math.pow((base * h - h * 0.45) / (h * 0.26), 2.0))
                    ctx.strokeStyle = root.rgba(root.tint, 0.13 + 0.30 * near)
                    ctx.lineWidth = 0.9 + 0.5 * near
                    ctx.stroke()
                }
            } else if (root.mode === "fade") {
                // Black, dark grey, lighter dark grey and grey patches (kept dark).
                ctx.fillStyle = "#020202"
                ctx.fillRect(0, 0, w, h)
                var patches = [
                    { x: 0.20, y: 0.34, r: 0.58, c: "rgba(22,22,22,0.90)" },
                    { x: 0.72, y: 0.26, r: 0.50, c: "rgba(40,40,40,0.90)" },
                    { x: 0.36, y: 0.78, r: 0.52, c: "rgba(17,17,17,0.90)" },
                    { x: 0.80, y: 0.74, r: 0.40, c: "rgba(56,56,56,0.90)" },
                    { x: 0.50, y: 0.52, r: 0.44, c: "rgba(32,32,32,0.85)" }
                ]
                for (var b = 0; b < patches.length; b++) {
                    var bl = patches[b]
                    var rg = ctx.createRadialGradient(bl.x * w, bl.y * h, 1, bl.x * w, bl.y * h, bl.r * w)
                    rg.addColorStop(0.0, bl.c)
                    rg.addColorStop(1.0, "rgba(2,2,2,0.0)")
                    ctx.fillStyle = rg
                    ctx.fillRect(0, 0, w, h)
                }
                var tg = ctx.createRadialGradient(w * 0.70, h * 0.42, 2, w * 0.70, h * 0.42, w * 0.42)
                tg.addColorStop(0.0, root.rgba(root.tint, 0.12))
                tg.addColorStop(1.0, "rgba(5,5,5,0.0)")
                ctx.fillStyle = tg
                ctx.fillRect(0, 0, w, h)
            } else if (root.mode === "waves") {
                // Flowing ridges from black to silver.
                ctx.fillStyle = "#050505"
                ctx.fillRect(0, 0, w, h)
                var bands = 6
                var step = 26
                for (var bi = 0; bi < bands; bi++) {
                    var tone = Math.pow((bi + 0.5) / (bands - 0.5), 1.45)
                    var v = Math.round(8 + tone * 190)
                    var col = "rgb(" + v + "," + v + "," + v + ")"
                    ctx.beginPath()
                    ctx.moveTo(0, h)
                    for (var wx = 0; wx <= w; wx += 3) {
                        var ux = wx / w
                        var my = h * ((bi / bands) - 0.30
                            + 0.34 * ux
                            + 0.16 * Math.sin(ux * 2.1 + bi * 0.4 + 0.5)
                            + 0.07 * Math.sin(ux * 4.4 - bi * 0.3 + 1.2))
                        if (wx === 0)
                            ctx.lineTo(wx, my)
                        else
                            ctx.lineTo(wx, my)
                    }
                    ctx.lineTo(w, h)
                    ctx.closePath()
                    ctx.fillStyle = col
                    ctx.fill()
                }
                var wg = ctx.createLinearGradient(0, 0, w, h)
                wg.addColorStop(0.0, "rgba(0,0,0,0.55)")
                wg.addColorStop(0.45, "rgba(0,0,0,0.0)")
                wg.addColorStop(1.0, "rgba(255,255,255,0.10)")
                ctx.fillStyle = wg
                ctx.fillRect(0, 0, w, h)
            } else if (root.mode === "plain") {
                // Quiet near-black with a soft vertical falloff.
                var lg = ctx.createLinearGradient(0, 0, 0, h)
                lg.addColorStop(0.0, "#161616")
                lg.addColorStop(1.0, "#0C0C0C")
                ctx.fillStyle = lg
                ctx.fillRect(0, 0, w, h)
                var vg = ctx.createRadialGradient(w * 0.5, h * 0.42, 8, w * 0.5, h * 0.42, w * 0.62)
                vg.addColorStop(0.0, root.rgba(root.tint, 0.06))
                vg.addColorStop(1.0, "rgba(0,0,0,0.0)")
                ctx.fillStyle = vg
                ctx.fillRect(0, 0, w, h)
            } else {
                // Tame (default): calm charcoal field with a few soft, wide contour arcs.
                ctx.fillStyle = "#0C0C0C"
                ctx.fillRect(0, 0, w, h)

                var pool = ctx.createRadialGradient(w * 0.60, h * 0.46, 4, w * 0.60, h * 0.46, w * 0.62)
                pool.addColorStop(0.0, root.rgba(root.tint, 0.14))
                pool.addColorStop(0.45, root.rgba(root.tint, 0.05))
                pool.addColorStop(1.0, "rgba(12,12,12,0.0)")
                ctx.fillStyle = pool
                ctx.fillRect(0, 0, w, h)

                var arcs = 5
                for (var a = 0; a < arcs; a++) {
                    var ab = 0.20 + a * 0.155
                    ctx.beginPath()
                    for (var ax = 0; ax <= w; ax += 3) {
                        var au = ax / w
                        var ay = h * (ab
                            + 0.085 * Math.sin(au * 2.5 + a * 0.52 + 0.3)
                            + 0.020 * Math.sin(au * 4.6 - a * 0.30 + 1.1))
                        if (ax === 0)
                            ctx.moveTo(ax, ay)
                        else
                            ctx.lineTo(ax, ay)
                    }
                    var aNear = Math.exp(-Math.pow((ab * h - h * 0.46) / (h * 0.30), 2.0))
                    ctx.strokeStyle = root.rgba(root.tint, 0.16 + 0.26 * aNear)
                    ctx.lineWidth = 1.1 + 0.5 * aNear
                    ctx.stroke()
                }
            }
        }
    }
}
