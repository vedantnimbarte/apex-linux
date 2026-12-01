import QtQuick
import QtQuick.Layouts
import Quickshell
import "ui"

Page {
    id: page
    title: I18n.tr("Desktop & Dock")

    readonly property var cornerActions: [["", "—"], ["mission", "Overview"], ["spotlight", "Search"],
                                          ["notifications", "Notification Center"], ["store", "App Store"],
                                          ["lock", "Lock Screen"], ["desktop", "Show Desktop"]]
    function corner(k) { return (Theme.prefs.hotCorners ?? {})[k] ?? "" }
    function widget(k) { return (Theme.prefs.widgets ?? {})[k] }
    // Clock and Calendar are on until turned off; the rest are off until turned on (Weather contacts wttr.in).
    function widgetOn(k) { return k === "clock" || k === "calendar" ? widget(k) !== false : widget(k) === true }
    readonly property var widgetList: [
        ["clock", I18n.tr("Clock"), I18n.tr("Medium adds an analog clock.")],
        ["calendar", I18n.tr("Calendar"), I18n.tr("Medium adds today's and tomorrow's events.")],
        ["upnext", I18n.tr("Up Next"), I18n.tr("Your next events, from Calendar and Internet Accounts.")],
        ["weather", I18n.tr("Weather"), I18n.tr("From wttr.in, every 30 minutes. Leave the place empty to use your approximate location. Medium adds a 3-day forecast.")],
        ["worldclock", I18n.tr("World Clock"), I18n.tr("The time in other cities.")],
        ["timers", I18n.tr("Alarms & Timers"), I18n.tr("Your next alarm, running timers, and buttons to start one.")],
        ["nowplaying", I18n.tr("Now Playing"), I18n.tr("Music or video playing in any app, with controls.")],
        ["battery", I18n.tr("Battery"), I18n.tr("This computer and Bluetooth devices that report their charge.")],
        ["monitor", I18n.tr("System Monitor"), I18n.tr("CPU, memory and disk use. Medium adds network speed.")],
        ["notes", I18n.tr("Notes"), I18n.tr("Your latest note. Medium shows the last three.")],
        ["status", I18n.tr("Updates & Backups"), I18n.tr("Waiting updates and your last backup.")],
        ["ask", I18n.tr("Ask Osprey"), I18n.tr("Opens Ask in Search, ready for your question.")]
    ]
    readonly property var cityOptions: [["", "—"]].concat([
        "America/Los_Angeles", "America/Denver", "America/Chicago", "America/New_York", "America/Toronto", "America/Mexico_City",
        "America/Sao_Paulo", "America/Buenos_Aires", "Europe/London", "Europe/Dublin", "Europe/Lisbon", "Europe/Paris",
        "Europe/Berlin", "Europe/Madrid", "Europe/Rome", "Europe/Amsterdam", "Europe/Stockholm", "Europe/Warsaw",
        "Europe/Athens", "Europe/Istanbul", "Europe/Moscow", "Africa/Cairo", "Africa/Lagos", "Africa/Nairobi",
        "Africa/Johannesburg", "Asia/Dubai", "Asia/Karachi", "Asia/Kolkata", "Asia/Dhaka", "Asia/Bangkok",
        "Asia/Jakarta", "Asia/Singapore", "Asia/Hong_Kong", "Asia/Shanghai", "Asia/Taipei", "Asia/Seoul", "Asia/Tokyo",
        "Australia/Perth", "Australia/Sydney", "Pacific/Auckland", "Pacific/Honolulu", "UTC"
    ].map(z => [z, z.split("/").pop().replace(/_/g, " ")]))

    Header { text: I18n.tr("Dock") }
    Group {
        SRow {
            label: I18n.tr("Size")
            Text { anchors.verticalCenter: parent.verticalCenter; text: I18n.tr("Small"); color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.t(11) } }
            SliderControl {
                property int shownSize: 0
                from: 32; to: 80; stepSize: 2
                value: Theme.prefs.dockSize
                // The dock follows the slider live; saving (which moves snapped windows) waits for release.
                onMoved: v => {
                    if (Math.round(v) === shownSize) return
                    shownSize = Math.round(v)
                    Quickshell.execDetached(["qs", "ipc", "-p", "/usr/share/osprey/shell", "call", "dock", "preview", String(shownSize)])
                }
                onReleased: v => { shownSize = 0; Theme.set("dockSize", Math.round(v)) }
            }
            Text { anchors.verticalCenter: parent.verticalCenter; text: I18n.tr("Large"); color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.t(11) } }
        }
        SRow {
            label: I18n.tr("Magnification")
            detail: I18n.tr("Icons grow as the pointer passes over them.")
            SliderControl {
                visible: Theme.prefs.dockMagnify > 0
                from: 0.2; to: 1; stepSize: 0.05
                value: Theme.prefs.dockMagnify
                onReleased: v => Theme.set("dockMagnify", Math.round(v * 20) / 20)
            }
            Toggle { checked: Theme.prefs.dockMagnify > 0; onToggled: on => Theme.set("dockMagnify", on ? 0.55 : 0) }
        }
        SRow {
            label: I18n.tr("Position on screen")
            Segmented {
                options: [["left", "Left"], ["bottom", "Bottom"], ["right", "Right"]]
                value: Theme.prefs.dockPosition
                onPicked: v => Theme.set("dockPosition", v)
            }
        }
        SRow {
            label: I18n.tr("Automatically hide and show the Dock")
            detail: I18n.tr("Windows can use the whole screen; the Dock comes back when the pointer reaches its edge.")
            Toggle { checked: Theme.prefs.dockAutohide; onToggled: on => Theme.set("dockAutohide", on) }
        }
    }

    Header { text: I18n.tr("Windows") }
    Group {
        SRow {
            label: I18n.tr("New desktops")
            detail: I18n.tr("Floating windows you arrange yourself, or tiled side by side. ⌃⌘T switches the current desktop.")
            Segmented {
                options: [["floating", "Floating"], ["tiling", "Tiling"]]
                value: Theme.prefs.windows
                onPicked: v => Theme.set("windows", v)
            }
        }
    }

    Caption { text: "Drag a window to a screen edge to fill half of it, or near a corner for a quarter. More layouts are in the Window menu (⌥⌘U/I/J/K quarters, ⌥⌘D/F/G thirds)." }

    Header { text: I18n.tr("Widgets") }
    Group {
        Repeater {
            model: page.widgetList
            delegate: SRow {
                id: row
                required property var modelData
                readonly property string wid: modelData[0]
                readonly property bool shown: page.widgetOn(wid)
                label: modelData[1]
                detail: modelData[2]
                Segmented {
                    visible: row.shown
                    options: [["s", "Small"], ["m", "Medium"]]
                    value: (page.widget("size") ?? {})[row.wid] === "m" ? "m" : "s"
                    onPicked: v => Theme.setIn("widgets", "size", Object.assign({}, page.widget("size") ?? {}, { [row.wid]: v }))
                }
                Toggle { checked: row.shown; onToggled: v => Theme.setIn("widgets", row.wid, v) }
            }
        }
    }
    Group {
        visible: page.widgetOn("weather") || page.widgetOn("worldclock")
        SRow {
            visible: page.widgetOn("weather")
            label: I18n.tr("Weather place")
            Field { implicitWidth: 160; text: page.widget("place") ?? ""; placeholder: I18n.tr("Automatic"); onAccepted: t => Theme.setIn("widgets", "place", t.trim()) }
            Segmented {
                options: [["c", "°C"], ["f", "°F"]]
                value: page.widget("units") ?? "c"
                onPicked: v => Theme.setIn("widgets", "units", v)
            }
        }
        SRow {
            visible: page.widgetOn("worldclock")
            label: I18n.tr("World Clock cities")
            detail: I18n.tr("Small shows the first two, Medium all four.")
            Repeater {
                model: 4
                delegate: Select {
                    required property int index
                    width: 130
                    options: page.cityOptions
                    value: (page.widget("cities") ?? [])[index] ?? ""
                    onPicked: v => {
                        const c = (page.widget("cities") ?? []).slice()
                        while (c.length < 4) c.push("")
                        c[index] = v
                        Theme.setIn("widgets", "cities", c)
                    }
                }
            }
        }
    }
    RowLayout {
        spacing: 8
        Button { text: I18n.tr("Arrange Widgets on the Desktop"); onClicked: Quickshell.execDetached(["qs", "ipc", "-p", "/usr/share/osprey/shell", "call", "widgets", "edit"]) }
        Button { text: I18n.tr("Reset Positions"); enabled: Object.keys(page.widget("pos") ?? {}).length > 0; onClicked: if (enabled) Theme.setIn("widgets", "pos", {}) }
    }
    Caption { text: I18n.tr("Widgets sit on the desktop under your windows. Right-click one to change its size or remove it; Arrange lets you drag them anywhere.") }

    Header { text: I18n.tr("Hot Corners") }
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
    Caption { text: I18n.tr("Move the pointer into a corner of the screen to start an action.") }
}
