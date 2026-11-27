pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Colours, type and sizes for the whole shell. Light/dark, accent and wallpaper come from
// ~/.config/apex/settings.json (written by Setup Assistant; edit it and the shell updates live).
Singleton {
    id: theme

    // "auto" follows the clock: dark from 19:00 to 07:00.
    SystemClock { id: clock; precision: SystemClock.Hours }
    readonly property bool dark: prefs.appearance === "light" ? false
                                : prefs.appearance === "auto" ? (clock.hours >= 19 || clock.hours < 7) : true

    readonly property color text: dark ? "#f5f5f7" : "#1d1d1f"
    readonly property color textDim: dark ? Qt.rgba(0.96, 0.96, 0.97, 0.6) : Qt.rgba(0.11, 0.11, 0.12, 0.55)
    readonly property color accent: prefs.accent
    readonly property color red: "#ff453a"
    readonly property color bar: dark ? Qt.rgba(0.08, 0.08, 0.09, 0.42) : Qt.rgba(0.97, 0.97, 0.98, 0.55)
    readonly property color panel: dark ? Qt.rgba(0.15, 0.15, 0.16, 0.74) : Qt.rgba(0.97, 0.97, 0.98, 0.80)
    readonly property color tile: dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.05)
    readonly property color hover: dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.08)
    readonly property color stroke: dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.12)
    readonly property color dock: dark ? Qt.rgba(0.18, 0.18, 0.19, 0.45) : Qt.rgba(0.96, 0.96, 0.97, 0.5)

    readonly property string wallpaper: prefs.wallpaper
    readonly property bool tilingDefault: prefs.windows === "tiling"
    readonly property var focus: prefs.focus ?? {}
    readonly property var nightShift: prefs.nightShift ?? {}
    readonly property var hotCorners: prefs.hotCorners ?? {}

    // Change a setting (any JSON value) through apex-settings, which keeps keys the shell doesn't know.
    function set(key, value) { Quickshell.execDetached(["apex-settings", "set", key, JSON.stringify(value)]) }
    function setIn(key, field, value) {
        const o = Object.assign({}, prefs[key] ?? {})
        o[field] = value
        set(key, o)
    }

    readonly property string font: "Inter"
    readonly property int fontSize: 13
    readonly property int radius: 12

    readonly property int barHeight: 30      // keep in sync with BAR in apex.lua
    readonly property int dockIcon: 50
    readonly property int dockReserve: 76    // keep in sync with DOCK in apex.lua

    readonly property string share: "/usr/share/apex"
    readonly property string shareUrl: "file:///usr/share/apex"   // use for Image/IconImage sources
    readonly property string ipc: "qs ipc -p /usr/share/apex/shell call "

    // Terminals (and the coding agents in them) and GTK apps follow appearance and accent live.
    function syncApps() { Quickshell.execDetached(["/usr/lib/apex/theme-sync", dark ? "dark" : "light", String(prefs.accent)]) }
    onDarkChanged: Qt.callLater(syncApps)
    onAccentChanged: Qt.callLater(syncApps)
    Component.onCompleted: Qt.callLater(syncApps)

    FileView {
        path: Quickshell.env("HOME") + "/.config/apex/settings.json"
        watchChanges: true
        onFileChanged: reload()
        JsonAdapter {
            id: prefs
            property string appearance: "dark"
            property string accent: "#0a84ff"
            property string wallpaper: "default"
            property string windows: "floating"
            property var focus: ({})
            property var nightShift: ({})
            property var hotCorners: ({})
        }
    }
}
