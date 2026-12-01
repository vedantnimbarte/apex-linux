import QtQuick
import QtQuick.Layouts

// Step 1: language. Sets the installed system's language, and the installer's own where a translation exists.
ColumnLayout {
    readonly property string title: I18n.tr("Welcome to Osprey")
    readonly property string subtitle: I18n.tr("Choose your language. You can try Osprey first without changing anything on this computer.")
    readonly property bool ready: true

    readonly property var languages: [
        ["English (US)", "en_US.UTF-8"], ["English (UK)", "en_GB.UTF-8"], ["English (India)", "en_IN.UTF-8"],
        ["Deutsch", "de_DE.UTF-8"], ["Español", "es_ES.UTF-8"], ["Français", "fr_FR.UTF-8"],
        ["Italiano", "it_IT.UTF-8"], ["Nederlands", "nl_NL.UTF-8"], ["Polski", "pl_PL.UTF-8"],
        ["Português (Brasil)", "pt_BR.UTF-8"], ["Русский", "ru_RU.UTF-8"], ["Türkçe", "tr_TR.UTF-8"],
        ["हिन्दी", "hi_IN.UTF-8"], ["日本語", "ja_JP.UTF-8"], ["한국어", "ko_KR.UTF-8"], ["中文 (简体)", "zh_CN.UTF-8"],
    ]

    spacing: 6

    ListView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 4
        model: parent.languages
        delegate: Choice {
            required property var modelData
            width: ListView.view.width
            implicitHeight: 40
            title: modelData[0]
            selected: Plan.locale === modelData[1]
            onClicked: { Plan.language = modelData[0]; Plan.locale = modelData[1]; I18n.lang = modelData[1].split(".")[0] }
        }
    }
}
