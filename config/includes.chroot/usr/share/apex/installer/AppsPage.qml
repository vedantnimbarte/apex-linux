import QtQuick
import QtQuick.Layouts

// Setup Assistant: optional apps, installed in the background after you log in.
ColumnLayout {
    readonly property string title: I18n.tr("Get Some Apps")
    readonly property string subtitle: I18n.tr("Optional. They download in the background after setup; you'll get a notification when they're ready.")
    readonly property bool ready: true

    spacing: 6

    Repeater {
        model: [
            ["steam", "steam", "Steam", "Games, with Proton for Windows titles"],
            ["chromium", "chromium", "Chromium", "Web browser (open-source Chrome)"],
            ["libreoffice", "libreoffice-startcenter", "LibreOffice", "Documents, spreadsheets, presentations"],
            ["vscode", "com.visualstudio.code", "Visual Studio Code", "Code editor (from Flathub)"],
            ["zed", "dev.zed.Zed", "Zed", "Fast code editor with built-in AI (from Flathub)"],
            ["spotify", "spotify", "Spotify", "Music (from Flathub)"],
        ]
        delegate: Choice {
            required property var modelData
            Layout.fillWidth: true
            icon: modelData[1]
            title: modelData[2]
            detail: modelData[3]
            note: SetupState.apps.includes(modelData[0]) ? "✓ Selected" : ""
            selected: SetupState.apps.includes(modelData[0])
            onClicked: SetupState.toggleApp(modelData[0])
        }
    }
    Item { Layout.fillHeight: true }
}
