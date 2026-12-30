import QtQuick
import AuroraHub

// Small non-interactive preview of a background style for the settings sheet.
Item {
    id: root
    property string mode: "topography"

    onModeChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()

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

            if (root.mode === "topography") {
                ctx.fillStyle = "#0A0A0E"
                ctx.fillRect(0, 0, w, h)

                // Soft pool of light.
                var g = ctx.createRadialGradient(w * 0.66, h * 0.45, 4, w * 0.66, h * 0.45, w * 0.45)
                g.addColorStop(0.0, "rgba(150,128,224,0.40)")
                g.addColorStop(0.55, "rgba(84,70,140,0.18)")
                g.addColorStop(1.0, "rgba(10,10,14,0.0)")
                ctx.fillStyle = g
                ctx.fillRect(0, 0, w, h)

                // Contour lines.
                for (var i = 0; i < 9; i++) {
                    ctx.beginPath()
                    var base = 0.10 + i * 0.095
                    for (var x = 0; x <= w; x += 4) {
                        var u = x / w
                        var y = h * (base
                            + 0.055 * Math.sin(u * 5.6 + i * 0.72 + 0.4)
                            + 0.032 * Math.sin(u * 11.0 - i * 0.55 + 1.3))
                        if (x === 0)
                            ctx.moveTo(x, y)
                        else
                            ctx.lineTo(x, y)
                    }
                    var near = Math.exp(-Math.pow((base * h - h * 0.45) / (h * 0.28), 2.0))
                    ctx.strokeStyle = "rgba(196,184,232," + (0.11 + 0.40 * near).toFixed(3) + ")"
                    ctx.lineWidth = 1.0 + 0.4 * near
                    ctx.stroke()
                }
            } else if (root.mode === "fade") {
                ctx.fillStyle = "#0B0B0F"
                ctx.fillRect(0, 0, w, h)
                var blobs = [
                    { x: 0.24, y: 0.36, r: 0.55, c: "rgba(64,64,78,0.75)" },
                    { x: 0.74, y: 0.28, r: 0.50, c: "rgba(52,50,66,0.70)" },
                    { x: 0.58, y: 0.82, r: 0.52, c: "rgba(40,40,54,0.72)" },
                    { x: 0.92, y: 0.82, r: 0.38, c: "rgba(72,64,96,0.42)" }
                ]
                for (var b = 0; b < blobs.length; b++) {
                    var bl = blobs[b]
                    var rg = ctx.createRadialGradient(bl.x * w, bl.y * h, 1, bl.x * w, bl.y * h, bl.r * w)
                    rg.addColorStop(0.0, bl.c)
                    rg.addColorStop(1.0, "rgba(12,12,16,0.0)")
                    ctx.fillStyle = rg
                    ctx.fillRect(0, 0, w, h)
                }
            } else {
                var lg = ctx.createLinearGradient(0, 0, 0, h)
                lg.addColorStop(0.0, "#141419")
                lg.addColorStop(1.0, "#0B0B0F")
                ctx.fillStyle = lg
                ctx.fillRect(0, 0, w, h)
                var vg = ctx.createRadialGradient(w * 0.5, h * 0.42, 8, w * 0.5, h * 0.42, w * 0.62)
                vg.addColorStop(0.0, "rgba(255,255,255,0.035)")
                vg.addColorStop(1.0, "rgba(0,0,0,0.0)")
                ctx.fillStyle = vg
                ctx.fillRect(0, 0, w, h)
            }
        }
    }
}
