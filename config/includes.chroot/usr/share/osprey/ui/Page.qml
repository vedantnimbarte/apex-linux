import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic

// A scrolling page with a title; put Headers, Groups and Captions inside.
ScrollView {
    id: p
    property string title
    default property alias content: col.data
    clip: true
    contentWidth: availableWidth
    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

    ColumnLayout {
        id: col
        x: 28
        width: p.availableWidth - 56
        spacing: 8
        Item { implicitHeight: 14 }
        Text {
            Layout.fillWidth: true
            Layout.bottomMargin: 4
            text: p.title
            color: Theme.text
            font { family: Theme.font; pixelSize: Theme.t(20); weight: Font.Bold }
        }
    }
}
