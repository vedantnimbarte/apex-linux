pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import "logic.js" as Logic

// Bridge to Hyprland: Lua helpers from apex.lua, dispatchers, window lookups.
Singleton {
    id: root

    // Run Lua in the compositor, e.g. Hypr.lua("apex.snap('left')").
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
        if (isMinimized(t)) lua(`apex.restore("${addr(t)}")`)
        else dispatch(`hl.dsp.focus({ window = "address:${addr(t)}" })`)
    }
    function close(t) { dispatch(`hl.dsp.window.close({ window = "address:${addr(t)}" })`) }
    function workspace(id) { dispatch(`hl.dsp.focus({ workspace = ${id} })`) }
    function moveTo(t, id) { dispatch(`hl.dsp.window.move({ window = "address:${addr(t)}", workspace = ${id}, follow = false })`) }
    function cmd(key, shift) { lua(`apex.cmd("${key}"${shift ? ", true" : ""})`) }

    readonly property var toplevels: Hyprland.toplevels.values

    // Desktops by position (Desktop 1, 2, 3…; cls set on a full-screen app's own desktop), and the current one.
    // Removing and adding go through apex.lua: apex.remove_desktop(id), apex.new_desktop().
    readonly property var desktops: Logic.desktops(
        Hyprland.workspaces.values.map(w => ({ id: w.id })),
        toplevels.map(t => ({ ws: t.workspace?.id ?? 0, fullscreen: t.lastIpcObject?.fullscreen ?? 0, cls: cls(t) })))
    readonly property var desktop: desktops.find(d => d.id === (Hyprland.focusedWorkspace?.id ?? 1)) ?? desktops[0] ?? null
    function desktopName(d) { return d.cls ? Apps.name(d.cls) : "Desktop " + d.n }
    function removeDesktop(id) { lua(id === undefined ? "apex.remove_desktop()" : `apex.remove_desktop(${id})`) }
    function newDesktop() { lua("apex.new_desktop()") }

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

    // Desktops switched to tiling (workspace id -> true). apex.lua reports changes via the OSD IPC.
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
                root.lua(`apex.minimize("${e.data.split(",")[0]}")`)
            if (["openwindow", "closewindow", "movewindow", "movewindowv2", "changefloatingmode", "fullscreen"].includes(e.name))
                Hyprland.refreshToplevels()
        }
    }
}
