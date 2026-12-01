import QtQuick
import QtQuick.Layouts
import Quickshell
import "ui"

// A grid of Osprey catalog items (osprey-get) with Install / Installed.
Page {
    id: view
    property var items: []
    property var busy: ({})
    signal install(string id)

    Caption { text: view.title === I18n.tr("Apps") ? I18n.tr("Hand-picked apps that work well on Osprey. Search Flathub for thousands more.") :
                    view.title === I18n.tr("Develop") ? I18n.tr("Developer tools, set up the Osprey way: user installs where possible, databases in Docker.") :
                    view.title === I18n.tr("AI") ? I18n.tr("Coding agents, local models and AI features. Everything local runs on this computer.") :
                    I18n.tr("Drivers and toolkits for GPU computing.") }

    GridLayout {
        Layout.fillWidth: true
        Layout.topMargin: 6
        columns: Math.max(1, Math.floor(width / 330))
        rowSpacing: 10
        columnSpacing: 10
        Repeater {
            model: view.items
            delegate: Rectangle {
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: 86
                radius: 12
                color: Theme.group
                border.color: Theme.stroke
                RowLayout {
                    anchors { fill: parent; margins: 12 }
                    spacing: 12
                    Icon { implicitSize: 52; name: modelData.icon || "application-x-executable" }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text { Layout.fillWidth: true; text: modelData.name; elide: Text.ElideRight; color: Theme.text; font { family: Theme.font; pixelSize: Theme.t(14); weight: Font.DemiBold } }
                        Text { Layout.fillWidth: true; text: modelData.detail; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.t(11) } }
                    }
                    Button {
                        text: modelData.installed ? "Installed" : view.busy[modelData.id] ? "Installing…" : "Get"
                        primary: !modelData.installed && !view.busy[modelData.id]
                        enabled: !modelData.installed && !view.busy[modelData.id]
                        onClicked: view.install(modelData.id)
                    }
                }
            }
        }
    }
}
