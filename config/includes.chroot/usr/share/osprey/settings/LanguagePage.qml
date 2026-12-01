import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "ui"

// Language & Region: the system language (LANG) and region formats (LC_TIME, numbers, money, paper,
// units), from /usr/share/i18n/SUPPORTED. settings-root generates a locale that isn't there yet.
Page {
    id: page
    title: I18n.tr("Language & Region")

    property var supported: []    // UTF-8 locale names
    property var cur: ({})        // localectl status: LANG, LC_TIME…
    property string lang: ""
    property string region: ""

    FileView {
        path: "/usr/share/i18n/SUPPORTED"
        onLoaded: page.supported = text().split("\n").filter(l => / UTF-8$/.test(l)).map(l => l.split(" ")[0])
    }
    Process {
        id: status
        running: true
        command: ["localectl", "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                const o = {}
                const re = /\b(LANG|LC_[A-Z]+)=(\S+)/g
                let m
                while ((m = re.exec(text)) !== null) o[m[1]] = m[2]
                page.cur = o
                page.lang = o.LANG ?? "C.UTF-8"
                page.region = o.LC_TIME ?? page.lang
            }
        }
    }
    Command { id: helper; onDone: status.running = true }

    function qtLocale(code) { return Qt.locale(code.split(/[.@]/)[0]) }
    function name(code) {
        const l = qtLocale(code)
        if (l.name === "C") return code
        const mod = code.includes("@") ? " – " + code.split("@")[1] : ""
        return l.nativeLanguageName + (l.nativeTerritoryName ? " (" + l.nativeTerritoryName + ")" : "") + mod
    }
    readonly property var options: supported.map(c => [c, name(c)]).sort((a, b) => a[1].localeCompare(b[1]))
    readonly property bool changed: lang !== (cur.LANG ?? "") || region !== (cur.LC_TIME ?? cur.LANG ?? "")

    Group {
        SRow {
            label: I18n.tr("Language")
            detail: I18n.tr("Menus and messages in apps that are translated.")
            Select { implicitWidth: 260; options: page.options; value: page.lang; onPicked: v => page.lang = v }
        }
        SRow {
            label: I18n.tr("Region")
            detail: {
                const l = page.qtLocale(page.region || "C")
                return "Dates, times, numbers and currency, e.g. " + new Date().toLocaleString(l, Locale.ShortFormat) + " · " + Number(1234.5).toLocaleString(l)
            }
            Select { implicitWidth: 260; options: page.options; value: page.region; onPicked: v => page.region = v }
        }
        SRow {
            label: ""
            Button { text: I18n.tr("Revert"); visible: page.changed; onClicked: status.running = true }
            Button {
                text: helper.running ? "Applying…" : "Apply"
                primary: true
                enabled: page.changed && !helper.running && page.lang !== ""
                onClicked: helper.root(["locale", page.lang, page.region])
            }
        }
    }
    Caption { text: helper.error || "Changes take effect the next time you log in." ; color: helper.error ? Theme.red : Theme.textDim }

    Header { text: I18n.tr("Keyboard") }
    Group {
        SRow {
            label: I18n.tr("Input sources")
            detail: I18n.tr("Keyboard layouts are set in Keyboard settings.")
            Button { text: I18n.tr("Keyboard Settings…"); onClicked: Quickshell.execDetached(["osprey-settings", "open", "keyboard"]) }
        }
    }
}
