import QtQuick
import QtQuick.Layouts

// Notification Center: everything received since login, newest first.
Popover {
    id: nc
    panelWidth: 360

    ColumnLayout {
        width: parent.width
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: I18n.tr("Notifications")
                color: Theme.text
                font { family: Theme.font; pixelSize: Theme.t(15); weight: Font.Bold }
            }
            Text {
                visible: Notifs.history.length > 0
                text: I18n.tr("Clear All")
                color: Theme.accent
                font { family: Theme.font; pixelSize: Theme.t(12) }
                MouseArea { anchors.fill: parent; onClicked: Notifs.clearAll() }
            }
        }

        Text {
            visible: Notifs.history.length === 0
            Layout.alignment: Qt.AlignHCenter
            Layout.margins: 20
            text: I18n.tr("No Notifications")
            color: Theme.textDim
            font { family: Theme.font; pixelSize: Theme.t(13) }
        }

        Flickable {
            Layout.fillWidth: true
            implicitHeight: Math.min(list.implicitHeight, 520)
            contentHeight: list.implicitHeight
            clip: true
            ColumnLayout {
                id: list
                width: parent.width
                spacing: 8
                Repeater {
                    model: Notifs.history.slice().reverse()
                    delegate: NotificationCard {
                        required property var modelData
                        notification: modelData
                        Layout.fillWidth: true
                        color: Theme.tile
                    }
                }
            }
        }
    }
}
