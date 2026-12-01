import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "ui"

Page {
    id: page
    title: I18n.tr("Software Update")

    property var pending: []       // upgradable packages
    property var atomic: ({})      // osprey-atomic status --json

    Process {
        id: probe
        running: true
        command: ["sh", "-c", "apt list --upgradable 2>/dev/null | sed -n 's#^\\([^/]*\\)/.*#\\1#p'"]
        stdout: StdioCollector { onStreamFinished: page.pending = text.split("\n").filter(Boolean) }
    }
    Process {
        id: atomicProbe
        running: true
        command: ["osprey-atomic", "status", "--json"]
        stdout: StdioCollector { onStreamFinished: { try { page.atomic = JSON.parse(text) } catch (e) {} } }
    }
    Timer { interval: 5000; running: true; repeat: true; onTriggered: { probe.running = true; atomicProbe.running = true; autoProbe.running = true } }

    // The next Debian release, once Debian has released it and this system is on the one before: ["forky", "14"].
    property var nextDebian: []
    Process {
        running: true
        command: ["osprey-release-upgrade", "--check"]
        stdout: StdioCollector { onStreamFinished: page.nextDebian = text.trim().split(" ").filter(Boolean) }
    }

    // Firmware (fwupd: computer, SSD, dock, keyboard…), from the metadata fwupd-refresh.timer fetches daily.
    property var firmware: []        // device names with an update
    Process {
        id: fwProbe
        running: true
        command: ["sh", "-c", "fwupdmgr get-updates --json 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: { try { page.firmware = (JSON.parse(text).Devices ?? []).map(d => d.Name) } catch (e) { page.firmware = [] } }
        }
    }
    property bool autoSecurity: true
    Process { id: autoProbe; running: true; command: ["test", "-e", "/etc/osprey/no-auto-security"]; onExited: code => page.autoSecurity = code !== 0 }
    Command { id: helper; onDone: autoProbe.running = true }

    Group {
        SRow {
            label: page.atomic.staged ? "An update is ready" : page.pending.length ? page.pending.length + " updates available" : "Osprey is up to date"
            icon: "system-software-update-symbolic"
            detail: page.atomic.staged ? "Restart to start using it. Until then nothing has changed." :
                    page.pending.length ? page.pending.slice(0, 12).join(", ") + (page.pending.length > 12 ? "…" : "") : "Checked daily."
            Button {
                visible: page.atomic.staged ?? false
                text: I18n.tr("Restart Now")
                primary: true
                onClicked: Quickshell.execDetached(["qs", "ipc", "-p", "/usr/share/osprey/shell", "call", "session", "restart"])
            }
            Button {
                visible: !page.atomic.staged
                text: page.pending.length ? "Update Now…" : "Check Now…"
                primary: page.pending.length > 0
                onClicked: Quickshell.execDetached(["osprey-terminal", "--title", "Software Update", "--", "osprey-update"])
            }
        }
    }

    Group {
        visible: page.nextDebian.length === 2
        SRow {
            label: I18n.tr("Osprey on Debian %1 is available", page.nextDebian[1] ?? "")
            icon: "system-software-update-symbolic"
            detail: I18n.tr("Debian's new release, “%1”, with newer apps, drivers and Linux. A snapshot is taken first, so you can go back.", page.nextDebian[0] ?? "")
            Button {
                text: I18n.tr("Upgrade…")
                onClicked: Quickshell.execDetached(["osprey-terminal", "--title", I18n.tr("Upgrade to Debian %1", page.nextDebian[1]), "--hold", "--",
                                                    "pkexec", "/usr/bin/osprey-release-upgrade"])
            }
        }
    }

    Group {
        SRow {
            label: page.firmware.length ? I18n.tr("Firmware updates available") : I18n.tr("Firmware is up to date")
            icon: "application-x-firmware-symbolic"
            detail: page.firmware.length ? page.firmware.join(", ") : I18n.tr("For the computer itself, its disk and devices like docks, when their makers publish updates (fwupd).")
            Button {
                text: page.firmware.length ? I18n.tr("Update Firmware…") : I18n.tr("Check Now")
                onClicked: {
                    if (page.firmware.length) {
                        Quickshell.execDetached(["osprey-terminal", "--title", "Firmware Update", "--hold", "--", "fwupdmgr", "update"])
                    } else {
                        Quickshell.execDetached(["fwupdmgr", "refresh", "--force"])
                        fwRecheck.restart()
                    }
                }
            }
        }
    }
    Timer { id: fwRecheck; interval: 8000; onTriggered: fwProbe.running = true }

    Header { text: I18n.tr("How updates are installed") }
    Group {
        SRow {
            label: I18n.tr("Install security updates automatically")
            detail: I18n.tr("Fixes from Debian's security team install by themselves each day, with a snapshot first. With atomic updates they wait for the next restart.")
            Toggle { checked: page.autoSecurity; enabled: !helper.running; onToggled: on => helper.root(["auto-security", on ? "on" : "off"]) }
        }
        SRow {
            label: I18n.tr("Atomic updates")
            detail: I18n.tr("Updates are prepared in a copy of the system and switched in at the next restart, all at once. If something goes wrong, the previous system is one click away. Off: updates install directly (with a snapshot first).")
            Toggle {
                checked: page.atomic.enabled ?? false
                onToggled: on => Quickshell.execDetached(["pkexec", "/usr/bin/osprey-atomic", on ? "enable" : "disable"])
            }
        }
        SRow {
            visible: page.atomic.enabled ?? false
            label: I18n.tr("Read-only system")
            detail: I18n.tr("Apps and system files can't be changed while Osprey runs — not by mistake, and not by malware. Installs are prepared like updates and need a restart.")
            Toggle {
                checked: page.atomic.readonly ?? false
                onToggled: on => Quickshell.execDetached(["pkexec", "/usr/bin/osprey-atomic", "enable", on ? "--readonly" : "--writable"])
            }
        }
        SRow {
            visible: page.atomic.previous ?? false
            label: I18n.tr("Previous system")
            detail: I18n.tr("The system as it was before the last atomic update.")
            Button { text: I18n.tr("Go Back…"); onClicked: Quickshell.execDetached(["osprey-terminal", "--title", "Go Back", "--hold", "--", "pkexec", "/usr/bin/osprey-atomic", "rollback"]) }
        }
        SRow {
            visible: (page.atomic.old ?? 0) > 0
            label: I18n.tr("Free up space: delete older systems")
            detail: page.atomic.old + (page.atomic.old === 1 ? " older system is" : " older systems are") + " kept from going back or restoring snapshots. The previous system stays."
            Button { text: I18n.tr("Delete"); destructive: true; onClicked: Quickshell.execDetached(["pkexec", "/usr/bin/osprey-atomic", "cleanup"]) }
        }
    }
}
