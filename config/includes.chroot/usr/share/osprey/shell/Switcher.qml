import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import "logic.js" as Logic

// Cmd+Tab app switcher. Hyprland handles the keys (osprey.lua) while ⌘ is held and calls this over IPC:
// next/prev move the selection, commit (⌘ released) switches, quit/hide act on the selected app
// (⌘Q / ⌘H while switching), cancel (Esc) closes. A quick ⌘Tab switches without showing the panel.
PanelWindow {
    id: sw

    visible: false
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region { item: panel }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "osprey-panel"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None    // ⌘ stays with Hyprland, which sees its release

    property bool active: false
    property var apps: []          // window classes, most recent first
    property int index: 0
    readonly property string cur: apps[index] ?? ""

    function windowsOf(c) { return Hypr.toplevels.filter(t => Hypr.cls(t) === c && (Hypr.isNormal(t) || Hypr.isMinimized(t))) }
    function load() {
        Hyprland.refreshToplevels()
        const wins = Hypr.toplevels.filter(t => Hypr.isNormal(t) || Hypr.isMinimized(t)).map(t => ({ cls: Hypr.cls(t), addr: Hypr.addr(t) }))
        apps = Logic.appOrder(wins, Hypr.mru)
    }
    function step(d) {
        if (!active) {
            load()
            if (apps.length === 0) return
            active = true
            index = apps.length > 1 ? (d > 0 ? 1 : apps.length - 1) : 0
            showLater.restart()       // quick ⌘Tab: switch without flashing the panel
            return
        }
        if (apps.length) index = (index + d + apps.length) % apps.length
        visible = true
    }
    function close() { active = false; visible = false; showLater.stop() }
    function commit() {
        if (!active) return
        const c = cur
        close()
        if (!c) return
        // The app's most recently used window; restore it if minimized.
        const wins = windowsOf(c)
        const rank = t => { const i = Hypr.mru.indexOf(Hypr.addr(t)); return i < 0 ? 1e9 : i }
        wins.sort((a, b) => rank(a) - rank(b))
        if (wins.length) Hypr.focus(wins[0])
    }
    function quitSelected() {
        if (!active || !cur) return
        Hypr.lua(`osprey.quit_app("${cur}")`)
        apps = apps.filter(a => a !== cur)
        index = Math.min(index, Math.max(0, apps.length - 1))
        if (!apps.length) close()
    }
    function hideSelected() {
        if (!active || !cur) return
        for (const t of windowsOf(cur)) if (Hypr.isNormal(t)) Hypr.lua(`osprey.minimize("${Hypr.addr(t)}")`)
    }

    Timer { id: showLater; interval: 140; onTriggered: if (sw.active) sw.visible = true }

    IpcHandler {
        target: "switcher"
        function next(): void { sw.step(1) }
        function prev(): void { sw.step(-1) }
        function commit(): void { sw.commit() }
        function cancel(): void { sw.close() }
        function quit(): void { sw.quitSelected() }
        function hide(): void { sw.hideSelected() }
    }

    Rectangle {
        id: panel
        anchors.centerIn: parent
        width: row.width + 28
        height: 148
        radius: Theme.r(22)
        color: Theme.panel
        border.color: Theme.stroke
        GlassEdge {}

        Row {
            id: row
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 14 }
            spacing: 6
            Repeater {
                model: sw.apps
                delegate: Item {
                    id: cell
                    required property var modelData
                    required property int index
                    readonly property var entry: Apps.forClass(modelData)
                    width: 108; height: 108
                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.r(16)
                        color: cell.index === sw.index ? Theme.hover : "transparent"
                        border.color: cell.index === sw.index ? Theme.stroke : "transparent"
                    }
                    AppTile {
                        anchors.centerIn: parent
                        size: 80
                        source: Apps.icon(cell.entry, cell.modelData)
                        opacity: sw.windowsOf(cell.modelData).some(t => Hypr.isNormal(t)) ? 1 : 0.55   // all minimized
                    }
                    Text {      // the name under the selected app, like macOS
                        visible: cell.index === sw.index
                        anchors { horizontalCenter: parent.horizontalCenter; top: parent.bottom; topMargin: 4 }
                        text: Apps.name(cell.modelData)
                        color: Theme.text
                        font { family: Theme.font; pixelSize: Theme.t(13); weight: Font.DemiBold }
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: sw.index = cell.index
                        onClicked: { sw.index = cell.index; sw.commit() }
                    }
                }
            }
        }
    }
}
