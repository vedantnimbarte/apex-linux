import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "ui"

// Default Apps: which app opens web links, mail, folders, files of each kind (xdg-settings / xdg-mime,
// stored in ~/.config/mimeapps.list), and Osprey's terminal (settings.json "terminal").
Page {
    id: page
    title: I18n.tr("Default Apps")

    // The first MIME type decides what's shown; choosing an app sets every type here that it can open.
    readonly property var kinds: [
        { label: I18n.tr("Web browser"), mimes: ["x-scheme-handler/http", "x-scheme-handler/https", "text/html"] },
        { label: I18n.tr("Email"), mimes: ["x-scheme-handler/mailto"] },
        { label: I18n.tr("Files"), mimes: ["inode/directory"] },
        { label: I18n.tr("Text"), mimes: ["text/plain", "text/markdown", "application/json", "application/xml"] },
        { label: I18n.tr("Images"), mimes: ["image/png", "image/jpeg", "image/gif", "image/webp", "image/svg+xml", "image/bmp", "image/tiff", "image/heic"] },
        { label: I18n.tr("Video"), mimes: ["video/mp4", "video/x-matroska", "video/webm", "video/quicktime", "video/x-msvideo"] },
        { label: I18n.tr("Music"), mimes: ["audio/mpeg", "audio/flac", "audio/ogg", "audio/x-wav", "audio/mp4", "audio/x-opus+ogg"] },
        { label: I18n.tr("PDF"), mimes: ["application/pdf"] },
    ]
    property var handlers: ({})    // MIME type -> [desktop file names]
    property var current: ({})     // MIME type -> desktop file name

    Process {
        id: probe
        running: true
        // MimeType lines of every app (user folders first, so their copies win), then the current defaults.
        command: ["sh", "-c", 'for d in "$HOME/.local/share/applications" "$HOME/.local/share/flatpak/exports/share/applications" '
                  + '/var/lib/flatpak/exports/share/applications /usr/local/share/applications /usr/share/applications; do '
                  + 'grep -Hs "^MimeType=" "$d"/*.desktop; done; echo @@; for m in "$@"; do echo "$m=$(xdg-mime query default "$m")"; done',
                  "sh"].concat(page.kinds.map(k => k.mimes[0]))
        stdout: StdioCollector {
            onStreamFinished: {
                const [apps, defs] = text.split("@@\n").concat([""])
                const h = {}, seen = {}
                for (const l of apps.split("\n")) {
                    const i = l.indexOf(":MimeType=")
                    if (i < 0) continue
                    const file = l.slice(0, i).split("/").pop()
                    if (seen[file]) continue
                    seen[file] = true
                    for (const m of l.slice(i + 10).split(";")) if (m) (h[m] = h[m] ?? []).push(file)
                }
                const cur = {}
                for (const l of defs.split("\n")) { const i = l.indexOf("="); if (i > 0) cur[l.slice(0, i)] = l.slice(i + 1) }
                page.handlers = h
                page.current = cur
            }
        }
    }
    Command { id: xdg; onDone: probe.running = true }

    function entry(file) { return DesktopEntries.applications.values.find(e => e.id === file.replace(/\.desktop$/, "")) ?? null }
    function options(kind) {
        const cur = current[kind.mimes[0]] ?? ""
        const files = (handlers[kind.mimes[0]] ?? []).filter(f => { const e = entry(f); return e && !e.noDisplay })
        if (cur && !files.includes(cur)) files.unshift(cur)
        const opts = files.map(f => [f, entry(f)?.name ?? f.replace(/\.desktop$/, "")]).sort((a, b) => a[1].localeCompare(b[1]))
        return cur ? opts : [["", "None"]].concat(opts)
    }
    function choose(kind, file) {
        if (!file) return
        if (kind.mimes[0] === "x-scheme-handler/http") xdg.run(["xdg-settings", "set", "default-web-browser", file])
        else xdg.run(["xdg-mime", "default", file].concat(kind.mimes.filter((m, i) => i === 0 || (handlers[m] ?? []).includes(file))))
    }

    Group {
        Repeater {
            model: page.kinds
            delegate: SRow {
                required property var modelData
                label: modelData.label
                Select {
                    implicitWidth: 220
                    options: page.options(modelData)
                    value: page.current[modelData.mimes[0]] ?? ""
                    onPicked: v => page.choose(modelData, v)
                }
            }
        }
        SRow {
            label: I18n.tr("Terminal")
            detail: I18n.tr("Opened by ⌘Return, and wherever Osprey needs a terminal.")
            Segmented {
                options: [["ptyxis", "Ptyxis"], ["kitty", "kitty"]]
                value: Theme.prefs.terminal
                onPicked: v => Theme.set("terminal", v)
            }
        }
    }
    Caption { visible: xdg.error !== ""; text: xdg.error; color: Theme.red }
    Caption { text: I18n.tr("Apps you install from the App Store appear here once they can open that kind of file.") }
}
