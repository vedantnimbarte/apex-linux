import QtQuick
import QtQuick.Layouts

// One settings row: label (and optional detail line) on the left, controls on the right.
Item {
    id: r
    property string label
    property string detail
    property string icon            // optional leading icon name
    property bool hovered: mouse.containsMouse
    signal clicked()
    default property alias controls: slot.data
    Layout.fillWidth: true
    implicitHeight: Math.max(40, col.implicitHeight + 16, slot.implicitHeight + 12)

    Rectangle {      // separator above every row but the first
        visible: r.y > 0
        anchors { top: parent.top; left: parent.left; right: parent.right; leftMargin: 14; rightMargin: 14 }
        height: 1
        color: Theme.stroke
    }
    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: r.clicked() }
    Icon {
        id: lead
        visible: r.icon !== ""
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        implicitSize: 18
        name: r.icon
    }
    ColumnLayout {
        id: col
        anchors {
            left: parent.left; leftMargin: r.icon !== "" ? 42 : 14
            right: slot.left; rightMargin: 12
            verticalCenter: parent.verticalCenter
        }
        spacing: 1
        Text {
            Layout.fillWidth: true
            text: r.label
            color: Theme.text
            elide: Text.ElideRight
            font { family: Theme.font; pixelSize: Theme.t(13) }
        }
        Text {
            Layout.fillWidth: true
            visible: r.detail !== ""
            text: r.detail
            color: Theme.textDim
            wrapMode: Text.Wrap
            font { family: Theme.font; pixelSize: Theme.t(11) }
        }
    }
    Row {
        id: slot
        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
        spacing: 8
    }
}
