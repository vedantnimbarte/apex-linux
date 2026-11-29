import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "ui"

// Flathub: search, install (for this user, no password) and remove apps.
Page {
    id: view
    property string search: ""
    property bool installedOnly: false
    title: installedOnly ? "Installed from Flathub" : search ? "Results for “" + search + "”" : "Flathub"

    property var results: []        // [{ id, name, summary, version }]
    property var installed: ({})    // app id -> true
    property var working: ({})      // app id -> "Installing…" / "Removing…"
    property bool ready: false
    property string status: ""
    readonly property string icons: Theme.home + "/.local/share/flatpak/appstream/flathub/x86_64/active/icons/128x128/"

    // First use: add Flathub for this user and fetch its catalogue.
    Process {
        id: setup
        running: true
        command: ["sh", "-c", "flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo && " +
                              "{ [ -d \"$HOME/.local/share/flatpak/appstream/flathub\" ] || flatpak update --user --appstream flathub; }"]
        onRunningChanged: if (!running) { view.ready = true; view.refresh() }
    }
    Process {
        id: searchProc
        command: ["flatpak", "search", "--columns=application,name,description,version", view.search]
        stdout: StdioCollector {
            onStreamFinished: view.results = text.split("\n").filter(l => l.includes("\t")).map(l => {
                const [id, name, summary, version] = l.split("\t")
                return { id: id, name: name, summary: summary, version: version }
            }).filter((r, i, a) => a.findIndex(x => x.id === r.id) === i).slice(0, 60)
        }
    }
    Process {
        id: listProc
        command: ["flatpak", "list", "--app", "--columns=application,name,description,version"]
        stdout: StdioCollector {
            onStreamFinished: {
                const rows = text.split("\n").filter(l => l.includes("\t")).map(l => {
                    const [id, name, summary, version] = l.split("\t")
                    return { id: id, name: name, summary: summary, version: version }
                })
                const m = {}
                for (const r of rows) m[r.id] = true
                view.installed = m
                if (view.installedOnly) view.results = rows
            }
        }
    }
    function refresh() {
        listProc.running = true
        if (!installedOnly && search && ready) searchProc.running = true
    }
    onSearchChanged: refresh()
    onInstalledOnlyChanged: refresh()

    function act(id, remove) {
        const w = Object.assign({}, working); w[id] = remove ? "Removing…" : "Installing…"; working = w
        const p = Qt.createQmlObject('import Quickshell.Io; Process {}', view)
        p.command = remove ? ["flatpak", "uninstall", "--user", "-y", "--noninteractive", id]
                           : ["flatpak", "install", "--user", "-y", "--noninteractive", "flathub", id]
        p.exited.connect(code => {
            const w2 = Object.assign({}, view.working); delete w2[id]; view.working = w2
            if (code !== 0) view.status = (remove ? "Couldn't remove " : "Couldn't install ") + id
            else if (!remove) Quickshell.execDetached(["notify-send", "-a", "App Store", "-i", "system-software-install", "Installed", id + " is in your apps."])
            view.refresh()
            p.destroy()
        })
        p.running = true
    }

    Caption { visible: !view.ready; text: I18n.tr("Connecting to Flathub…") }
    Caption { visible: view.ready && !view.installedOnly && !view.search; text: I18n.tr("Search for an app with the field in the sidebar. Apps from Flathub run in a sandbox and install for you only — no password needed.") }
    Caption { visible: view.status !== ""; text: view.status; color: Theme.red }

    Group {
        visible: view.results.length > 0
        Repeater {
            model: view.results
            delegate: SRow {
                required property var modelData
                label: modelData.name + (modelData.version ? "  " + modelData.version : "")
                detail: modelData.summary
                icon: view.icons + modelData.id + ".png"
                Button {
                    visible: view.installed[modelData.id] === true && !view.working[modelData.id]
                    text: I18n.tr("Open")
                    onClicked: Quickshell.execDetached(["flatpak", "run", modelData.id])
                }
                Button {
                    text: view.working[modelData.id] ?? (view.installed[modelData.id] ? "Remove" : "Get")
                    primary: !view.installed[modelData.id] && !view.working[modelData.id]
                    destructive: view.installed[modelData.id] === true
                    enabled: !view.working[modelData.id]
                    onClicked: view.act(modelData.id, view.installed[modelData.id] === true)
                }
            }
        }
    }
    Caption { visible: view.ready && view.search && !view.installedOnly && view.results.length === 0 && !searchProc.running; text: I18n.tr("No apps found.") }
}
