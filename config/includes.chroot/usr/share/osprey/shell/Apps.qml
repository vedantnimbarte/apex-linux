pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Installed applications, icons, launching, and the dock's pinned list.
Singleton {
    id: root

    readonly property var all: DesktopEntries.applications.values
        .filter(e => !e.noDisplay)
        .sort((a, b) => a.name.localeCompare(b.name))
    readonly property var pinned: cfg.pinned

    // Both read `all` first so bindings that call them re-run once apps finish loading.
    function byId(id) { return all.find(e => e.id === id) ?? null }
    function forClass(c) { return all.length && c ? DesktopEntries.heuristicLookup(c) : null }
    function icon(entry, fallback) {
        return Quickshell.iconPath(entry?.icon || fallback || "", "application-x-executable")
    }
    function name(c) {
        const e = forClass(c)
        if (e) return e.name
        const s = (c || "").split(".").pop()
        return s.charAt(0).toUpperCase() + s.slice(1)
    }
    // dgpu: on the dedicated GPU of a laptop with two (osprey-gpu; the Dock's "Open on Dedicated GPU").
    function launch(entry, dgpu) {
        if (!entry) return
        if (entry.runInTerminal) Quickshell.execDetached(["osprey-terminal", "--"].concat(entry.command))
        else if (dgpu) Quickshell.execDetached(["osprey-gpu", "run"].concat(entry.command))
        else entry.execute()
    }
    // A laptop with integrated and dedicated graphics (osprey-gpu hybrid).
    property bool hybrid: false
    Process {
        running: true
        command: ["osprey-gpu", "hybrid"]
        onExited: code => root.hybrid = code === 0
    }

    function isPinned(id) { return cfg.pinned.includes(id) }
    function setPinned(id, on) {
        const p = cfg.pinned.filter(x => x !== id)
        if (on) p.push(id)
        cfg.pinned = p
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/osprey/dock.json"
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        JsonAdapter {
            id: cfg
            property list<string> pinned: ["osprey-launchpad", "firefox-esr", "osprey-files", "org.gnome.Ptyxis", "org.gnome.TextEditor"]
        }
    }
}
