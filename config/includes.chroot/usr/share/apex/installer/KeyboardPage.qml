import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Step 2: keyboard layout, applied live so the test field shows what you'll get.
ColumnLayout {
    id: page
    readonly property string title: I18n.tr("Keyboard")
    readonly property string subtitle: I18n.tr("Choose your keyboard layout, then type below to check it.")
    readonly property bool ready: Plan.layout !== ""

    property var layouts: []          // [[code, name]]
    property string filter: ""

    spacing: 10

    function apply(code) {
        Quickshell.execDetached(["hyprctl", "eval", `hl.config({ input = { kb_layout = "${code}" } })`])
    }

    // All layouts known to X keyboard config ("! layout" section of evdev.lst).
    FileView {
        path: "/usr/share/X11/xkb/rules/evdev.lst"
        onLoaded: {
            const out = []
            let inLayouts = false
            for (const line of text().split("\n")) {
                if (line.startsWith("!")) { inLayouts = line.trim() === "! layout"; continue }
                const m = inLayouts && /^\s+(\S+)\s+(.+)$/.exec(line)
                if (m && m[1] !== "custom") out.push([m[1], m[2].trim()])
            }
            // Alphabetical, with the current choice pinned on top.
            page.layouts = out.sort((a, b) => (b[0] === Plan.layout) - (a[0] === Plan.layout) || a[1].localeCompare(b[1]))
        }
    }

    Field {
        Layout.fillWidth: true
        placeholder: I18n.tr("Search layouts")
        onTextChanged: page.filter = text.toLowerCase()
    }

    ListView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 4
        model: page.layouts.filter(l => !page.filter || l[1].toLowerCase().includes(page.filter) || l[0] === page.filter)
        delegate: Choice {
            required property var modelData
            width: ListView.view.width
            implicitHeight: 40
            title: modelData[1]
            note: modelData[0]
            selected: Plan.layout === modelData[0]
            onClicked: { Plan.layout = modelData[0]; Plan.layoutName = modelData[1]; page.apply(modelData[0]) }
        }
    }

    Field {
        Layout.fillWidth: true
        placeholder: I18n.tr("Type here to test your keyboard")
    }
}
