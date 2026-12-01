import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "ui"

// Updates: everything waiting in one place. Osprey itself (osprey-desktop) and the system come from apt (the lists
// are refreshed daily by osprey-update-check); apps from Flathub from flatpak. "Update All" runs osprey-update in
// a Terminal (apt asks for your password there), which updates both.
Page {
    id: view
    title: I18n.tr("Updates")

    property var apt: []            // [{ name, version }]
    property var flat: []           // [{ id, name, version }]
    property bool checked: false
    property bool checking: false
    readonly property bool osprey: apt.some(p => p.name === "osprey-desktop")

    function check() {
        checking = true
        aptProc.running = true
        flatProc.running = true
    }
    Component.onCompleted: check()

    Process {
        id: aptProc
        command: ["sh", "-c", "apt list --upgradable 2>/dev/null | sed -n 's#^\\([^/]*\\)/[^ ]* \\([^ ]*\\).*#\\1\\t\\2#p'"]
        stdout: StdioCollector {
            onStreamFinished: view.apt = text.split("\n").filter(l => l.includes("\t")).map(l => {
                const [name, version] = l.split("\t")
                return { name: name, version: version }
            })
        }
        onRunningChanged: if (!running) { view.checked = true; view.checking = flatProc.running }
    }
    Process {
        id: flatProc
        command: ["flatpak", "remote-ls", "--updates", "--app", "--columns=application,name,version"]
        stdout: StdioCollector {
            onStreamFinished: view.flat = text.split("\n").filter(l => l.includes("\t")).map(l => {
                const [id, name, version] = l.split("\t")
                return { id: id, name: name, version: version }
            })
        }
        onRunningChanged: if (!running) view.checking = aptProc.running
    }
    // Back from the Terminal: look again.
    Process {
        id: updating
        command: ["osprey-terminal", "--title", "Software Update", "--", "osprey-update"]
        onExited: view.check()
    }

    RowLayout {
        Layout.fillWidth: true
        Caption {
            Layout.fillWidth: true
            text: view.checking && !view.checked ? I18n.tr("Checking for updates…")
                : !view.apt.length && !view.flat.length ? I18n.tr("Everything is up to date.")
                : (view.apt.length + view.flat.length) + " " + I18n.tr("updates available.")
                  + (view.osprey ? " " + I18n.tr("Includes a new version of Osprey.") : "")
        }
        Button { text: I18n.tr("Check Again"); enabled: !view.checking && !updating.running; onClicked: view.check() }
        Button {
            text: updating.running ? I18n.tr("Updating…") : I18n.tr("Update All")
            primary: true
            enabled: (view.apt.length + view.flat.length) > 0 && !updating.running
            onClicked: updating.running = true
        }
    }

    Header { visible: view.apt.length > 0; text: I18n.tr("Osprey and system") }
    Group {
        visible: view.apt.length > 0
        Repeater {
            // Osprey first, then the rest by name
            model: view.apt.slice().sort((a, b) => (b.name === "osprey-desktop") - (a.name === "osprey-desktop") || (a.name < b.name ? -1 : 1))
            delegate: SRow {
                required property var modelData
                icon: modelData.name === "osprey-desktop" ? "/usr/share/osprey/branding/logo.svg" : "package-x-generic-symbolic"
                label: modelData.name === "osprey-desktop" ? "Osprey" : modelData.name
                detail: modelData.version
            }
        }
    }

    Header { visible: view.flat.length > 0; text: I18n.tr("Apps from Flathub") }
    Group {
        visible: view.flat.length > 0
        Repeater {
            model: view.flat
            delegate: SRow {
                required property var modelData
                icon: modelData.id
                label: modelData.name || modelData.id
                detail: modelData.version
            }
        }
    }
    Caption {
        text: I18n.tr("A snapshot is taken before system updates, so System Settings › Snapshots can undo one.")
    }
}
