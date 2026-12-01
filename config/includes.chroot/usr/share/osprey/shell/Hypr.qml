pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import "logic.js" as Logic

// Bridge to Hyprland: Lua helpers from osprey.lua, dispatchers, window lookups.
Singleton {
    id: root

    // Run Lua in the compositor, e.g. Hypr.lua("osprey.snap('left')").
    function lua(code) { Quickshell.execDetached(["hyprctl", "eval", code]) }
    // Run a dispatcher, e.g. Hypr.dispatch("hl.dsp.focus({ workspace = 2 })").
    function dispatch(code) { Quickshell.execDetached(["hyprctl", "dispatch", code]) }
    function sh(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }

    function addr(t) {
        const a = t?.address ?? ""
        return a.startsWith("0x") ? a : "0x" + a
    }
    function cls(t) { return t?.wayland?.appId || t?.lastIpcObject?.class || "" }
    function isMinimized(t) { return t?.workspace?.name === "special:minimized" }
    function isNormal(t) { return !!t?.workspace && t.workspace.id > 0 }

    function focus(t) {
        if (isMinimized(t)) lua(`osprey.restore("${addr(t)}")`)
        else dispatch(`hl.dsp.focus({ window = "address:${addr(t)}" })`)
    }
    function close(t) { dispatch(`hl.dsp.window.close({ window = "address:${addr(t)}" })`) }
    function workspace(id) { dispatch(`hl.dsp.focus({ workspace = ${id} })`) }
    function moveTo(t, id) { dispatch(`hl.dsp.window.move({ window = "address:${addr(t)}", workspace = ${id}, follow = false })`) }
    function cmd(key, shift) { lua(`osprey.cmd("${key}"${shift ? ", true" : ""})`) }

    readonly property var toplevels: Hyprland.toplevels.values

    // Each screen has its own row of desktops, by position (Desktop 1, 2, 3…). `screen` is a screen
    // (monitor) name; without one, the focused screen.
    // Removing and adding go through osprey.lua: osprey.remove_desktop(id), osprey.new_desktop(screen).
    function desktopsOn(screen) {
        return Logic.desktops(Hyprland.workspaces.values.map(w => ({ id: w.id, screen: w.monitor?.name })),
                              screen ?? Hyprland.focusedMonitor?.name)
    }
    // The desktop a screen shows.
    function desktopOn(screen) {
        const m = Hyprland.monitors.values.find(m => m.name === screen) ?? Hyprland.focusedMonitor
        const ds = desktopsOn(m?.name)
        return ds.find(d => d.id === m?.activeWorkspace?.id) ?? ds[0] ?? null
    }
    readonly property var desktops: desktopsOn()      // the focused screen's
    readonly property var desktop: desktopOn()
    function desktopName(d) { return I18n.tr("Desktop %1", d.n) }
    function removeDesktop(id) { lua(id === undefined ? "osprey.remove_desktop()" : `osprey.remove_desktop(${id})`) }
    function newDesktop(screen) { lua(screen ? `osprey.new_desktop("${screen}")` : "osprey.new_desktop()") }
    // A window to a new desktop after the last one on its screen (where + and New Desktop put it), staying where you are.
    function moveToNewDesktop(t) { lua(`osprey.move_to_new_desktop("${addr(t)}")`) }

    // Window addresses, most recently focused first (Cmd+Tab order).
    property var mru: []
    Connections {
        target: Hyprland
        function onActiveToplevelChanged() {
            const t = Hyprland.activeToplevel
            if (!t) return
            const a = root.addr(t)
            root.mru = [a].concat(root.mru.filter(x => x !== a)).slice(0, 200)
        }
    }

    // Desktops switched to tiling (workspace id -> true). osprey.lua reports changes via the OSD IPC.
    property var tiled: ({})
    function setTiled(on) {
        const t = Object.assign({}, tiled)
        t[Hyprland.focusedWorkspace?.id] = on     // explicit false overrides a tiling default
        tiled = t
    }

    // Keep lastIpcObject (class, size, position) fresh.
    Connections {
        target: Hyprland
        function onRawEvent(e) {
            if (e.name === "minimized" && e.data.endsWith(",1"))
                root.lua(`osprey.minimize("${e.data.split(",")[0]}")`)
            if (["openwindow", "closewindow", "movewindow", "movewindowv2", "changefloatingmode", "fullscreen"].includes(e.name))
                Hyprland.refreshToplevels()
        }
    }
}
