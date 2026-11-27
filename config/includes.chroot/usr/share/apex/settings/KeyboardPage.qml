import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "ui"

Page {
    id: page
    title: "Keyboard"

    property string layout: ""
    property string variant: ""
    FileView {
        path: "/etc/default/keyboard"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            page.layout = (/XKBLAYOUT="([^"]*)"/.exec(text()) ?? [, "us"])[1]
            page.variant = (/XKBVARIANT="([^"]*)"/.exec(text()) ?? [, ""])[1]
        }
    }
    FileView { id: shortcuts; path: Theme.share + "/shortcuts.txt" }

    Group {
        SRow {
            label: "Key repeat rate"
            Text { anchors.verticalCenter: parent.verticalCenter; text: "Slow"; color: Theme.textDim; font { family: Theme.font; pixelSize: 11 } }
            SliderControl { from: 10; to: 80; stepSize: 5; value: Theme.prefs.repeatRate; onReleased: v => Theme.set("repeatRate", Math.round(v)) }
            Text { anchors.verticalCenter: parent.verticalCenter; text: "Fast"; color: Theme.textDim; font { family: Theme.font; pixelSize: 11 } }
        }
        SRow {
            label: "Delay until repeat"
            Text { anchors.verticalCenter: parent.verticalCenter; text: "Long"; color: Theme.textDim; font { family: Theme.font; pixelSize: 11 } }
            SliderControl { from: -800; to: -150; stepSize: 50; value: -Theme.prefs.repeatDelay; onReleased: v => Theme.set("repeatDelay", -Math.round(v)) }
            Text { anchors.verticalCenter: parent.verticalCenter; text: "Short"; color: Theme.textDim; font { family: Theme.font; pixelSize: 11 } }
        }
        SRow {
            label: "⌘ Command key"
            detail: "Alt sits next to the space bar, where ⌘ is on a Mac keyboard."
            Segmented {
                options: [["super", "Windows key"], ["alt", "Alt key"]]
                value: Theme.prefs.cmdKey
                onPicked: v => Theme.set("cmdKey", v)
            }
        }
    }

    Header { text: "Input Source" }
    Group {
        SRow {
            label: "Layout"
            detail: "XKB layout and variant, e.g. us, gb, de, fr · dvorak, colemak. Applies to the login screen too."
            Field { id: lay; implicitWidth: 70; text: page.layout }
            Field { id: vari; implicitWidth: 100; text: page.variant; placeholder: "variant" }
            Button {
                text: "Apply"
                enabled: lay.text.trim() !== page.layout || vari.text.trim() !== page.variant
                onClicked: Quickshell.execDetached(["apex-settings", "keyboard", lay.text.trim(), vari.text.trim()])
            }
        }
    }

    Header { text: "Keyboard Shortcuts" }
    Group {
        Text {
            Layout.fillWidth: true
            Layout.margins: 14
            text: shortcuts.text()
            color: Theme.text
            wrapMode: Text.Wrap
            font { family: "JetBrains Mono"; pixelSize: 11 }
        }
    }
}
