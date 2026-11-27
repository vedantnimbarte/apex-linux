pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// Contents of the menu bar menus. App menus send the standard shortcut to the
// focused app (Cmd+C -> Ctrl+C...), so File/Edit/View work in every app.
Singleton {
    readonly property var active: Hyprland.activeToplevel
    readonly property bool hasApp: !!active && Hypr.isNormal(active)
    readonly property string appName: hasApp ? Apps.name(Hypr.cls(active)) : "Desktop"
    readonly property bool tiled: Hypr.tiled[Hyprland.focusedWorkspace?.id] ?? Theme.tilingDefault

    function key(k, shift) { return () => Hypr.cmd(k, shift) }

    function apexMenu() {
        return [
            { text: "About This Computer", action: () => About.show() },
            { sep: true },
            { text: "System Settings…", action: () => Quickshell.execDetached(["gnome-text-editor", Quickshell.env("HOME") + "/.config/hypr/hyprland.lua"]) },
            { text: "Software Update…", action: () => Quickshell.execDetached(["kitty", "--title", "Software Update", "apex-update"]) },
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
            { text: "Enter Full Screen", hint: "⌃⌘F", enabled: hasApp, action: () => Hypr.dispatch('hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" })') },
        ]
    }

    function windowMenu() {
        const list = [
            { text: "Minimize", hint: "⌘M", enabled: hasApp, action: () => Hypr.lua("apex.minimize()") },
            { text: "Zoom", enabled: hasApp, action: () => Hypr.lua('apex.snap("up")') },
            { sep: true },
            { text: "Tile Window to Left", hint: "⌥⌘←", enabled: hasApp, action: () => Hypr.lua('apex.snap("left")') },
            { text: "Tile Window to Right", hint: "⌥⌘→", enabled: hasApp, action: () => Hypr.lua('apex.snap("right")') },
            { text: "Center", hint: "⌥⌘↓", enabled: hasApp, action: () => Hypr.lua('apex.snap("down")') },
            { sep: true },
            { text: "Tile This Desktop", hint: "⌃⌘T", checked: tiled, action: () => Hypr.lua("apex.toggle_tiling()") },
            { text: "Mission Control", hint: "⌃↑", action: () => Hypr.sh(Theme.ipc + "mission toggle") },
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
            { text: "Keyboard Shortcuts", action: () => Quickshell.execDetached(["gnome-text-editor", Theme.share + "/shortcuts.txt"]) },
        ]
    }
}
