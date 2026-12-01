import QtQuick
import "ui"

// Area graph of the last 60 samples, newest on the right. series: [{ values: [...], color }], drawn in
// order (back to front); max: top of the scale, or 0 for the largest value shown.
Rectangle {
    id: g
    property string title
    property var series: []
    property real max: 0
    radius: Theme.r(6)
    color: Theme.group
    border.color: Theme.stroke
    onSeriesChanged: cv.requestPaint()

    Text {
        x: 8; y: 5
        text: g.title
        color: Theme.textDim
        font { family: Theme.font; pixelSize: Theme.t(10); weight: Font.DemiBold }
    }
    Canvas {
        id: cv
        anchors { fill: parent; margins: 6; topMargin: 20 }
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            let top = g.max
            if (!top) for (const s of g.series) for (const v of s.values) top = Math.max(top, v)
            if (!top) return
            const dx = width / 59
            for (const s of g.series) {
                const vs = s.values
                if (vs.length < 2) continue
                const x0 = width - (vs.length - 1) * dx
                const y = v => height - Math.min(1, v / top) * height
                ctx.beginPath()
                ctx.moveTo(x0, height)
                for (let i = 0; i < vs.length; i++) ctx.lineTo(x0 + i * dx, y(vs[i]))
                ctx.lineTo(width, height)
                ctx.closePath()
                ctx.fillStyle = Theme.a(s.color, 0.3)
                ctx.fill()
                ctx.beginPath()
                for (let i = 0; i < vs.length; i++) ctx.lineTo(x0 + i * dx, y(vs[i]))
                ctx.strokeStyle = s.color
                ctx.lineWidth = 1.5
                ctx.stroke()
            }
        }
    }
}
