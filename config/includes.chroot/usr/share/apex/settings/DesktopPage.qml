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
    function widget(k) { return (Theme.prefs.widgets ?? {})[k] }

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

    Caption { text: "Drag a window to a screen edge to fill half of it, or near a corner for a quarter. More layouts are in the Window menu (⌥⌘U/I/J/K quarters, ⌥⌘D/F/G thirds)." }

    Header { text: "Widgets" }
    Group {
        SRow {
            label: "Clock"
            Toggle { checked: page.widget("clock") === true; onToggled: on => Theme.setIn("widgets", "clock", on) }
        }
        SRow {
            label: "Calendar"
            Toggle { checked: page.widget("calendar") === true; onToggled: on => Theme.setIn("widgets", "calendar", on) }
        }
        SRow {
            label: "Weather"
            detail: "From wttr.in, every 30 minutes. Leave the place empty to use your approximate location."
            Toggle { checked: page.widget("weather") === true; onToggled: on => Theme.setIn("widgets", "weather", on) }
        }
        SRow {
            visible: page.widget("weather") === true
            label: "Place"
            Field { implicitWidth: 160; text: page.widget("place") ?? ""; placeholder: "Automatic"; onAccepted: t => Theme.setIn("widgets", "place", t.trim()) }
            Segmented {
                options: [["c", "°C"], ["f", "°F"]]
                value: page.widget("units") ?? "c"
                onPicked: v => Theme.setIn("widgets", "units", v)
            }
        }
    }
    Caption { text: "Widgets sit on the desktop, top right, under your windows." }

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
