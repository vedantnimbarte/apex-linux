import QtQuick

// Segmented control. options: [[value, label], ...]; emits picked(value).
Rectangle {
    id: s
    property var options: []
    property var value
    signal picked(var v)
    implicitWidth: row.implicitWidth + 4
    implicitHeight: 26
    radius: Theme.r(7)
    color: Theme.track
    Row {
        id: row
        x: 2; y: 2
        Repeater {
            model: s.options
            delegate: Rectangle {
                required property var modelData
                readonly property bool on: modelData[0] === s.value
                width: Math.max(64, label.implicitWidth + 22)
                height: 22
                radius: Theme.r(5)
                color: on ? (Theme.dark ? Qt.rgba(1, 1, 1, 0.22) : "white") : "transparent"
                Text {
                    id: label
                    anchors.centerIn: parent
                    text: modelData[1]
                    color: Theme.text
                    font { family: Theme.font; pixelSize: Theme.t(12); weight: parent.on ? Font.DemiBold : Font.Normal }
                }
                MouseArea { anchors.fill: parent; onClicked: s.picked(modelData[0]) }
            }
        }
    }
}
