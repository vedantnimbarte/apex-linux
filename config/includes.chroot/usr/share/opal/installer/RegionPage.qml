import QtQuick
import QtQuick.Layouts
import Quickshell.Io

// Setup Assistant: time zone.
ColumnLayout {
    id: page
    readonly property string title: I18n.tr("Time Zone")
    readonly property string subtitle: I18n.tr("Choose the city closest to you.")
    readonly property bool ready: SetupState.timezone !== ""

    property var zones: []
    property string filter: ""

    spacing: 10

    Process {
        running: true
        command: ["timedatectl", "list-timezones"]
        stdout: StdioCollector { onStreamFinished: page.zones = text.trim().split("\n").filter(z => z.includes("/") || z === "UTC") }
    }

    Field {
        Layout.fillWidth: true
        placeholder: I18n.tr("Search for a city or region")
        onTextChanged: page.filter = text.toLowerCase().replace(/ /g, "_")
    }

    ListView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 4
        model: page.zones.filter(z => !page.filter || z.toLowerCase().includes(page.filter)).slice(0, 200)
        delegate: Choice {
            required property string modelData
            width: ListView.view.width
            implicitHeight: 40
            title: modelData.split("/").pop().replace(/_/g, " ")
            note: modelData.split("/").slice(0, -1).join(" / ").replace(/_/g, " ")
            selected: SetupState.timezone === modelData
            onClicked: SetupState.timezone = modelData
        }
    }
}
