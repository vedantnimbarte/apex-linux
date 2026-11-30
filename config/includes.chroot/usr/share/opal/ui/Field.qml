import QtQuick

// One-line text field.
Rectangle {
    id: f
    property alias text: input.text
    property alias echoMode: input.echoMode
    property alias input: input
    property string placeholder
    signal accepted(string t)
    implicitWidth: 220
    implicitHeight: 26
    radius: Theme.r(6)
    color: Theme.field
    border.color: input.activeFocus ? Theme.accent : Theme.stroke
    TextInput {
        id: input
        anchors { fill: parent; leftMargin: 9; rightMargin: 9 }
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.text
        selectionColor: Theme.accent
        selectByMouse: true
        clip: true
        font { family: Theme.font; pixelSize: Theme.t(12) }
        onAccepted: f.accepted(text)
        Text {
            visible: !input.text
            anchors.verticalCenter: parent.verticalCenter
            text: f.placeholder
            color: Theme.textDim
            font: input.font
        }
    }
}
