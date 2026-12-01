import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "ui"

// Phone link with KDE Connect (Android, and iOS with limits): notifications, clipboard,
// files, find my phone. LocalSend: AirDrop-style sharing with any device on the network.
Page {
    id: page
    title: I18n.tr("Phone")

    property bool hasConnect: false
    property bool hasLocalSend: false
    property var devices: []      // [{ id, name, paired, reachable }]

    Process {
        id: probe
        running: true
        command: ["sh", "-c", "command -v kdeconnect-cli >/dev/null && echo KC; flatpak info org.localsend.localsend_app >/dev/null 2>&1 && echo LS; " +
                              "command -v kdeconnect-cli >/dev/null && kdeconnect-cli -l --id-name-only 2>/dev/null | sed 's/^/D /'; " +
                              "command -v kdeconnect-cli >/dev/null && kdeconnect-cli -a --id-only 2>/dev/null | sed 's/^/R /'; " +
                              "command -v kdeconnect-cli >/dev/null && kdeconnect-cli -l --paired --id-only 2>/dev/null | sed 's/^/P /'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n")
                page.hasConnect = lines.includes("KC")
                page.hasLocalSend = lines.includes("LS")
                const reach = new Set(lines.filter(l => l.startsWith("R ")).map(l => l.slice(2)))
                const paired = new Set(lines.filter(l => l.startsWith("P ")).map(l => l.slice(2)))
                page.devices = lines.filter(l => l.startsWith("D ")).map(l => {
                    const [id, ...name] = l.slice(2).split(" ")
                    return { id: id, name: name.join(" "), paired: paired.has(id), reachable: reach.has(id) }
                })
            }
        }
    }
    Timer { interval: 4000; running: true; repeat: true; onTriggered: probe.running = true }
    function kc(args) { Quickshell.execDetached(["kdeconnect-cli"].concat(args)); probe.running = true }

    Group {
        SRow {
            visible: !page.hasConnect
            label: I18n.tr("Phone Link")
            icon: "phone-symbolic"
            detail: I18n.tr("See your phone's notifications here, share the clipboard and files, ring a lost phone. Install KDE Connect on the phone too.")
            Button { text: I18n.tr("Install"); primary: true; onClicked: Quickshell.execDetached(["osprey-get", "install", "phone"]) }
        }
        Repeater {
            model: page.hasConnect ? page.devices : []
            delegate: SRow {
                required property var modelData
                label: modelData.name
                icon: "phone-symbolic"
                detail: modelData.paired ? (modelData.reachable ? "Connected" : "Paired · not nearby") : "Available to pair"
                Button { visible: modelData.paired && modelData.reachable; text: I18n.tr("Ring"); onClicked: page.kc(["-d", modelData.id, "--ring"]) }
                Button { visible: modelData.paired && modelData.reachable; text: I18n.tr("Send Clipboard"); onClicked: page.kc(["-d", modelData.id, "--send-clipboard"]) }
                Button { visible: !modelData.paired; text: I18n.tr("Pair"); primary: true; onClicked: page.kc(["-d", modelData.id, "--pair"]) }
                Button { visible: modelData.paired; text: I18n.tr("Unpair"); destructive: true; onClicked: page.kc(["-d", modelData.id, "--unpair"]) }
            }
        }
        SRow {
            visible: page.hasConnect && page.devices.length === 0
            label: I18n.tr("Looking for phones…")
            detail: I18n.tr("Open KDE Connect on your phone, on the same Wi-Fi network.")
        }
        SRow {
            visible: page.hasConnect
            label: I18n.tr("More options")
            Button { text: I18n.tr("Open KDE Connect"); onClicked: Quickshell.execDetached(["kdeconnect-app"]) }
        }
    }

    Header { text: I18n.tr("Share Nearby") }
    Group {
        SRow {
            label: I18n.tr("LocalSend")
            icon: "network-transmit-receive-symbolic"
            detail: I18n.tr("Send files to and from phones and computers on the same network. Free apps for iPhone, Android, Mac and Windows.")
            Button {
                text: page.hasLocalSend ? "Open" : "Install"
                primary: !page.hasLocalSend
                onClicked: Quickshell.execDetached(page.hasLocalSend ? ["flatpak", "run", "org.localsend.localsend_app"] : ["osprey-get", "install", "localsend"])
            }
        }
    }
}
