import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "ui"

Page {
    id: page
    title: I18n.tr("About")
    property var info: []

    Process {
        running: true
        command: ["sh", "-c", [
            ". /etc/os-release; echo \"$PRETTY_NAME\"",
            "uname -r",
            "grep -m1 'model name' /proc/cpuinfo | cut -d: -f2- | sed 's/^ *//'",
            "awk '/MemTotal/ { printf \"%.0f GB\", $2 / 1048576 }' /proc/meminfo; echo",
            "lspci 2>/dev/null | grep -E 'VGA|3D|Display' | sed 's/^[^:]*: [^:]*: //' | head -2 | paste -sd ';'",
            "df -B1 --output=size,avail / | tail -1",
            "hostname",
        ].join("; ")]
        stdout: StdioCollector { onStreamFinished: page.info = text.trim().split("\n") }
    }
    readonly property var disk: (info[5] ?? "0 0").trim().split(/\s+/).map(Number)
    function gb(b) { return (b / 1e9).toFixed(b >= 1e11 ? 0 : 1) + " GB" }

    Image {
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: 10
        source: Theme.shareUrl + "/branding/logo.svg"
        sourceSize: Qt.size(84, 84)
    }
    Text {
        Layout.alignment: Qt.AlignHCenter
        text: I18n.tr("Osprey")
        color: Theme.text
        font { family: Theme.font; pixelSize: Theme.t(24); weight: Font.Bold }
    }
    Text {
        Layout.alignment: Qt.AlignHCenter
        Layout.bottomMargin: 10
        text: page.info[0] ?? ""
        color: Theme.textDim
        font { family: Theme.font; pixelSize: Theme.t(12) }
    }

    Group {
        SRow { label: I18n.tr("Name"); Text { text: page.info[6] ?? ""; color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.t(12) } } }
        SRow { label: I18n.tr("Processor"); Text { text: page.info[2] ?? ""; color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.t(12) } } }
        SRow { label: I18n.tr("Memory"); Text { text: page.info[3] ?? ""; color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.t(12) } } }
        SRow { label: I18n.tr("Graphics"); Text { text: (page.info[4] ?? "").replace(/;/g, "\n"); horizontalAlignment: Text.AlignRight; color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.t(12) } } }
        SRow { label: I18n.tr("Kernel"); Text { text: page.info[1] ?? ""; color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.t(12) } } }
    }

    Header { text: I18n.tr("Storage") }
    Group {
        SRow {
            label: I18n.tr("Startup disk")
            detail: page.gb(page.disk[1] || 0) + " available of " + page.gb(page.disk[0] || 0)
            Rectangle {
                width: 220; height: 8; radius: 4
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.track
                Rectangle {
                    width: parent.width * (page.disk[0] ? 1 - page.disk[1] / page.disk[0] : 0)
                    height: parent.height; radius: 4
                    color: Theme.accent
                }
            }
        }
    }
}
