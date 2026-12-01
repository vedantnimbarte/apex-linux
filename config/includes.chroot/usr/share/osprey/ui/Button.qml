import QtQuick

// Push button; `primary` is the accent-coloured default, `destructive` red text.
Rectangle {
    id: b
    property string text
    property bool primary: false
    property bool destructive: false
    property bool enabled: true
    signal clicked()
    implicitWidth: label.implicitWidth + 24
    implicitHeight: 26
    radius: Theme.r(6)
    opacity: enabled ? 1 : 0.4
    color: primary ? (mouse.pressed ? Qt.darker(Theme.accent, 1.2) : Theme.accent)
                   : (mouse.pressed ? Theme.track : (Theme.dark ? Qt.rgba(1, 1, 1, 0.12) : "white"))
    border.color: primary ? "transparent" : Theme.stroke
    Text {
        id: label
        anchors.centerIn: parent
        text: b.text
        color: b.primary ? Theme.onAccent : b.destructive ? Theme.red : Theme.text
        font { family: Theme.font; pixelSize: Theme.t(12); weight: b.primary ? Font.DemiBold : Font.Normal }
    }
    MouseArea { id: mouse; anchors.fill: parent; enabled: b.enabled; onClicked: b.clicked() }
}
