import QtQuick

// Slider from `from` to `to`. moved(v) while dragging, released(v) when let go (use that for
// changes that are expensive to apply).
Item {
    id: s
    property real from: 0
    property real to: 1
    property real stepSize: 0
    property real value: 0
    property real shown: value
    signal moved(real v)
    signal released(real v)
    implicitWidth: 220
    implicitHeight: 22

    readonly property real frac: (Math.max(from, Math.min(to, shown)) - from) / Math.max(1e-9, to - from)

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width; height: 4; radius: 2
        color: Theme.track
        Rectangle { width: parent.width * s.frac; height: parent.height; radius: 2; color: Theme.accent }
    }
    Rectangle {
        x: (s.width - width) * s.frac
        anchors.verticalCenter: parent.verticalCenter
        width: 18; height: 18; radius: 9
        color: "white"
        border.color: Qt.rgba(0, 0, 0, 0.18)
    }
    MouseArea {
        anchors.fill: parent
        function at(m) {
            let v = s.from + (s.to - s.from) * Math.max(0, Math.min(1, m.x / width))
            if (s.stepSize > 0) v = s.from + Math.round((v - s.from) / s.stepSize) * s.stepSize
            return v
        }
        onPressed: m => { s.shown = at(m); s.moved(s.shown) }
        onPositionChanged: m => { if (pressed) { s.shown = at(m); s.moved(s.shown) } }
        onReleased: m => { s.released(at(m)); s.shown = Qt.binding(() => s.value) }
    }
}
