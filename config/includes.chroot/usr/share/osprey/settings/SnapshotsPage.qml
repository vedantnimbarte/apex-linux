import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "ui"

// Snapper snapshots of the system (taken before every software change) and of home (before
// and after each coding agent session). Restoring a system snapshot takes effect after a restart.
Page {
    id: page
    title: I18n.tr("Snapshots")

    property var system: []
    property var home: []
    property string booted: ""     // snapshot number when started from one (GRUB → Osprey snapshots)
    property var confirm: null

    Process {
        id: sysProbe
        running: true
        command: ["pkexec", "/usr/lib/osprey/snapshots", "list"]
        stdout: StdioCollector { onStreamFinished: { try { const d = JSON.parse(text); page.system = d.root ?? []; page.booted = d.booted ?? "" } catch (e) {} } }
    }
    Process {
        id: homeProbe
        running: true
        command: ["snapper", "--jsonout", "-c", "home", "list"]
        stdout: StdioCollector { onStreamFinished: { try { page.home = JSON.parse(text).home ?? [] } catch (e) {} } }
    }
    function refresh() { sysProbe.running = true; homeProbe.running = true }
    function when(s) { return (s.date ?? "").replace(/:\d\d$/, "") }
    function admin(args) {
        const p = Qt.createQmlObject('import Quickshell.Io; Process {}', page)
        p.command = ["pkexec", "/usr/lib/osprey/snapshots"].concat(args)
        p.exited.connect(() => { page.refresh(); p.destroy() })
        p.running = true
    }

    Rectangle {
        visible: page.booted !== ""
        Layout.fillWidth: true
        implicitHeight: bootCol.implicitHeight + 28
        radius: 10
        color: Qt.rgba(1, 0.62, 0.04, 0.14)
        border.color: "#ff9f0a"
        ColumnLayout {
            id: bootCol
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 8
            Text {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: I18n.tr("You started Osprey from snapshot ") + page.booted + "."
                color: Theme.text
                font { family: Theme.font; pixelSize: Theme.t(13); weight: Font.DemiBold }
            }
            Text {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: I18n.tr("Changes to the system are kept in memory and lost when you restart (your home folder is not affected). If this snapshot works, restore it to make it your system again.")
                color: Theme.textDim
                font { family: Theme.font; pixelSize: Theme.t(12) }
            }
            RowLayout {
                Item { Layout.fillWidth: true }
                Button { text: I18n.tr("Restore This Snapshot…"); primary: true; onClicked: page.confirm = { number: page.booted, description: "the snapshot you started from" } }
            }
        }
    }

    Header { text: I18n.tr("System") }
    Group {
        Repeater {
            model: page.system.slice().reverse().filter(s => s.number > 0).slice(0, 25)
            delegate: SRow {
                required property var modelData
                label: modelData.description === "apt" || !modelData.description
                       ? (modelData.type === "pre" ? "Before installing or updating software" : modelData.type === "post" ? "After installing or updating software" : "Snapshot")
                       : modelData.description === "boot" ? "At startup" : modelData.description
                detail: "#" + modelData.number + " · " + page.when(modelData) + (modelData.userdata?.important === "yes" ? " · important" : "")
                Button { text: I18n.tr("Restore…"); onClicked: page.confirm = modelData }
            }
        }
        SRow {
            label: page.system.length ? "" : "No system snapshots yet"
            detail: I18n.tr("Taken automatically before every install and update.")
            Button { text: I18n.tr("Take Snapshot Now"); onClicked: page.admin(["create", "Taken in System Settings"]) }
        }
    }
    Caption { text: I18n.tr("To try a snapshot without changing anything, press Esc while the computer starts and choose “Osprey snapshots”.") }

    Rectangle {
        visible: page.confirm !== null
        Layout.fillWidth: true
        implicitHeight: confirmCol.implicitHeight + 28
        radius: 10
        color: Theme.group
        border.color: Theme.accent
        ColumnLayout {
            id: confirmCol
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 8
            Text {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: I18n.tr("Restore the system to snapshot #") + (page.confirm?.number ?? "") + "?"
                color: Theme.text
                font { family: Theme.font; pixelSize: Theme.t(13); weight: Font.DemiBold }
            }
            Text {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: I18n.tr("Apps and system settings go back to how they were (") + (page.confirm?.description ?? "") + "). Your files in the home folder stay as they are. The current system is kept as a backup. Restart to finish."
                color: Theme.textDim
                font { family: Theme.font; pixelSize: Theme.t(12) }
            }
            RowLayout {
                Item { Layout.fillWidth: true }
                Button { text: I18n.tr("Cancel"); onClicked: page.confirm = null }
                Button { text: I18n.tr("Restore"); primary: true; onClicked: { page.admin(["rollback", String(page.confirm.number)]); page.confirm = null } }
            }
        }
    }

    Header { text: I18n.tr("Home Folder") }
    Group {
        Repeater {
            model: page.home.slice().reverse().filter(s => s.number > 0).slice(0, 20)
            delegate: SRow {
                required property var modelData
                label: modelData.description || "Snapshot"
                detail: "#" + modelData.number + " · " + page.when(modelData)
            }
        }
        SRow { visible: page.home.length <= 1; label: I18n.tr("No home snapshots yet"); detail: I18n.tr("Coding agent sessions take one before and after (undo with osprey-agent undo).") }
    }
}
