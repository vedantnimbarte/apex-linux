import QtQuick
import Quickshell.Widgets

// Control Center slider (0..1) with a leading icon, like macOS Display / Sound.
Item {
    id: s
    property real value: 0
    property string icon
    signal moved(real v)
    implicitHeight: 26

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: Theme.hover
        clip: true
        Rectangle {
            width: Math.max(track.height, track.width * Math.max(0, Math.min(1, s.value)))
            height: parent.height
            radius: height / 2
            color: Theme.text
        }
    }
    SymIcon {
        x: 6
        anchors.verticalCenter: parent.verticalCenter
        implicitSize: 14
        source: s.icon
        color: Theme.dark ? "#1d1d1f" : "white"   // sits on the fill, which is Theme.text
        opacity: 0.7
    }
    MouseArea {
        anchors.fill: parent
        function set(m) { s.moved(Math.max(0, Math.min(1, m.x / width))) }
        onPressed: m => set(m)
        onPositionChanged: m => { if (pressed) set(m) }
        onWheel: w => s.moved(Math.max(0, Math.min(1, s.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
