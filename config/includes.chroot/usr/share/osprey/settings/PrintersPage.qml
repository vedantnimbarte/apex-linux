import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "ui"

// Printers through CUPS. Network printers (AirPrint / IPP Everywhere) and USB printers that
// speak IPP-over-USB show up by themselves; "Add Printer…" covers the rest.
Page {
    id: page
    title: I18n.tr("Printers & Scanners")

    property var printers: []     // [{ name, state, isDefault }]

    Process {
        id: probe
        running: true
        command: ["sh", "-c", "lpstat -d 2>/dev/null; lpstat -p 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const def = (/system default destination: (\S+)/.exec(text) ?? [])[1] ?? ""
                const out = []
                const re = /^printer (\S+) (?:is )?(.*?)\.?\s*$/gm     // (no String.matchAll in Qt's JS)
                let m
                while ((m = re.exec(text)) !== null)
                    out.push({ name: m[1], state: m[2].replace(/\s+since.*$/, ""), isDefault: m[1] === def })
                page.printers = out
            }
        }
    }
    Timer { interval: 5000; running: true; repeat: true; onTriggered: probe.running = true }

    Group {
        Repeater {
            model: page.printers
            delegate: SRow {
                required property var modelData
                label: modelData.name.replace(/_/g, " ")
                icon: "printer-symbolic"
                detail: (modelData.isDefault ? "Default · " : "") + modelData.state
                Button { visible: !modelData.isDefault; text: I18n.tr("Make Default"); onClicked: { Quickshell.execDetached(["lpoptions", "-d", modelData.name]); probe.running = true } }
                Button { text: I18n.tr("Print Queue"); onClicked: Quickshell.execDetached(["system-config-printer", "--show-jobs", modelData.name]) }
            }
        }
        SRow {
            label: page.printers.length ? "Add another printer" : "No printers"
            detail: I18n.tr("Printers on your network appear automatically.")
            Button { text: I18n.tr("Add Printer…"); primary: true; onClicked: Quickshell.execDetached(["system-config-printer"]) }
        }
    }

    Header { text: I18n.tr("Scanners") }
    Group {
        SRow {
            label: I18n.tr("Scan documents")
            detail: "Network scanners (eSCL/WSD) and most USB scanners are found automatically."
            Button { text: I18n.tr("Open Document Scanner"); onClicked: Quickshell.execDetached(["simple-scan"]) }
        }
    }
}
