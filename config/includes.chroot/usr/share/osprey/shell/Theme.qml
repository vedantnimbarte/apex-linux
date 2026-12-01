pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Colours, type and sizes for the whole shell, from the current theme (~/.config/osprey/theme.json,
// written by osprey-theme), and settings from ~/.config/osprey/settings.json. Both reload live.
Singleton {
    id: theme

    readonly property var c: look.colors
    readonly property var s: look.style
    readonly property bool dark: look.dark
    readonly property string chosenTheme: prefs.theme || look.id   // "auto" or a theme id
    // Accessibility › Increase contrast: solid panels, stronger secondary text and outlines.
    readonly property bool contrast: prefs.increaseContrast
    readonly property bool glass: s.glass !== false && !contrast

    // Theme colour with transparency.
    function a(color, alpha) { const q = Qt.lighter(color, 1.0); return Qt.rgba(q.r, q.g, q.b, alpha) }

    readonly property color text: c.foreground
    readonly property color textDim: a(c.foreground, contrast ? 0.85 : 0.6)
    readonly property color accent: c.accent
    // Text/icons on an accent fill: white on deep accents, the theme's background on pastel ones.
    readonly property color onAccent: lum(c.accent) > 0.55 ? c.background : "white"
    function lum(color) { const q = Qt.lighter(color, 1.0); return 0.299 * q.r + 0.587 * q.g + 0.114 * q.b }
    readonly property color red: c.red
    readonly property color bar: a(c.background, glass ? (dark ? 0.42 : 0.55) : 0.97)
    readonly property color panel: a(c.surface, glass ? (dark ? 0.74 : 0.80) : 0.98)
    readonly property color tile: a(c.foreground, dark ? 0.08 : 0.05)
    readonly property color hover: a(c.foreground, dark ? 0.12 : 0.08)
    readonly property color stroke: a(c.foreground, contrast ? 0.45 : 0.12)
    readonly property color dock: a(c.surface, glass ? (dark ? 0.45 : 0.5) : 0.97)
    // Osprey signature: a light hairline along the top of glass panels ("light catching the glass").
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
    readonly property bool osk: prefs.osk      // Accessibility › On-screen keyboard

    // Change a setting (any JSON value) through osprey-settings, which keeps keys the shell doesn't know.
    function set(key, value) { Quickshell.execDetached(["osprey-settings", "set", key, JSON.stringify(value)]) }
    function setIn(key, field, value) {
        const o = Object.assign({}, prefs[key] ?? {})
        o[field] = value
        set(key, o)
    }

    readonly property string font: s.font ?? "Inter"
    // Accessibility › Text size scales every text in the shell: Theme.t(11) instead of 11.
    readonly property real textScale: prefs.textScale > 0 ? prefs.textScale : 1
    function t(px) { return Math.round(px * textScale) }
    readonly property int fontSize: t(13)
    readonly property int radius: s.radius ?? 12
    // Corner radius scaled to the theme: r(10) is 10 with Osprey's 12 px windows, 0 with square themes.
    function r(n) { return Math.round(n * radius / 12) }

    readonly property int barHeight: 30      // keep in sync with BAR in osprey.lua
    // Desktop & Dock: icon size 32–80 (System Settings previews a size live via `dock preview`),
    // magnification 0 (off)–1, auto-hide, and which screen edge the dock sits on.
    function dockClamp(n) { return Math.max(32, Math.min(80, Math.round(n) || 50)) }
    readonly property int dockSaved: dockClamp(prefs.dockSize)
    property int dockPreview: 0
    onDockSavedChanged: dockPreview = 0      // the saved size takes over from the preview
    readonly property int dockIcon: dockPreview || dockSaved
    readonly property real dockMagnify: Math.max(0, Math.min(1, prefs.dockMagnify))
    readonly property bool dockAutohide: prefs.dockAutohide
    readonly property string dockEdge: ["left", "right"].includes(prefs.dockPosition) ? prefs.dockPosition : "bottom"
    // Space kept free for the dock; keep in sync with DOCK in osprey.lua.
    readonly property int dockReserve: dockAutohide ? 0 : dockIcon + 26
    IpcHandler {
        target: "dock"
        function preview(size: int): void { theme.dockPreview = size > 0 ? theme.dockClamp(size) : 0 }
    }

    readonly property string share: "/usr/share/osprey"
    readonly property string shareUrl: "file:///usr/share/osprey"   // use for Image/IconImage sources
    readonly property string ipc: "qs ipc -p /usr/share/osprey/shell call "

    // "auto": Osprey Light from 07:00, Osprey Dark from 19:00 (osprey-theme picks by the hour).
    SystemClock { id: clock; precision: SystemClock.Hours }
    readonly property int hour: clock.hours
    onHourChanged: if (prefs.theme === "auto") Quickshell.execDetached(["osprey-theme", "apply"])

    // Auto-rotate (settings "wallpaperRotate": off | 15m | 1h | 1d): the theme's next wallpaper.
    readonly property int rotateMs: ({ "15m": 900000, "1h": 3600000, "1d": 86400000 })[prefs.wallpaperRotate] ?? 0
    Timer {
        interval: Math.max(60000, theme.rotateMs)
        running: theme.rotateMs > 0
        repeat: true
        onTriggered: Quickshell.execDetached(["osprey-theme", "wallpaper", "next", "--quiet"])
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/osprey/theme.json"
        watchChanges: true
        onFileChanged: reload()
        JsonAdapter {
            id: look
            // Osprey Dark until osprey-theme has written the file.
            property string id: "osprey-dark"
            property bool dark: true
            property var colors: ({ background: "#1c1c1e", surface: "#2c2c2e", foreground: "#f5f5f7", muted: "#8e8e93",
                                    accent: "#0a84ff", red: "#ff453a", green: "#32d74b", yellow: "#ffd60a" })
            property var style: ({ radius: 12, glass: true, font: "Inter" })
        }
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/osprey/settings.json"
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
            property real textScale: 1
            property bool increaseContrast: false
            property bool osk: false
            property int dockSize: 50
            property real dockMagnify: 0.55
            property bool dockAutohide: false
            property string dockPosition: "bottom"
        }
    }
}
