pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Translations for every Osprey app and the shell: I18n.tr("English text") gives the text in the user's
// language from /usr/share/osprey/i18n/<lang>.json ({"English text": "translation"}), or the English text when
// there is no translation. Both language_REGION ("pt_BR") and the language alone ("pt") are read; the
// region's file wins. Set `lang` to switch while running (the installer does, when you pick a language).
// tools/i18n.py collects the texts into i18n/template.json for translators.
Singleton {
    id: i18n
    property string lang: (Quickshell.env("LC_ALL") || Quickshell.env("LANG") || "").split(/[.@]/)[0]
    property var region: ({})
    property var language: ({})

    // tr("Erase “%1”?", name): whole sentences with %1, %2… filled in, so translations can reorder them.
    function tr(text, ...args) {
        let s = region[text] || language[text] || text
        args.forEach((a, i) => { s = s.split("%" + (i + 1)).join(a) })
        return s
    }

    onLangChanged: { region = {}; language = {} }

    component Table: FileView {
        property string name
        signal parsed(var table)
        path: /^[a-z]{2,3}(_[A-Z]{2})?$/.test(name) ? "/usr/share/osprey/i18n/" + name + ".json" : ""
        printErrors: false
        onLoaded: { try { parsed(JSON.parse(text())) } catch (e) { parsed({}) } }
    }
    Table { name: i18n.lang.includes("_") ? i18n.lang : ""; onParsed: t => i18n.region = t }
    Table { name: i18n.lang.split("_")[0]; onParsed: t => i18n.language = t }
}
