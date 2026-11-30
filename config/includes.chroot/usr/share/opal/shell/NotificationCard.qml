import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

// One notification: app icon, title, body, actions. Click runs the default action.
Rectangle {
    id: card
    property var notification
    implicitHeight: row.implicitHeight + 24
    radius: Theme.r(16)
    color: Theme.panel
    border.color: Theme.stroke
    GlassEdge {}

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onClicked: Notifs.activate(card.notification)
        id: hover
    }

    RowLayout {
        id: row
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
        spacing: 10

        IconImage {
            Layout.alignment: Qt.AlignTop
            implicitSize: 34
            source: card.notification.image || Quickshell.iconPath(card.notification.appIcon || card.notification.desktopEntry || "", "dialog-information")
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: card.notification.summary
                    color: Theme.text
                    font { family: Theme.font; pixelSize: Theme.t(13); weight: Font.DemiBold }
                    elide: Text.ElideRight
                }
                Text {
                    text: card.notification.appName
                    color: Theme.textDim
                    font { family: Theme.font; pixelSize: Theme.t(11) }
                }
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: card.notification.body
                textFormat: Text.StyledText
                color: Theme.text
                opacity: 0.85
                wrapMode: Text.Wrap
                maximumLineCount: 4
                elide: Text.ElideRight
                font { family: Theme.font; pixelSize: Theme.t(12) }
            }
            RowLayout {
                visible: card.notification.actions.some(a => a.identifier !== "default")
                spacing: 6
                Layout.topMargin: 4
                Repeater {
                    model: card.notification.actions.filter(a => a.identifier !== "default")
                    delegate: Rectangle {
                        required property var modelData
                        implicitWidth: label.implicitWidth + 20
                        implicitHeight: 24
                        radius: Theme.r(8)
                        color: actMouse.containsMouse ? Theme.hover : Theme.tile
                        Text {
                            id: label
                            anchors.centerIn: parent
                            text: modelData.text
                            color: Theme.text
                            font { family: Theme.font; pixelSize: Theme.t(12) }
                        }
                        MouseArea {
                            id: actMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: modelData.invoke()
                        }
                    }
                }
            }
        }
    }

    // Close button, shown on hover (top-left like macOS).
    Rectangle {
        visible: hover.containsMouse || closeMouse.containsMouse
        x: 4; y: 4
        width: 20; height: 20; radius: 10
        color: Theme.panel
        border.color: Theme.stroke
        Text { anchors.centerIn: parent; text: "✕"; color: Theme.text; font.pixelSize: Theme.t(10) }
        MouseArea { id: closeMouse; anchors.fill: parent; hoverEnabled: true; onClicked: card.notification.dismiss() }
    }
}
