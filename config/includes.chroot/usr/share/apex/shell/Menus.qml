pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Contents of the menu bar menus. App menus send the standard shortcut to the
// focused app (Cmd+C -> Ctrl+C...), so File/Edit/View work in every app.
Singleton {
    readonly property var active: Hyprland.activeToplevel
    readonly property bool hasApp: !!active && Hypr.isNormal(active)
    readonly property string appName: hasApp ? Apps.name(Hypr.cls(active)) : "Desktop"
    readonly property bool tiled: Hypr.tiled[Hyprland.focusedWorkspace?.id] ?? Theme.tilingDefault

    function key(k, shift) { return () => Hypr.cmd(k, shift) }

    // ------------------------------------------------------------ the app's own menus
    // Qt/KDE apps export their menus over D-Bus (apex-appmenu); then the menu bar shows them
    // instead of the generic File/Edit/View.
    property var appMenus: []
    readonly property int activePid: hasApp ? (active?.lastIpcObject?.pid ?? 0) : 0
    onActivePidChanged: refreshAppMenus()
    function refreshAppMenus() { if (activePid > 0) registry.reload(); else appMenus = [] }
    FileView {
        id: registry
        path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/apex-appmenu.json"
        printErrors: false
        onLoaded: {
            let known = false
            try { known = !!JSON.parse(text())[String(activePid)] } catch (e) {}
            if (!known) { appMenus = []; return }
            layoutProc.command = ["apex-appmenu", "layout", String(activePid)]
            layoutProc.running = true
        }
        onLoadFailed: appMenus = []
    }
    Process {
        id: layoutProc
        stdout: StdioCollector { onStreamFinished: { try { appMenus = JSON.parse(text) } catch (e) { appMenus = [] } } }
    }
    function clickAppMenu(id) { Quickshell.execDetached(["apex-appmenu", "click", String(activePid), String(id)]) }
    // Submenus are shown inline, indented under their title.
    // ponytail: flattened submenus; real cascading menus if apps with deep menus need them.
    function appMenuItems(menu, indent) {
        const out = []
        for (const c of (menu.children ?? [])) {
            if (c.sep) { out.push({ sep: true }); continue }
            if (c.children) {
                out.push({ text: (indent ?? "") + c.label, enabled: false })
                for (const i of appMenuItems(c, (indent ?? "") + "    ")) out.push(i)
                continue
            }
            const id = c.id
            out.push({ text: (indent ?? "") + c.label, hint: c.shortcut ?? "", enabled: c.enabled !== false, checked: c.checked === true,
                       action: () => clickAppMenu(id) })
        }
        return out
    }
    // Titles for the menu bar: [title, () => items].
    readonly property var titles: {
        const std = [["File", () => fileMenu()], ["Edit", () => editMenu()], ["View", () => viewMenu()],
                     ["Window", () => windowMenu()], ["Help", () => helpMenu()]]
        if (!appMenus.length) return std
        const mine = appMenus.filter(m => !m.sep && m.label).map(m => [m.label, () => appMenuItems(m)])
        const has = l => mine.some(m => m[0] === l)
        if (!has("Window")) mine.push(std[3])
        if (!has("Help")) mine.push(std[4])
        return mine
    }

    function apexMenu() {
        return [
            { text: "About This Computer", action: () => About.show() },
            { sep: true },
            { text: "System Settings…", action: () => Quickshell.execDetached(["apex-settings"]) },
            { text: "App Store…", action: () => Quickshell.execDetached(["apex-store"]) },
            { text: Updates.count > 0 ? "Software Update… (" + Updates.count + ")" : Updates.staged ? "Restart to Update…" : "Software Update…",
              action: () => Quickshell.execDetached(["apex-settings", "update"]) },
            { sep: true },
            { text: "Game Mode", enabled: Apps.byId("steam") !== null, action: () => Quickshell.execDetached(["apex-session", "switch", "game"]) },
            { sep: true },
            { text: "Force Quit " + appName, hint: "⌥⌘⎋", enabled: hasApp, action: () => Hypr.dispatch("hl.dsp.window.kill()") },
            { sep: true },
            { text: "Sleep", action: () => Session.sleep() },
            { text: "Restart…", action: () => Session.ask("restart") },
            { text: "Shut Down…", action: () => Session.ask("shutdown") },
            { sep: true },
            { text: "Lock Screen", hint: "⌃⌘Q", action: () => Session.lock() },
            { text: "Log Out…", hint: "⇧⌘Q", action: () => Session.ask("logout") },
        ]
    }

    function appMenu() {
        return [
            { text: "Hide " + appName, hint: "⌘H", enabled: hasApp, action: () => Hypr.lua("apex.hide_app()") },
            { sep: true },
            { text: "Quit " + appName, hint: "⌘Q", enabled: hasApp, action: () => Hypr.lua("apex.quit_app()") },
        ]
    }

    function fileMenu() {
        return [
            { text: "New Window", hint: "⌘N", enabled: hasApp, action: key("N") },
            { text: "New Tab", hint: "⌘T", enabled: hasApp, action: key("T") },
            { text: "Open…", hint: "⌘O", enabled: hasApp, action: key("O") },
            { sep: true },
            { text: "Save", hint: "⌘S", enabled: hasApp, action: key("S") },
            { text: "Save As…", hint: "⇧⌘S", enabled: hasApp, action: key("S", true) },
            { text: "Print…", hint: "⌘P", enabled: hasApp, action: key("P") },
            { sep: true },
            { text: "Close", hint: "⌘W", enabled: hasApp, action: () => Hypr.lua("apex.close()") },
        ]
    }

    function editMenu() {
        return [
            { text: "Undo", hint: "⌘Z", enabled: hasApp, action: key("Z") },
            { text: "Redo", hint: "⇧⌘Z", enabled: hasApp, action: key("Z", true) },
            { sep: true },
            { text: "Cut", hint: "⌘X", enabled: hasApp, action: key("X") },
            { text: "Copy", hint: "⌘C", enabled: hasApp, action: key("C") },
            { text: "Paste", hint: "⌘V", enabled: hasApp, action: key("V") },
            { text: "Select All", hint: "⌘A", enabled: hasApp, action: key("A") },
            { sep: true },
            { text: "Find…", hint: "⌘F", enabled: hasApp, action: key("F") },
        ]
    }

    function viewMenu() {
        return [
            { text: "Zoom In", hint: "⌘+", enabled: hasApp, action: key("equal") },
            { text: "Zoom Out", hint: "⌘−", enabled: hasApp, action: key("minus") },
            { text: "Actual Size", hint: "⌘0", enabled: hasApp, action: key("0") },
            { sep: true },
            { text: "Reload", hint: "⌘R", enabled: hasApp, action: key("R") },
            { sep: true },
            { text: (active?.lastIpcObject?.fullscreen ?? 0) >= 2 ? "Exit Full Screen" : "Enter Full Screen", hint: "⌃⌘F", enabled: hasApp,
              action: () => Hypr.dispatch('hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" })') },
        ]
    }

    // The menu bar's desktop menu: every desktop (a full-screen app's by its name), then New / Remove.
    function desktopMenu() {
        const cur = Hypr.desktop?.id
        return Hypr.desktops.map(d => ({ text: Hypr.desktopName(d), checked: d.id === cur, hint: d.n <= 9 ? "⌃" + d.n : "",
                                         action: () => Hypr.workspace(d.id) }))
            .concat([
                { sep: true },
                { text: "New Desktop", action: () => Hypr.newDesktop() },
                { text: "Remove This Desktop", enabled: Hypr.desktops.length > 1, action: () => Hypr.removeDesktop() },
                { sep: true },
                { text: "Overview", hint: "⌃↑", action: () => Quickshell.execDetached(["qs", "ipc", "-p", "/usr/share/apex/shell", "call", "mission", "toggle"]) },
            ])
    }

    function windowMenu() {
        const list = [
            { text: "Minimize", hint: "⌘M", enabled: hasApp, action: () => Hypr.lua("apex.minimize()") },
            { text: "Zoom", enabled: hasApp, action: () => Hypr.lua('apex.snap("up")') },
            { sep: true },
            { text: "Tile Window to Left", hint: "⌥⌘←", enabled: hasApp, action: () => Hypr.lua('apex.snap("left")') },
            { text: "Tile Window to Right", hint: "⌥⌘→", enabled: hasApp, action: () => Hypr.lua('apex.snap("right")') },
            { text: "Center", hint: "⌥⌘↓", enabled: hasApp, action: () => Hypr.lua('apex.snap("down")') },
            { text: "Fill", hint: "⌥⌘↩", enabled: hasApp, action: () => Hypr.lua('apex.snap("fill")') },
            { sep: true },
            { text: "Top Left Quarter", hint: "⌥⌘U", enabled: hasApp, action: () => Hypr.lua('apex.snap("tl")') },
            { text: "Top Right Quarter", hint: "⌥⌘I", enabled: hasApp, action: () => Hypr.lua('apex.snap("tr")') },
            { text: "Bottom Left Quarter", hint: "⌥⌘J", enabled: hasApp, action: () => Hypr.lua('apex.snap("bl")') },
            { text: "Bottom Right Quarter", hint: "⌥⌘K", enabled: hasApp, action: () => Hypr.lua('apex.snap("br")') },
            { text: "Left Third", hint: "⌥⌘D", enabled: hasApp, action: () => Hypr.lua('apex.snap("l3")') },
            { text: "Center Third", hint: "⌥⌘F", enabled: hasApp, action: () => Hypr.lua('apex.snap("c3")') },
            { text: "Right Third", hint: "⌥⌘G", enabled: hasApp, action: () => Hypr.lua('apex.snap("r3")') },
            { text: "Left Two Thirds", hint: "⌥⌘E", enabled: hasApp, action: () => Hypr.lua('apex.snap("l23")') },
            { text: "Right Two Thirds", hint: "⌥⌘T", enabled: hasApp, action: () => Hypr.lua('apex.snap("r23")') },
            { sep: true },
            { text: "Tile This Desktop", hint: "⌃⌘T", checked: tiled, action: () => Hypr.lua("apex.toggle_tiling()") },
            { text: "Overview", hint: "⌃↑", action: () => Hypr.sh(Theme.ipc + "mission toggle") },
            { sep: true },
        ]
        for (const ws of Hyprland.workspaces.values.filter(w => w.id > 0 && w.id !== Hyprland.focusedWorkspace?.id))
            list.push({ text: "Move to Desktop " + ws.id, enabled: hasApp, action: () => Hypr.moveTo(active, ws.id) })
        list.push({ text: "Move to New Desktop", enabled: hasApp, action: () => Hypr.moveTo(active, '"emptyn"') })
        return list
    }

    function helpMenu() {
        return [
            { text: "Search", hint: "⌘Space", action: () => Hypr.sh(Theme.ipc + "spotlight toggle") },
            { text: "Keyboard Shortcuts", action: () => Quickshell.execDetached(["apex-settings", "keyboard"]) },
            { text: "Welcome Tour", action: () => Quickshell.execDetached(["apex-welcome"]) },
            { sep: true },
            { text: "Report a Problem…", action: () => Quickshell.execDetached(["apex-report"]) },
        ]
    }
}
