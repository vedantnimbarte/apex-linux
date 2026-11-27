import QtQuick

// Rounded button. kind: "primary" (blue), "danger" (red), "plain".
Rectangle {
    id: b
    property string text
    property string kind: "plain"
    property bool enabled: true
    signal clicked()

    implicitWidth: Math.max(110, label.implicitWidth + 36)
    implicitHeight: 34
    radius: 9
    opacity: enabled ? 1 : 0.4
    color: {
        const base = kind === "primary" ? Style.accent : kind === "danger" ? Style.red : Qt.rgba(1, 1, 1, 0.12)
        return mouse.pressed ? Qt.darker(base, 1.2) : mouse.containsMouse ? Qt.lighter(base, 1.1) : base
    }
    Text {
        id: label
        anchors.centerIn: parent
        text: b.text
        color: Style.text
        font { family: Style.font; pixelSize: 14; weight: b.kind === "plain" ? Font.Medium : Font.DemiBold }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: b.enabled
        onClicked: b.clicked()
    }
}
