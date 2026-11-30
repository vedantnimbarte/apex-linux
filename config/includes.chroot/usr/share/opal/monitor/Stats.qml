import QtQuick
import QtQuick.Layouts
import "ui"

// Label / value pairs beside the graphs: items [[label, value, colour or ""], ...].
ColumnLayout {
    id: stats
    property var items: []
    spacing: 5
    Repeater {
        model: stats.items
        delegate: RowLayout {
            required property var modelData
            spacing: 6
            Rectangle {
                implicitWidth: 8; implicitHeight: 8; radius: 2
                color: modelData[2] || "transparent"
            }
            Text {
                Layout.preferredWidth: 118
                text: modelData[0]
                color: Theme.textDim
                font { family: Theme.font; pixelSize: Theme.t(12) }
            }
            Text {
                text: modelData[1]
                color: Theme.text
                font { family: Theme.font; pixelSize: Theme.t(12); weight: Font.DemiBold }
            }
        }
    }
}
