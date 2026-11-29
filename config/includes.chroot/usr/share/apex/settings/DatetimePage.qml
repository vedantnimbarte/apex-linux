import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "ui"

// Date & Time: time zone and network time (timedatectl, which asks for the password itself),
// and how the menu bar clock looks (settings.json clock24, menuBarDate).
Page {
    id: page
    title: I18n.tr("Date & Time")

    property var info: ({})       // timedatectl show
    property var zones: []
    property string zoneFilter: ""

    Process {
        id: show
        running: true
        command: ["timedatectl", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                const o = {}
                for (const l of text.split("\n")) { const i = l.indexOf("="); if (i > 0) o[l.slice(0, i)] = l.slice(i + 1) }
                page.info = o
            }
        }
    }
    Process {
        running: true
        command: ["timedatectl", "list-timezones"]
        stdout: StdioCollector { onStreamFinished: page.zones = text.split("\n").filter(z => z) }
    }
    Command { id: td; onDone: show.running = true }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    readonly property bool ntp: info.NTP === "yes"
    readonly property var zoneOptions: {
        const f = zoneFilter.toLowerCase().replace(/ /g, "_")
        const list = zones.filter(z => !f || z.toLowerCase().includes(f))
        const cur = info.Timezone ?? ""
        return (cur && !list.includes(cur) ? [cur] : []).concat(list).map(z => [z, z.replace(/_/g, " ")])
    }

    Group {
        SRow {
            label: I18n.tr("Set time and date automatically")
            detail: page.ntp ? (page.info.NTPSynchronized === "yes" ? "Synchronised with a time server." : "Waiting for a time server…")
                             : page.info.CanNTP === "no" ? "No time service is installed (systemd-timesyncd)." : "Off"
            Toggle {
                checked: page.ntp
                enabled: page.info.CanNTP !== "no" && !td.running
                onToggled: on => td.run(["timedatectl", "set-ntp", on ? "true" : "false"])
            }
        }
        SRow {
            visible: !page.ntp
            label: I18n.tr("Date and time")
            detail: I18n.tr("Year-month-day and time, e.g. ") + Qt.formatDateTime(clock.date, "yyyy-MM-dd HH:mm") + ". Press Return to set."
            Field {
                implicitWidth: 150
                Component.onCompleted: text = Qt.formatDateTime(new Date(), "yyyy-MM-dd HH:mm")   // not bound: the clock would overwrite typing
                onAccepted: t => /^\d{4}-\d{2}-\d{2} \d{1,2}:\d{2}(:\d{2})?$/.test(t.trim()) && td.run(["timedatectl", "set-time", t.trim()])
            }
        }
        SRow {
            label: I18n.tr("Time zone")
            detail: (page.info.Timezone ?? "").replace(/_/g, " ")
            Field { implicitWidth: 110; placeholder: I18n.tr("Search"); onTextChanged: page.zoneFilter = text.trim() }
            Select {
                implicitWidth: 220
                options: page.zoneOptions
                value: page.info.Timezone ?? ""
                onPicked: v => { if (v !== page.info.Timezone) td.run(["timedatectl", "set-timezone", v]) }
            }
        }
    }
    Caption { visible: td.error !== ""; text: td.error; color: Theme.red }

    Header { text: I18n.tr("Menu Bar Clock") }
    Group {
        SRow {
            label: "24-hour time"
            detail: Qt.formatDateTime(clock.date, Theme.prefs.clock24 ? "HH:mm" : "h:mm AP")
            Toggle { checked: Theme.prefs.clock24; onToggled: on => Theme.set("clock24", on) }
        }
        SRow {
            label: I18n.tr("Show the date")
            Toggle { checked: Theme.prefs.menuBarDate; onToggled: on => Theme.set("menuBarDate", on) }
        }
    }
}
