pragma Singleton
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// "About This Computer": logo, OS version and hardware summary.
Singleton {
    id: root
    property var info: []

    function show() { probe.running = true; win.visible = true }

    Process {
        id: probe
        command: ["sh", "-c", [
            ". /etc/os-release; echo \"$PRETTY_NAME\"",
            "uname -r",
            "grep -m1 'model name' /proc/cpuinfo | cut -d: -f2- | sed 's/^ *//'",
            "awk '/MemTotal/ { printf \"%.0f GB\", $2 / 1048576 }' /proc/meminfo; echo",
            "lspci 2>/dev/null | grep -E 'VGA|3D|Display' | sed 's/^[^:]*: [^:]*: //' | head -2 | paste -sd ';'",
        ].join("; ")]
        stdout: StdioCollector { onStreamFinished: root.info = text.trim().split("\n") }
    }

    FloatingWindow {
        id: win
        visible: false
        title: I18n.tr("About This Computer")
        implicitWidth: 340
        implicitHeight: col.implicitHeight + 48
        color: "#1f1f21"

        // No title bar: drag anywhere on this small panel to move it.
        DragHandler { target: null; onActiveChanged: if (active) parent.Window.window.startSystemMove() }

        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 24 }
            spacing: 6
            Image {
                Layout.alignment: Qt.AlignHCenter
                source: Theme.shareUrl + "/branding/logo.svg"
                sourceSize: Qt.size(96, 96)
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 8
                text: I18n.tr("Osprey")
                color: Theme.text
                font { family: Theme.font; pixelSize: Theme.t(26); weight: Font.Bold }
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: root.info[0] ?? ""
                color: Theme.textDim
                font { family: Theme.font; pixelSize: Theme.t(12) }
            }
            GridLayout {
                Layout.topMargin: 14
                Layout.fillWidth: true
                columns: 2
                columnSpacing: 12
                rowSpacing: 4
                // Label/value pairs flattened into one list: even = label, odd = value.
                Repeater {
                    model: ["Processor", root.info[2], "Memory", root.info[3], "Graphics", (root.info[4] ?? "").replace(/;/g, "\n"), "Kernel", root.info[1]]
                    delegate: Text {
                        required property var modelData
                        required property int index
                        readonly property bool isLabel: index % 2 === 0
                        Layout.alignment: isLabel ? (Qt.AlignRight | Qt.AlignTop) : Qt.AlignLeft
                        Layout.fillWidth: !isLabel
                        text: modelData ?? ""
                        wrapMode: Text.Wrap
                        color: isLabel ? Theme.text : Theme.textDim
                        font { family: Theme.font; pixelSize: Theme.t(12); weight: isLabel ? Font.DemiBold : Font.Normal }
                    }
                }
            }
        }
    }
}
