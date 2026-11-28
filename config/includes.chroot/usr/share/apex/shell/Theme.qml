pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Colours, type and sizes for the whole shell, from the current theme (~/.config/apex/theme.json,
// written by apex-theme), and settings from ~/.config/apex/settings.json. Both reload live.
Singleton {
    id: theme

    readonly property var c: look.colors
    readonly property var s: look.style
    readonly property bool dark: look.dark
    readonly property string chosenTheme: prefs.theme || look.id   // "auto" or a theme id
    readonly property bool glass: s.glass !== false

    // Theme colour with transparency.
    function a(color, alpha) { const q = Qt.lighter(color, 1.0); return Qt.rgba(q.r, q.g, q.b, alpha) }

    readonly property color text: c.foreground
    readonly property color textDim: a(c.foreground, 0.6)
    readonly property color accent: c.accent
    // Text/icons on an accent fill: white on deep accents, the theme's background on pastel ones.
    readonly property color onAccent: lum(c.accent) > 0.55 ? c.background : "white"
    function lum(color) { const q = Qt.lighter(color, 1.0); return 0.299 * q.r + 0.587 * q.g + 0.114 * q.b }
    readonly property color red: c.red
    readonly property color bar: a(c.background, glass ? (dark ? 0.42 : 0.55) : 0.97)
    readonly property color panel: a(c.surface, glass ? (dark ? 0.74 : 0.80) : 0.98)
    readonly property color tile: a(c.foreground, dark ? 0.08 : 0.05)
    readonly property color hover: a(c.foreground, dark ? 0.12 : 0.08)
    readonly property color stroke: a(c.foreground, 0.12)
    readonly property color dock: a(c.surface, glass ? (dark ? 0.45 : 0.5) : 0.97)
    // Apex signature: a light hairline along the top of glass panels ("light catching the glass").
    readonly property color edge: a(dark ? "#ffffff" : "#ffffff", dark ? 0.16 : 0.75)
    // App icon tiles (AppTile.qml): the theme's surface, lifted toward its text colour, with a hint of accent.
    readonly property color tileTop: Qt.tint(Qt.tint(c.surface, a(c.foreground, dark ? 0.20 : 0.0)), a(c.accent, 0.06))
    readonly property color tileBottom: Qt.tint(c.surface, a(dark ? c.background : c.foreground, dark ? 0.35 : 0.07))
    readonly property color tileEdge: a(dark ? "#ffffff" : "#000000", dark ? 0.10 : 0.08)

    readonly property string wallpaper: prefs.wallpaper
    readonly property bool tilingDefault: prefs.windows === "tiling"
    readonly property var focus: prefs.focus ?? {}
    readonly property var nightShift: prefs.nightShift ?? {}
    readonly property var hotCorners: prefs.hotCorners ?? {}
    readonly property var widgets: prefs.widgets ?? {}
    readonly property bool clock24: prefs.clock24 === true      // System Settings > Date & Time
    readonly property bool menuBarDate: prefs.menuBarDate !== false

    // Change a setting (any JSON value) through apex-settings, which keeps keys the shell doesn't know.
    function set(key, value) { Quickshell.execDetached(["apex-settings", "set", key, JSON.stringify(value)]) }
    function setIn(key, field, value) {
        const o = Object.assign({}, prefs[key] ?? {})
        o[field] = value
        set(key, o)
    }

    readonly property string font: s.font ?? "Inter"
    readonly property int fontSize: 13
    readonly property int radius: s.radius ?? 12
    // Corner radius scaled to the theme: r(10) is 10 with Apex's 12 px windows, 0 with square themes.
    function r(n) { return Math.round(n * radius / 12) }

    readonly property int barHeight: 30      // keep in sync with BAR in apex.lua
    readonly property int dockIcon: 50
    readonly property int dockReserve: 76    // keep in sync with DOCK in apex.lua

    readonly property string share: "/usr/share/apex"
    readonly property string shareUrl: "file:///usr/share/apex"   // use for Image/IconImage sources
    readonly property string ipc: "qs ipc -p /usr/share/apex/shell call "

    // "auto": Apex Light from 07:00, Apex Dark from 19:00 (apex-theme picks by the hour).
    SystemClock { id: clock; precision: SystemClock.Hours }
    readonly property int hour: clock.hours
    onHourChanged: if (prefs.theme === "auto") Quickshell.execDetached(["apex-theme", "apply"])

    // Auto-rotate (settings "wallpaperRotate": off | 15m | 1h | 1d): the theme's next wallpaper.
    readonly property int rotateMs: ({ "15m": 900000, "1h": 3600000, "1d": 86400000 })[prefs.wallpaperRotate] ?? 0
    Timer {
        interval: Math.max(60000, theme.rotateMs)
        running: theme.rotateMs > 0
        repeat: true
        onTriggered: Quickshell.execDetached(["apex-theme", "wallpaper", "next", "--quiet"])
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/apex/theme.json"
        watchChanges: true
        onFileChanged: reload()
        JsonAdapter {
            id: look
            // Apex Dark until apex-theme has written the file.
            property string id: "apex-dark"
            property bool dark: true
            property var colors: ({ background: "#1c1c1e", surface: "#2c2c2e", foreground: "#f5f5f7", muted: "#8e8e93",
                                    accent: "#0a84ff", red: "#ff453a", green: "#32d74b", yellow: "#ffd60a" })
            property var style: ({ radius: 12, glass: true, font: "Inter" })
        }
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/apex/settings.json"
        watchChanges: true
        onFileChanged: reload()
        JsonAdapter {
            id: prefs
            property string theme: ""
            property string wallpaper: "default"
            property string wallpaperRotate: "off"
            property string windows: "floating"
            property var focus: ({})
            property var nightShift: ({})
            property var hotCorners: ({})
            property var widgets: ({})
            property bool clock24: false
            property bool menuBarDate: true
        }
    }
}
