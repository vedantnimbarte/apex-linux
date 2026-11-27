import QtQuick

// macOS Settings-style icon: a white symbol on a coloured rounded square.
Rectangle {
    property string name
    property int size: 22
    implicitWidth: size
    implicitHeight: size
    radius: size * 0.26
    Icon {
        anchors.centerIn: parent
        implicitSize: Math.round(parent.size * 0.66)
        name: parent.name
        color: "white"
    }
}
