import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

// Selectable row: icon, title, detail, optional right-hand note. Blue outline when selected.
Rectangle {
    id: c
    property string icon
    property string title
    property string detail
    property string note
    property bool selected: false
    property bool enabled: true
    property color detailColor: Style.dim
    signal clicked()

    implicitHeight: Math.max(56, col.implicitHeight + 20)
    radius: 12
    color: mouse.containsMouse && enabled ? Style.rowHover : Style.row
    border { width: selected ? 2 : 1; color: selected ? Style.accent : Style.stroke }
    opacity: enabled ? 1 : 0.45

    RowLayout {
        anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
        spacing: 12
        IconImage {
            visible: c.icon !== ""
            implicitSize: 30
            source: c.icon.startsWith("file:") ? c.icon : Quickshell.iconPath(c.icon, "drive-harddisk")
        }
        ColumnLayout {
            id: col
            Layout.fillWidth: true
            spacing: 2
            Text {
                Layout.fillWidth: true
                text: c.title
                color: Style.text
                elide: Text.ElideRight
                font { family: Style.font; pixelSize: 14; weight: Font.DemiBold }
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: c.detail
                color: c.detailColor
                wrapMode: Text.Wrap
                font { family: Style.font; pixelSize: 12 }
            }
        }
        Text {
            visible: text !== ""
            text: c.note
            color: Style.dim
            font { family: Style.font; pixelSize: 12 }
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: c.enabled
        onClicked: c.clicked()
    }
}
