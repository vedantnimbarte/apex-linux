import QtQuick
import Quickshell.Widgets

// A clickable menu-bar item: text and/or icon, highlighted while its menu is open.
Item {
    id: btn
    property string text
    property string icon            // image path/url
    property int iconSize: 16
    property bool bold: false
    property bool highlighted: false
    readonly property bool hovered: mouse.containsMouse
    signal clicked(var mouse)
    signal entered()

    implicitWidth: row.implicitWidth + 16
    implicitHeight: Theme.barHeight

    Rectangle {
        anchors { fill: parent; topMargin: 3; bottomMargin: 3 }
        radius: Theme.r(6)
        color: btn.highlighted ? Theme.hover : "transparent"
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        SymIcon {
            visible: btn.icon !== ""
            anchors.verticalCenter: parent.verticalCenter
            implicitSize: btn.iconSize
            source: btn.icon
        }
        Text {
            visible: btn.text !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: btn.text
            color: Theme.text
            font { family: Theme.font; pixelSize: Theme.fontSize; weight: btn.bold ? Font.Bold : Font.Medium }
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => btn.clicked(m)
        onEntered: btn.entered()
    }
}
