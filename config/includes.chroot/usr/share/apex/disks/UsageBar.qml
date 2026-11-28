import QtQuick
import "ui"

// How full a volume is: frac 0..1 of the bar filled (red when nearly full).
Rectangle {
    id: bar
    property real frac: 0
    property color fill: frac > 0.9 ? Theme.red : Theme.accent
    implicitHeight: 4
    radius: height / 2
    color: Theme.track
    Rectangle {
        width: bar.width * Math.max(0, Math.min(1, bar.frac))
        height: bar.height
        radius: bar.radius
        color: bar.fill
    }
}
