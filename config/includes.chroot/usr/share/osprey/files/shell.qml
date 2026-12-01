//@ pragma UseQApplication
//@ pragma IconTheme Papirus-Dark
//@ pragma AppId osprey-files
// Osprey Files: Osprey's file manager. One process holds every Files window; `osprey-files PATH` opens another
// (through the "files" IPC target when it's running). The work is done by `osprey-files serve`, a helper that
// lists folders, watches them, and copies and moves with progress (JSON lines on its stdin/stdout).
import QtQuick
import Quickshell
import Quickshell.Io
import "ui"

ShellRoot {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string trash: "trash:///"
    property var places: ({ favourites: [], volumes: [], trash: 0 })
    property var jobs: []           // running jobs, and failed ones until dismissed: {job, op, done, total, name, error}
    property var cut: []            // paths cut with ⌘X: the next paste of exactly these moves them
    signal changed(string path)     // a watched folder (or the Trash) changed

    // ------------------------------------------------------------ the helper
    property int nextId: 1
    property var pending: ({})      // request id -> callback(reply)
    property var jobDone: ({})      // job id -> callback(finished event)
    property var queue: []          // requests written before the helper started
    property bool up: false

    Process {
        id: helper
        running: true
        command: ["osprey-files", "serve"]
        stdinEnabled: true
        stdout: SplitParser { onRead: line => root.receive(line) }
        onStarted: {
            root.up = true
            for (const l of root.queue) helper.write(l)
            root.queue = []
        }
        onExited: { root.up = false; root.pending = ({}); restart.start() }
    }
    Timer { id: restart; interval: 1000; onTriggered: helper.running = true }

    function call(op, args, cb) {
        const id = nextId++
        if (cb) pending[id] = cb
        const line = JSON.stringify(Object.assign({ id: id, op: op }, args || {})) + "\n"
        if (up) helper.write(line)
        else queue.push(line)
        return id
    }
    function receive(line) {
        let m
        try { m = JSON.parse(line) } catch (e) { return }
        if (m.event === "changed") { if (m.path === trash) placesTimer.restart(); return changed(m.path) }
        if (m.event === "places") return placesTimer.restart()
        if (m.event === "job") return jobEvent(m)
        const cb = pending[m.id]
        if (cb) { delete pending[m.id]; cb(m) }
    }

    // ------------------------------------------------------------ jobs (copy, move, compress, extract)
    function startJob(op, args, cb) {
        const id = call(op, args, r => { if (r.error) jobEvent({ job: id, finished: true, error: r.error }) })
        jobs = jobs.concat([{ job: id, op: op === "transfer" ? (args.move ? "move" : "copy") : op, done: 0, total: 0, name: "",
                              dest: args.dest ? label(args.dest) : "" }])
        if (cb) jobDone[id] = cb
    }
    function jobEvent(m) {
        if (!m.finished) {
            jobs = jobs.map(j => j.job === m.job ? Object.assign({}, j, m) : j)
            return
        }
        const cb = jobDone[m.job]
        delete jobDone[m.job]
        jobs = m.error ? jobs.map(j => j.job === m.job ? Object.assign({}, j, { error: m.error, finished: true }) : j)
                       : jobs.filter(j => j.job !== m.job)
        if (cb) cb(m)
    }
    function dismiss(job) { jobs = jobs.filter(j => j.job !== job) }
    function cancel(job) { call("cancel", { job: job }) }
    // Copy or move PATHS into DEST. move: true, false, or null (move on the same disk, copy to another).
    function transfer(paths, dest, move, cb) { startJob("transfer", { paths: paths, dest: dest, move: move }, cb) }

    // ------------------------------------------------------------ clipboard
    function copyFiles(paths, isCut) {
        cut = isCut ? paths : []
        call("clipset", { paths: paths })
    }
    function paste(dest, cb) {
        call("clipget", {}, r => {
            const paths = r.paths ?? []
            if (!paths.length) return
            const mv = cut.length === paths.length && cut.every(p => paths.includes(p))
            if (mv) cut = []
            transfer(paths, dest, mv, cb)
        })
    }

    // ------------------------------------------------------------ sidebar places
    function refreshPlaces() { call("places", {}, r => { if (!r.error) root.places = r }) }
    Timer { id: placesTimer; interval: 300; onTriggered: root.refreshPlaces() }

    // ------------------------------------------------------------ windows
    property var wins: []           // window ids
    property var starts: ({})       // window id -> { path, select: [paths] }
    property int nextWin: 1
    // P: a folder, a file (its folder opens with it selected), or files of one folder joined by newlines
    // ("Show in Folder" from other apps), which open in one window, all selected.
    function openWindow(p) {
        const items = (p || home).split("\n").filter(x => x)
        call("resolve", { path: items[0] }, r => {
            const id = nextWin++
            const dir = r.path || home
            starts[id] = { path: dir, select: !r.select ? [] : items.filter(x => parentOf(x) === dir) }
            wins = wins.concat([id])
        })
    }
    function closed(id) {
        wins = wins.filter(w => w !== id)
        if (!wins.length) Qt.quit()
    }
    Variants {
        model: root.wins
        delegate: Browser { app: root }
    }
    IpcHandler {
        target: "files"
        function open(path: string): void { root.openWindow(path) }
    }
    Component.onCompleted: {
        refreshPlaces()
        let targets = [home]               // OSPREY_FILES_OPEN: a JSON list of what `osprey-files` was asked to open
        try { targets = JSON.parse(Quickshell.env("OSPREY_FILES_OPEN") || "[]") } catch (e) {}
        for (const t of targets.length ? targets : [home]) openWindow(t)
    }

    // ------------------------------------------------------------ shared helpers
    property var iconCache: ({})
    // The first of NAMES the icon theme has (GIO lists the specific one first, then generic ones).
    function icon(names) {
        const k = names.join(",")
        if (iconCache[k] !== undefined) return iconCache[k]
        let p = ""
        for (const n of names) { p = Quickshell.iconPath(n, true); if (p) break }
        if (!p) p = Quickshell.iconPath("text-x-generic", "application-x-executable")
        iconCache[k] = p
        return p
    }
    readonly property var folderIcons: {
        const m = {}
        m[home] = "user-home"
        for (const f of places.favourites) if (f.path !== home) m[f.path] = f.icon.replace("-symbolic", "")
        return m
    }
    function folderIcon(path) { return folderIcons[path] ?? "folder" }
    function fileUrl(p) { return "file://" + p.split("/").map(encodeURIComponent).join("/") }
    function parentOf(p) { return p.substring(0, p.lastIndexOf("/")) || "/" }
    function label(p) {
        if (p === trash) return "Trash"
        if (p === home) return "Home"
        if (p === "/") return "Computer"
        return p.substring(p.lastIndexOf("/") + 1)
    }
    function inside(p, folder) { return p === folder || p.startsWith(folder.replace(/\/$/, "") + "/") }
    function size(b) {
        if (b < 1000) return b === 0 ? "Zero bytes" : b === 1 ? "1 byte" : b + " bytes"
        const u = ["KB", "MB", "GB", "TB"]
        let i = -1
        do { b /= 1000; i++ } while (b >= 1000 && i < u.length - 1)
        return (b >= 100 || i === 0 ? Math.round(b) : b.toFixed(b >= 10 ? 1 : 2).replace(/\.?0+$/, "")) + " " + u[i]
    }
    function when(t) {
        if (!t) return "—"
        const d = new Date(t * 1000), now = new Date()
        const fmt = Theme.prefs.clock24 ? "HH:mm" : "h:mm AP"
        const today = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime()
        if (d.getTime() >= today) return "Today at " + Qt.formatTime(d, fmt)
        if (d.getTime() >= today - 86400000) return "Yesterday at " + Qt.formatTime(d, fmt)
        return Qt.formatDate(d, "d MMM yyyy") + " at " + Qt.formatTime(d, fmt)
    }
    function items(n) { return n === 1 ? "1 item" : n + " items" }
}
