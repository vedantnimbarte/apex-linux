import QtQuick
import QtQuick.Layouts
import Quickshell
import "ui"

Page {
    id: page
    title: "Desktop & Dock"

    readonly property var cornerActions: [["", "—"], ["mission", "Mission Control"], ["spotlight", "Spotlight"],
                                          ["notifications", "Notification Center"], ["store", "App Store"],
                                          ["lock", "Lock Screen"], ["desktop", "Show Desktop"]]
    function corner(k) { return (Theme.prefs.hotCorners ?? {})[k] ?? "" }

    Header { text: "Windows" }
    Group {
        SRow {
            label: "New desktops"
            detail: "Floating windows like macOS, or tiled side by side. ⌃⌘T switches the current desktop."
            Segmented {
                options: [["floating", "Floating"], ["tiling", "Tiling"]]
                value: Theme.prefs.windows
                onPicked: v => Theme.set("windows", v)
            }
        }
    }

    Header { text: "Hot Corners" }
    Group {
        Item {
            Layout.fillWidth: true
            implicitHeight: 190
            Rectangle {      // the screen
                anchors.centerIn: parent
                width: 230; height: 140; radius: 8
                color: Theme.hover
                border.color: Theme.stroke
                Image {
                    anchors { fill: parent; margins: 4 }
                    source: Theme.prefs.wallpaper.startsWith("/") ? "file://" + Theme.prefs.wallpaper : Theme.shareUrl + "/wallpapers/" + Theme.prefs.wallpaper + ".jpg"
                    sourceSize: Qt.size(460, 280)
                    fillMode: Image.PreserveAspectCrop
                    opacity: 0.8
                }
            }
            Repeater {
                model: [["tl", 0, 0], ["tr", 1, 0], ["bl", 0, 1], ["br", 1, 1]]
                delegate: Select {
                    required property var modelData
                    width: 170
                    x: modelData[1] ? parent.width / 2 + 125 : parent.width / 2 - 125 - width
                    y: modelData[2] ? 140 : 24
                    options: page.cornerActions
                    value: page.corner(modelData[0])
                    onPicked: v => Theme.setIn("hotCorners", modelData[0], v)
                }
            }
        }
    }
    Caption { text: "Move the pointer into a corner of the screen to start an action." }
}
