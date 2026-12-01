import QtQuick

// Rounded dialog button; `primary` is the blue default button.
Rectangle {
    id: btn
    property string text
    property bool primary: false
    signal clicked()
    implicitWidth: label.implicitWidth + 28
    implicitHeight: 28
    radius: Theme.r(7)
    color: primary ? (mouse.pressed ? Qt.darker(Theme.accent, 1.2) : Theme.accent) : (mouse.pressed ? Theme.hover : Theme.tile)
    Text {
        id: label
        anchors.centerIn: parent
        text: btn.text
        color: Theme.text
        font { family: Theme.font; pixelSize: Theme.t(13); weight: btn.primary ? Font.DemiBold : Font.Normal }
    }
    MouseArea { id: mouse; anchors.fill: parent; onClicked: btn.clicked() }
}
