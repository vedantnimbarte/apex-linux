import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "ui"

// Time Machine: hourly Btrfs backups of the system and home to an external disk (apex-backup).
Page {
    id: page
    title: "Time Machine"

    property var st: ({})          // apex-backup status --json
    property var disks: []         // apex-backup disks --json
    property bool choosing: false
    property var confirmErase: null

    Process {
        id: status
        running: true
        command: ["apex-backup", "status", "--json"]
        stdout: StdioCollector { onStreamFinished: { try { page.st = JSON.parse(text) } catch (e) {} } }
    }
    Process {
        id: diskProbe
        command: ["apex-backup", "disks", "--json"]
        stdout: StdioCollector { onStreamFinished: { try { page.disks = JSON.parse(text) } catch (e) { page.disks = [] } } }
    }
    Timer { interval: 3000; running: true; repeat: true; onTriggered: { status.running = true; if (page.choosing) diskProbe.running = true } }
    function run(args) { Quickshell.execDetached(["apex-backup"].concat(args)); status.running = true }
    function size(b) { return b >= 1e12 ? (b / 1e12).toFixed(1) + " TB" : Math.round(b / 1e9) + " GB" }
    function ago(t) {
        if (!t) return "Never"
        const s = Date.now() / 1000 - t
        return s < 120 ? "Just now" : s < 7200 ? Math.round(s / 60) + " minutes ago" : s < 172800 ? Math.round(s / 3600) + " hours ago" : Math.round(s / 86400) + " days ago"
    }

    Group {
        SRow {
            label: page.st.configured ? "Backup disk: " + (page.st.label || "Apex Backup") : "No backup disk"
            icon: "drive-removable-media-symbolic"
            detail: !page.st.configured ? "Back up everything to an external disk. Keeps hourly backups for 24 hours, daily for a month and monthly for a year."
                  : page.st.running ? "Backing up…"
                  : (page.st.error ? "Last attempt failed: " + page.st.error + "\n" : "") + "Latest backup: " + page.ago(page.st.last) + (page.st.present ? "" : " · disk not connected")
            Button { text: page.st.configured ? "Change Disk…" : "Add Backup Disk…"; primary: !page.st.configured; onClicked: { page.choosing = true; diskProbe.running = true } }
        }
        SRow {
            visible: page.st.configured ?? false
            label: "Back up automatically"
            detail: "Every hour while the disk is connected."
            Toggle { checked: page.st.auto ?? false; onToggled: on => page.run(["auto", on ? "on" : "off"]) }
        }
        SRow {
            visible: page.st.configured ?? false
            label: "Backups"
            detail: (page.st.count ?? 0) + " on the disk"
            Button { text: "Browse Backups"; enabled: page.st.present ?? false; onClicked: page.run(["browse"]) }
            Button { text: "Back Up Now"; primary: true; enabled: (page.st.present ?? false) && !page.st.running; onClicked: page.run(["now"]) }
        }
    }
    Caption { text: "To restore, browse the backups and copy files back — or reinstall Apex and restore your whole home folder." }

    Header { visible: page.choosing; text: "Choose a Backup Disk" }
    Group {
        visible: page.choosing
        Repeater {
            model: page.disks
            delegate: SRow {
                required property var modelData
                label: (modelData.label || modelData.model || modelData.path) + " · " + page.size(modelData.size)
                icon: "drive-harddisk-usb-symbolic"
                detail: modelData.path + (modelData.fstype ? " · " + modelData.fstype : "") + (modelData.ready ? " · ready for backups" : "")
                Button {
                    visible: modelData.ready
                    text: "Use This Disk"
                    primary: true
                    onClicked: { page.run(["use", modelData.uuid]); page.choosing = false }
                }
                Button {
                    visible: !modelData.ready
                    text: "Erase and Use…"
                    destructive: true
                    onClicked: page.confirmErase = modelData
                }
            }
        }
        SRow { visible: page.disks.length === 0; label: "Connect an external disk"; detail: "USB and Thunderbolt disks appear here." }
        SRow { label: ""; Button { text: "Cancel"; onClicked: page.choosing = false } }
    }

    Rectangle {
        visible: page.confirmErase !== null
        Layout.fillWidth: true
        implicitHeight: eraseCol.implicitHeight + 28
        radius: 10
        color: Qt.rgba(1, 0.27, 0.23, 0.12)
        border.color: Theme.red
        ColumnLayout {
            id: eraseCol
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 8
            Text {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: "Erase “" + (page.confirmErase?.label || page.confirmErase?.model || page.confirmErase?.path || "") + "” (" + page.size(page.confirmErase?.size ?? 0) + ")?"
                color: Theme.text
                font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold }
            }
            Text {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: "Everything on " + (page.confirmErase?.path ?? "") + " will be deleted and can't be recovered. The disk will be used only for Apex backups."
                color: Theme.textDim
                font { family: Theme.font; pixelSize: 12 }
            }
            RowLayout {
                Item { Layout.fillWidth: true }
                Button { text: "Cancel"; onClicked: page.confirmErase = null }
                Button {
                    text: "Erase"
                    destructive: true
                    onClicked: { page.run(["erase", page.confirmErase.path]); page.confirmErase = null; page.choosing = false }
                }
            }
        }
    }
}
