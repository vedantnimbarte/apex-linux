import QtQuick

// On/off switch. Doesn't change itself: handle toggled(on) and update what `checked` is bound to.
Rectangle {
    id: t
    property bool checked: false
    property bool enabled: true
    signal toggled(bool on)
    implicitWidth: 38
    implicitHeight: 22
    radius: 11
    opacity: enabled ? 1 : 0.4
    color: checked ? Theme.accent : Theme.track
    Behavior on color { ColorAnimation { duration: 140 } }
    Rectangle {
        width: 18; height: 18; radius: 9
        y: 2
        x: t.checked ? t.width - width - 2 : 2
        color: "white"
        Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
    }
    MouseArea {
        anchors.fill: parent
        enabled: t.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: t.toggled(!t.checked)
    }
}
