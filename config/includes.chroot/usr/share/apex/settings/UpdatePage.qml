import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "ui"

Page {
    id: page
    title: I18n.tr("Software Update")

    property var pending: []       // upgradable packages
    property var atomic: ({})      // apex-atomic status --json

    Process {
        id: probe
        running: true
        command: ["sh", "-c", "apt list --upgradable 2>/dev/null | sed -n 's#^\\([^/]*\\)/.*#\\1#p'"]
        stdout: StdioCollector { onStreamFinished: page.pending = text.split("\n").filter(Boolean) }
    }
    Process {
        id: atomicProbe
        running: true
        command: ["apex-atomic", "status", "--json"]
        stdout: StdioCollector { onStreamFinished: { try { page.atomic = JSON.parse(text) } catch (e) {} } }
    }
    Timer { interval: 5000; running: true; repeat: true; onTriggered: { probe.running = true; atomicProbe.running = true } }

    Group {
        SRow {
            label: page.atomic.staged ? "An update is ready" : page.pending.length ? page.pending.length + " updates available" : "Apex is up to date"
            icon: "system-software-update-symbolic"
            detail: page.atomic.staged ? "Restart to start using it. Until then nothing has changed." :
                    page.pending.length ? page.pending.slice(0, 12).join(", ") + (page.pending.length > 12 ? "…" : "") : "Checked daily."
            Button {
                visible: page.atomic.staged ?? false
                text: I18n.tr("Restart Now")
                primary: true
                onClicked: Quickshell.execDetached(["qs", "ipc", "-p", "/usr/share/apex/shell", "call", "session", "restart"])
            }
            Button {
                visible: !page.atomic.staged
                text: page.pending.length ? "Update Now…" : "Check Now…"
                primary: page.pending.length > 0
                onClicked: Quickshell.execDetached(["apex-terminal", "--title", "Software Update", "--", "apex-update"])
            }
        }
    }

    Header { text: I18n.tr("How updates are installed") }
    Group {
        SRow {
            label: I18n.tr("Atomic updates")
            detail: I18n.tr("Updates are prepared in a copy of the system and switched in at the next restart, all at once. If something goes wrong, the previous system is one click away. Off: updates install directly (with a snapshot first).")
            Toggle {
                checked: page.atomic.enabled ?? false
                onToggled: on => Quickshell.execDetached(["pkexec", "/usr/bin/apex-atomic", on ? "enable" : "disable"])
            }
        }
        SRow {
            visible: page.atomic.enabled ?? false
            label: I18n.tr("Read-only system")
            detail: I18n.tr("Apps and system files can't be changed while Apex runs — not by mistake, and not by malware. Installs are prepared like updates and need a restart.")
            Toggle {
                checked: page.atomic.readonly ?? false
                onToggled: on => Quickshell.execDetached(["pkexec", "/usr/bin/apex-atomic", "enable", on ? "--readonly" : "--writable"])
            }
        }
        SRow {
            visible: page.atomic.previous ?? false
            label: I18n.tr("Previous system")
            detail: I18n.tr("The system as it was before the last atomic update.")
            Button { text: I18n.tr("Go Back…"); onClicked: Quickshell.execDetached(["apex-terminal", "--title", "Go Back", "--hold", "--", "pkexec", "/usr/bin/apex-atomic", "rollback"]) }
        }
        SRow {
            visible: (page.atomic.old ?? 0) > 0
            label: I18n.tr("Free up space: delete older systems")
            detail: page.atomic.old + (page.atomic.old === 1 ? " older system is" : " older systems are") + " kept from going back or restoring snapshots. The previous system stays."
            Button { text: I18n.tr("Delete"); destructive: true; onClicked: Quickshell.execDetached(["pkexec", "/usr/bin/apex-atomic", "cleanup"]) }
        }
    }
}
