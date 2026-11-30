import QtQuick
import QtQuick.Layouts
import Quickshell
import "ui"

Page {
    title: I18n.tr("Focus")
    readonly property var f: Theme.prefs.focus ?? {}

    Group {
        SRow {
            label: I18n.tr("Do Not Disturb")
            icon: "weather-clear-night-symbolic"
            detail: I18n.tr("Notifications are kept in Notification Center without showing a banner. Urgent ones still show.")
            Toggle { checked: f.dnd === true; onToggled: on => Theme.setIn("focus", "dnd", on) }
        }
    }

    Header { text: I18n.tr("Schedule") }
    Group {
        SRow {
            label: I18n.tr("Turn on automatically")
            detail: I18n.tr("Every day between these times.")
            Toggle { checked: f.schedule === true; onToggled: on => Theme.setIn("focus", "schedule", on) }
        }
        SRow {
            visible: f.schedule === true
            label: I18n.tr("From")
            Field { implicitWidth: 70; text: f.from ?? "22:00"; onAccepted: t => /^\d{1,2}:\d{2}$/.test(t) && Theme.setIn("focus", "from", t) }
            Text { anchors.verticalCenter: parent.verticalCenter; text: "to"; color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.t(12) } }
            Field { implicitWidth: 70; text: f.to ?? "07:00"; onAccepted: t => /^\d{1,2}:\d{2}$/.test(t) && Theme.setIn("focus", "to", t) }
        }
        SRow {
            label: I18n.tr("While sharing or recording the screen")
            detail: I18n.tr("Silence banners while a screen recording is running.")
            Toggle { checked: f.whileRecording !== false; onToggled: on => Theme.setIn("focus", "whileRecording", on) }
        }
    }
    Caption { text: I18n.tr("A moon in the menu bar shows when Do Not Disturb is on. Type a time and press Return.") }
}
