import QtQuick
import QtQuick.Layouts
import Quickshell
import "ui"

// Notifications per app (settings.json "notifyApps"). The shell (Notifs.qml) adds an app the first
// time it sends a notification, and honours these choices.
Page {
    id: page
    title: I18n.tr("Notifications")

    readonly property var apps: Theme.prefs.notifyApps ?? {}
    readonly property var ids: Object.keys(apps).sort((a, b) => (apps[a].name ?? a).localeCompare(apps[b].name ?? b))

    function setApp(id, field, value) {
        const all = Object.assign({}, apps)
        all[id] = Object.assign({}, all[id] ?? {})
        all[id][field] = value
        Theme.set("notifyApps", all)
    }
    function icon(a) {
        const i = (a.icon ?? "").replace(/^file:\/\//, "")
        return i && !i.startsWith("image:") ? i : "preferences-system-notifications-symbolic"
    }

    Caption { visible: page.ids.length === 0; text: I18n.tr("Apps appear here after they send their first notification.") }

    Repeater {
        model: page.ids
        delegate: Group {
            id: app
            required property string modelData
            readonly property var a: page.apps[modelData] ?? {}
            SRow {
                label: app.a.name || app.modelData
                icon: page.icon(app.a)
                detail: app.a.allow === false ? "Off" : [app.a.banners !== false ? "Banners" : "", app.a.sound !== false ? "Sounds" : ""].filter(s => s).join(", ") || "Notification Center only"
                Toggle { checked: app.a.allow !== false; onToggled: on => page.setApp(app.modelData, "allow", on) }
            }
            SRow {
                visible: app.a.allow !== false
                label: I18n.tr("Show banners")
                Toggle { checked: app.a.banners !== false; onToggled: on => page.setApp(app.modelData, "banners", on) }
            }
            SRow {
                visible: app.a.allow !== false
                label: I18n.tr("Play sound")
                Toggle { checked: app.a.sound !== false; onToggled: on => page.setApp(app.modelData, "sound", on) }
            }
        }
    }
    Caption { text: I18n.tr("With banners off, notifications go straight to Notification Center. Do Not Disturb is in Focus.") }
}
