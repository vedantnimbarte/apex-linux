import QtQuick

// Text field with placeholder; `password` hides the input.
Rectangle {
    id: f
    property alias text: input.text
    property string placeholder
    property bool password: false
    signal accepted()

    implicitHeight: 34
    radius: 8
    color: Qt.rgba(0, 0, 0, 0.25)
    border.color: input.activeFocus ? Style.accent : Style.stroke

    function focusField() { input.forceActiveFocus() }

    TextInput {
        id: input
        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
        verticalAlignment: TextInput.AlignVCenter
        echoMode: f.password ? TextInput.Password : TextInput.Normal
        color: Style.text
        selectionColor: Style.accent
        font { family: Style.font; pixelSize: 14 }
        clip: true
        onAccepted: f.accepted()
        Text {
            visible: !input.text
            anchors.verticalCenter: parent.verticalCenter
            text: f.placeholder
            color: Style.dim
            font: input.font
        }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onPressed: m => { input.forceActiveFocus(); m.accepted = false } }
}
