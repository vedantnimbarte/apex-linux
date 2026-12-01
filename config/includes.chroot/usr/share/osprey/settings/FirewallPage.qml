import QtQuick
import QtQuick.Layouts
import Quickshell
import "ui"

// Firewall (ufw, through settings-root): on/off, block all incoming, and the apps and ports let in.
// Reading the state needs no password for administrators (polkit rule 50-osprey-settings.rules).
Page {
    id: page
    title: I18n.tr("Firewall")

    readonly property string blockComment: "Osprey: block all incoming"
    property bool loaded: false
    property bool missing: false
    property bool active: false
    property var rules: []          // {num, to, action, from, comment}
    property var apps: []           // ufw application profiles
    readonly property bool blockAll: rules.some(r => r.comment === blockComment)
    readonly property var shown: rules.filter(r => r.comment !== blockComment)
    property string app: ""

    Command {
        id: status
        onDone: (ok, out) => {
            page.loaded = ok
            page.missing = out.trim() === "missing"
            page.active = /^Status: active/m.test(out)
            const [, rules, apps] = out.split(/^@@\w+$/m).concat(["", ""])
            page.rules = rules.split("\n").map(l => /^\[\s*(\d+)\]\s+(.+?)\s{2,}(ALLOW|DENY|REJECT|LIMIT)(?: (IN|OUT|FWD))?\s+(.+?)(?:\s+#\s*(.*))?\s*$/.exec(l))
                              .filter(m => m).map(m => ({ num: Number(m[1]), to: m[2], action: m[3], dir: m[4] ?? "IN", from: m[5], comment: m[6] ?? "" }))
            page.apps = apps.split("\n").filter(l => /^  \S/.test(l)).map(l => l.trim())
            if (!page.apps.includes(page.app)) page.app = page.apps[0] ?? ""
        }
    }
    Command { id: act; onDone: status.root(["fw-status"]) }
    Component.onCompleted: status.root(["fw-status"])

    function label(r) {
        const what = r.to === "Anywhere" ? "All traffic" : r.to
        const verb = { ALLOW: "Allowed", DENY: "Blocked", REJECT: "Rejected", LIMIT: "Allowed, rate-limited" }[r.action] ?? r.action
        return [what, verb + (r.dir === "IN" ? "" : " (" + r.dir.toLowerCase() + ")") + (r.from.startsWith("Anywhere") ? "" : " from " + r.from)]
    }

    Caption { visible: !page.loaded && !status.running && status.error === ""; text: I18n.tr("Enter your password to see the firewall settings.") }
    Caption { visible: page.missing; text: I18n.tr("The firewall (ufw) isn't installed.") }

    Group {
        visible: page.loaded && !page.missing
        SRow {
            label: I18n.tr("Firewall")
            icon: "security-high-symbolic"
            detail: page.active ? "On. Incoming connections are blocked unless allowed below." : "Off. Any app can accept incoming connections."
            Toggle { checked: page.active; enabled: !act.running; onToggled: on => act.root(["fw-enable", on ? "on" : "off"]) }
        }
        SRow {
            visible: page.active
            label: I18n.tr("Block all incoming connections")
            detail: I18n.tr("Also blocks the apps and ports allowed below. Replies to your own connections still come in.")
            Toggle { checked: page.blockAll; enabled: !act.running; onToggled: on => act.root(["fw-block-all", on ? "on" : "off"]) }
        }
    }
    Caption { visible: act.error !== "" || status.error !== ""; text: act.error || status.error; color: Theme.red }

    Header { visible: page.active; text: I18n.tr("Rules") }
    Group {
        visible: page.active
        Repeater {
            model: page.shown
            delegate: SRow {
                required property var modelData
                readonly property var l: page.label(modelData)
                label: l[0]
                detail: l[1] + (modelData.comment ? " · " + modelData.comment : "")
                Button { text: I18n.tr("Remove"); enabled: !act.running; onClicked: act.root(["fw-delete", String(modelData.num)]) }
            }
        }
        SRow { visible: page.shown.length === 0; label: I18n.tr("No rules"); detail: I18n.tr("Nothing can connect to this computer from outside.") }
    }

    Header { visible: page.active; text: I18n.tr("Allow") }
    Group {
        visible: page.active
        SRow {
            visible: page.apps.length > 0
            label: I18n.tr("An app or service")
            Select { options: page.apps.map(a => [a, a]); value: page.app; onPicked: v => page.app = v }
            Button { text: I18n.tr("Allow"); enabled: page.app !== "" && !act.running; onClicked: act.root(["fw-allow", page.app]) }
        }
        SRow {
            label: I18n.tr("A port")
            detail: "e.g. 8080, 8080/tcp or 6000:6007/udp"
            Field {
                id: port
                implicitWidth: 140
                placeholder: "8080/tcp"
                onAccepted: t => allowPort.clicked()
            }
            Button {
                id: allowPort
                readonly property string spec: port.text.trim()
                text: I18n.tr("Allow")
                enabled: /^\d{1,5}(\/(tcp|udp))?$|^\d{1,5}:\d{1,5}\/(tcp|udp)$/.test(spec) && !act.running
                onClicked: { if (enabled) { act.root(["fw-allow", spec]); port.text = "" } }
            }
        }
    }
}
