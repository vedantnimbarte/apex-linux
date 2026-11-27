import QtQuick
import QtQuick.Layouts
import QtQuick.Dialogs
import Quickshell
import "ui"

Page {
    title: "Appearance"

    readonly property var accents: [["#0a84ff", "Blue"], ["#bf5af2", "Purple"], ["#ff375f", "Pink"], ["#ff453a", "Red"],
                                    ["#ff9f0a", "Orange"], ["#ffd60a", "Yellow"], ["#30d158", "Green"], ["#8e8e93", "Graphite"]]
    readonly property var wallpapers: [["default", "Apex"], ["dawn", "Dawn"], ["graphite", "Graphite"]]

    Group {
        SRow {
            label: "Appearance"
            detail: "Auto is dark from 7 PM to 7 AM."
            Segmented {
                options: [["light", "Light"], ["dark", "Dark"], ["auto", "Auto"]]
                value: Theme.prefs.appearance
                onPicked: v => Theme.set("appearance", v)
            }
        }
        SRow {
            label: "Accent colour"
            Row {
                spacing: 7
                Repeater {
                    model: accents
                    delegate: Rectangle {
                        required property var modelData
                        width: 18; height: 18; radius: 9
                        color: modelData[0]
                        border { width: String(Theme.accent) === modelData[0] ? 2 : 0; color: Theme.text }
                        MouseArea { anchors.fill: parent; onClicked: Theme.set("accent", modelData[0]) }
                    }
                }
            }
        }
    }

    Header { text: "Wallpaper" }
    Group {
        Flow {
            Layout.fillWidth: true
            Layout.margins: 14
            spacing: 12
            Repeater {
                model: wallpapers
                delegate: Column {
                    required property var modelData
                    spacing: 4
                    Rectangle {
                        width: 150; height: 92; radius: 8
                        color: "transparent"
                        border { width: Theme.prefs.wallpaper === modelData[0] ? 3 : 0; color: Theme.accent }
                        Image {
                            anchors { fill: parent; margins: 3 }
                            source: Theme.shareUrl + "/wallpapers/" + modelData[0] + ".jpg"
                            sourceSize: Qt.size(300, 184)
                            fillMode: Image.PreserveAspectCrop
                        }
                        MouseArea { anchors.fill: parent; onClicked: Theme.set("wallpaper", modelData[0]) }
                    }
                    Text { text: modelData[1]; color: Theme.textDim; font { family: Theme.font; pixelSize: 11 } }
                }
            }
            Column {
                spacing: 4
                Rectangle {
                    width: 150; height: 92; radius: 8
                    color: Theme.hover
                    border { width: Theme.prefs.wallpaper.startsWith("/") ? 3 : 0; color: Theme.accent }
                    Image {
                        visible: Theme.prefs.wallpaper.startsWith("/")
                        anchors { fill: parent; margins: 3 }
                        source: visible ? "file://" + Theme.prefs.wallpaper : ""
                        sourceSize: Qt.size(300, 184)
                        fillMode: Image.PreserveAspectCrop
                    }
                    Text {
                        visible: !Theme.prefs.wallpaper.startsWith("/")
                        anchors.centerIn: parent
                        text: "Choose…"
                        color: Theme.text
                        font { family: Theme.font; pixelSize: 12 }
                    }
                    MouseArea { anchors.fill: parent; onClicked: picker.open() }
                }
                Text { text: "Your picture"; color: Theme.textDim; font { family: Theme.font; pixelSize: 11 } }
            }
        }
    }

    FileDialog {
        id: picker
        title: "Choose a Wallpaper"
        currentFolder: "file://" + Theme.home + "/Pictures"
        nameFilters: ["Images (*.jpg *.jpeg *.png *.webp)"]
        onAccepted: Theme.set("wallpaper", decodeURIComponent(String(selectedFile).replace(/^file:\/\//, "")))
    }
}
