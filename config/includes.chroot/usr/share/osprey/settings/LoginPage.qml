import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "ui"

// Login Items: apps that open at login (~/.config/autostart) and system helpers that start in the
// background (/etc/xdg/autostart; turned off with a Hidden=true copy in ~/.config/autostart).
// systemd's xdg-autostart generator starts them (osprey.lua starts xdg-desktop-autostart.target).
Page {
    id: page
    title: I18n.tr("Login Items")

    readonly property string dir: Theme.home + "/.config/autostart/"
    readonly property var desktops: (Quickshell.env("XDG_CURRENT_DESKTOP") || "Hyprland").split(":")
    property var mine: []        // {file, name, icon}: apps you added
    property var system: []      // {file, name, icon, on}
    property bool choosing: false
    property string filter: ""

    Process {
        id: probe
        running: true
        command: ["sh", "-c", 'for f in "$HOME"/.config/autostart/*.desktop /etc/xdg/autostart/*.desktop; do [ -f "$f" ] && { echo "@@$f"; cat "$f"; }; done']
        stdout: StdioCollector {
            onStreamFinished: {
                const user = {}, sys = {}
                for (const block of text.split("@@").filter(b => b)) {
                    const lines = block.split("\n")
                    const path = lines[0], k = {}
                    let main = false
                    for (const l of lines.slice(1)) {
                        if (/^\[/.test(l)) { main = l.trim() === "[Desktop Entry]"; continue }
                        const i = l.indexOf("=")
                        if (main && i > 0) k[l.slice(0, i).trim()] = l.slice(i + 1).trim()
                    }
                    const file = path.split("/").pop()
                    const off = k.Hidden === "true" || k["X-GNOME-Autostart-enabled"] === "false"
                    const shown = (!k.OnlyShowIn || k.OnlyShowIn.split(";").some(d => page.desktops.includes(d)))
                               && !(k.NotShowIn ?? "").split(";").some(d => d && page.desktops.includes(d))
                    const item = { file: file, name: k.Name || file.replace(/\.desktop$/, ""), icon: k.Icon || "application-x-executable", off: off, shown: shown }
                    ;(path.startsWith("/etc/") ? sys : user)[file] = item
                }
                // Orca is switched in Accessibility.
                page.mine = Object.values(user).filter(u => !sys[u.file] && !u.off && u.file !== "orca-autostart.desktop")
                page.system = Object.values(sys).filter(s => s.shown && !s.off && s.file !== "orca-autostart.desktop")
                                     .map(s => Object.assign({}, s, { on: !(user[s.file]?.off ?? false) }))
                                     .sort((a, b) => a.name.localeCompare(b.name))
            }
        }
    }
    Command { id: files; onDone: probe.running = true }

    function write(file, entry) { files.run(["sh", "-c", 'mkdir -p "$(dirname "$1")" && printf %s "$2" > "$1"', "sh", page.dir + file, entry]) }
    function remove(file) { files.run(["rm", "-f", page.dir + file]) }
    function add(app) {
        // Field codes (%U, %f…) have nothing to open at login.
        const exec = app.execString.replace(/\s+%[fFuUdDnNickvm]/g, "")
        write(app.id + ".desktop", "[Desktop Entry]\nType=Application\nName=" + app.name + "\nExec=" + exec + "\nIcon=" + (app.icon || "") + "\n")
        choosing = false
    }
    readonly property var apps: DesktopEntries.applications.values
        .filter(e => !e.noDisplay && e.execString && !mine.some(m => m.file === e.id + ".desktop"))
        .filter(e => !filter || e.name.toLowerCase().includes(filter))
        .sort((a, b) => a.name.localeCompare(b.name))

    Header { text: I18n.tr("Open at Login") }
    Group {
        Repeater {
            model: page.mine
            delegate: SRow {
                required property var modelData
                label: modelData.name
                icon: modelData.icon
                Button { text: I18n.tr("Remove"); onClicked: page.remove(modelData.file) }
            }
        }
        SRow {
            label: page.mine.length ? "" : "No apps open at login"
            Button { text: I18n.tr("Add App…"); enabled: !page.choosing; onClicked: page.choosing = true }
        }
    }

    Header { visible: page.choosing; text: I18n.tr("Choose an App") }
    Group {
        visible: page.choosing
        SRow {
            label: ""
            Field { implicitWidth: 200; placeholder: I18n.tr("Search"); onTextChanged: page.filter = text.trim().toLowerCase() }
            Button { text: I18n.tr("Cancel"); onClicked: page.choosing = false }
        }
        Repeater {
            model: page.choosing ? page.apps : []
            delegate: SRow {
                required property var modelData
                label: modelData.name
                icon: modelData.icon || "application-x-executable"
                Button { text: I18n.tr("Add"); primary: true; onClicked: page.add(modelData) }
            }
        }
    }
    Caption { visible: files.error !== ""; text: files.error; color: Theme.red }

    Header { text: I18n.tr("Allow in the Background") }
    Group {
        Repeater {
            model: page.system
            delegate: SRow {
                required property var modelData
                label: modelData.name
                icon: modelData.icon
                Toggle {
                    checked: modelData.on
                    onToggled: on => on ? page.remove(modelData.file)
                                        : page.write(modelData.file, "[Desktop Entry]\nType=Application\nName=" + modelData.name + "\nHidden=true\n")
                }
            }
        }
        SRow { visible: page.system.length === 0; label: I18n.tr("None") }
    }
    Caption { text: I18n.tr("Helpers installed with apps and services. Changes take effect at the next login.") }
}
