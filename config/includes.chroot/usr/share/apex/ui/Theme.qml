pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Look of Apex's windowed apps (System Settings, App Store), matching the shell's Theme.
// `prefs` is ~/.config/apex/settings.json, reloaded live; change it with set(), which goes through
// `apex-settings set` so keys this app doesn't know about are kept.
Singleton {
    id: theme

    SystemClock { id: clock; precision: SystemClock.Hours }
    readonly property bool dark: prefs.appearance === "light" ? false
                                : prefs.appearance === "auto" ? (clock.hours >= 19 || clock.hours < 7) : true

    readonly property color text: dark ? "#f5f5f7" : "#1d1d1f"
    readonly property color textDim: dark ? Qt.rgba(0.96, 0.96, 0.97, 0.55) : Qt.rgba(0.11, 0.11, 0.12, 0.55)
    readonly property color accent: prefs.accent
    readonly property color red: "#ff453a"
    readonly property color green: "#30d158"
    readonly property color window: dark ? "#1e1e20" : "#f5f5f7"
    readonly property color sidebar: dark ? Qt.rgba(0.17, 0.17, 0.18, 0.86) : Qt.rgba(0.91, 0.91, 0.92, 0.86)
    readonly property color group: dark ? Qt.rgba(1, 1, 1, 0.05) : "#ffffff"
    readonly property color field: dark ? Qt.rgba(1, 1, 1, 0.08) : "#ffffff"
    readonly property color track: dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.12)
    readonly property color hover: dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.06)
    readonly property color stroke: dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.10)

    readonly property string font: "Inter"
    readonly property string share: "/usr/share/apex"
    readonly property string shareUrl: "file:///usr/share/apex"
    readonly property string home: Quickshell.env("HOME")

    readonly property alias prefs: prefs

    // Save one setting (any JSON value). The shell and Hyprland pick it up by themselves.
    function set(key, value) {
        prefs[key] = value     // show it now; the file watcher confirms it
        Quickshell.execDetached(["apex-settings", "set", key, JSON.stringify(value)])
    }
    // Merge into an object-valued setting, e.g. setIn("nightShift", "enabled", true).
    function setIn(key, field, value) {
        const o = Object.assign({}, prefs[key] || {})
        o[field] = value
        set(key, o)
    }
    function sh(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }
    function terminal(title, cmd) { Quickshell.execDetached(["kitty", "--title", title, "sh", "-c", cmd + '; echo; read -rp "Press Enter to close." _']) }

    FileView {
        path: theme.home + "/.config/apex/settings.json"
        watchChanges: true
        onFileChanged: reload()
        JsonAdapter {
            id: prefs
            property string appearance: "dark"
            property string accent: "#0a84ff"
            property string wallpaper: "default"
            property string windows: "floating"
            property string cmdKey: "super"
            property bool naturalScroll: true
            property bool tapToClick: true
            property real pointerSpeed: 0
            property int repeatRate: 40
            property int repeatDelay: 300
            property var monitors: []
            property var hotCorners: ({})
            property var nightShift: ({})
            property var focus: ({})
            property string updates: "standard"
            property string agent: "claude"
            property string aiBackend: "auto"
            property string aiModel: "claude-opus-5-5"
            property string aiLocalModel: "gemma3:4b"
            property string dictationModel: "base"
            property string dictationLanguage: "auto"
            property string agentMemory: "80%"
            property string agentCpu: ""
            property string agentNetwork: "all"
            property bool mcp: true
        }
    }
}
