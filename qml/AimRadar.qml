import QtQuick
import AuroraHub

// Aim pattern chart: dotted polar guides, a neutral grey "hand" loop and a silver-white "result" loop.
Item {
    id: root

    property bool compareOn: false
    property real progress: 1.0
    property int seed: 0

    onCompareOnChanged: canvas.requestPaint()
    onProgressChanged: canvas.requestPaint()
    onSeedChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        antialiasing: true
        onPaint: root.paint(getContext("2d"))
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        Component.onCompleted: requestPaint()
    }

    function blobPoints(cx, cy, R, variance, phase) {
        var pts = []
        var n = 8
        for (var i = 0; i < n; i++) {
            var a = -Math.PI / 2 + i * Math.PI * 2 / n
            var wobble = Math.sin(i * 2.3 + phase) * 0.5 + Math.cos(i * 1.7 - phase * 1.3) * 0.5
            var r = R * (1.0 + variance * wobble)
            pts.push({ x: cx + Math.cos(a) * r, y: cy + Math.sin(a) * r })
        }
        return pts
    }

    function blobPath(ctx, pts) {
        var n = pts.length
        ctx.beginPath()
        ctx.moveTo(pts[0].x, pts[0].y)
        for (var i = 0; i < n; i++) {
            var p0 = pts[(i - 1 + n) % n]
            var p1 = pts[i]
            var p2 = pts[(i + 1) % n]
            var p3 = pts[(i + 2) % n]
            var c1x = p1.x + (p2.x - p0.x) / 6.0
            var c1y = p1.y + (p2.y - p0.y) / 6.0
            var c2x = p2.x - (p3.x - p1.x) / 6.0
            var c2y = p2.y - (p3.y - p1.y) / 6.0
            ctx.bezierCurveTo(c1x, c1y, c2x, c2y, p2.x, p2.y)
        }
        ctx.closePath()
    }

    function paint(ctx) {
        var w = canvas.width
        var h = canvas.height
        if (w <= 0 || h <= 0)
            return
        ctx.clearRect(0, 0, w, h)

        var cx = w / 2
        var cy = h / 2
        var R = Math.min(w, h) * 0.40
        var p = Math.max(0.0, Math.min(1.0, root.progress))
        var phase = 0.65 + root.seed * 0.37

        // ——— Guide rings ———
        ctx.lineWidth = 1.1
        ctx.strokeStyle = "rgba(255,255,255,0.22)"
        ctx.beginPath()
        ctx.arc(cx, cy, R, 0, Math.PI * 2)
        ctx.stroke()

        ctx.lineWidth = 1.0
        ctx.strokeStyle = "rgba(255,255,255,0.075)"
        ctx.beginPath()
        ctx.arc(cx, cy, R * 0.82, 0, Math.PI * 2)
        ctx.stroke()
        ctx.beginPath()
        ctx.arc(cx, cy, R * 0.58, 0, Math.PI * 2)
        ctx.stroke()
        ctx.strokeStyle = "rgba(255,255,255,0.045)"
        ctx.beginPath()
        ctx.arc(cx, cy, R * 0.34, 0, Math.PI * 2)
        ctx.stroke()

        // ——— Dotted spokes ———
        ctx.fillStyle = "rgba(255,255,255,0.14)"
        for (var s = 0; s < 12; s++) {
            var a = s * Math.PI * 2 / 12
            for (var k = 0; k < 11; k++) {
                var rr = R * (0.16 + k * 0.078)
                var dx = cx + Math.cos(a) * rr
                var dy = cy + Math.sin(a) * rr
                ctx.beginPath()
                ctx.arc(dx, dy, 1.0, 0, Math.PI * 2)
                ctx.fill()
            }
        }
        // Dotted guide rings.
        ctx.fillStyle = "rgba(255,255,255,0.09)"
        for (var ring = 1; ring <= 2; ring++) {
            var rr2 = R * (0.34 + ring * 0.16)
            for (var d = 0; d < 44; d++) {
                var da = d * Math.PI * 2 / 44
                ctx.beginPath()
                ctx.arc(cx + Math.cos(da) * rr2, cy + Math.sin(da) * rr2, 1.0, 0, Math.PI * 2)
                ctx.fill()
            }
        }

        // ——— Hand: neutral grey loop ———
        var handPts = blobPoints(cx, cy, R * 0.86, 0.060, phase)
        blobPath(ctx, handPts)
        ctx.fillStyle = "rgba(255,255,255,0.045)"
        ctx.fill()
        ctx.lineWidth = 2.0
        ctx.strokeStyle = "rgba(182,182,182,0.80)"
        ctx.stroke()

        // ——— Result: silver-white loop with a soft glow ———
        var resultVar = (root.compareOn ? 0.030 : 0.042) * (0.65 + 0.35 * p)
        var resultPts = blobPoints(cx, cy, R * 0.86, resultVar, phase + 2.0)
        blobPath(ctx, resultPts)
        if (root.compareOn) {
            ctx.save()
            ctx.shadowColor = "rgba(239,239,239,0.50)"
            ctx.shadowBlur = 10
            ctx.fillStyle = "rgba(239,239,239,0.085)"
            ctx.fill()
            ctx.restore()
        }
        ctx.save()
        ctx.shadowColor = "rgba(239,239,239,0.55)"
        ctx.shadowBlur = 7
        ctx.lineWidth = 2.2
        ctx.strokeStyle = root.compareOn ? "rgba(246,246,246,0.98)" : "rgba(239,239,239,0.88)"
        ctx.stroke()
        ctx.restore()

        // ——— Outer anchor nodes ———
        for (var i = 0; i < 8; i++) {
            var na = -Math.PI / 2 + i * Math.PI * 2 / 8
            var nx = cx + Math.cos(na) * R
            var ny = cy + Math.sin(na) * R
            ctx.beginPath()
            ctx.arc(nx, ny, 5.4, 0, Math.PI * 2)
            ctx.fillStyle = "rgba(16,16,16,0.92)"
            ctx.fill()
            ctx.beginPath()
            ctx.arc(nx, ny, 2.4, 0, Math.PI * 2)
            ctx.fillStyle = "rgba(230,230,230,0.92)"
            ctx.fill()
        }

        // ——— Response arc at the center ———
        ctx.lineWidth = 2.2
        ctx.strokeStyle = "rgba(239,239,239,0.88)"
        ctx.beginPath()
        ctx.arc(cx, cy, R * 0.20, Math.PI * 0.86 + phase * 0.10, Math.PI * 1.42 + phase * 0.10)
        ctx.stroke()
        ctx.beginPath()
        ctx.arc(cx, cy, 2.6, 0, Math.PI * 2)
        ctx.fillStyle = "rgba(245,245,245,0.95)"
        ctx.fill()

        if (root.compareOn) {
            ctx.lineWidth = 1.2
            ctx.strokeStyle = "rgba(239,239,239,0.52)"
            ctx.beginPath()
            ctx.arc(cx, cy, R * 0.28, 0, Math.PI * 2)
            ctx.stroke()
        }
    }
}
