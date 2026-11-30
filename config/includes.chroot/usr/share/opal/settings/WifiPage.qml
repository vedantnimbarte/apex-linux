import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking
import "ui"

Page {
    id: page
    title: I18n.tr("Wi-Fi")

    readonly property var dev: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var networks: (dev?.networks.values ?? []).slice().sort((a, b) => b.signalStrength - a.signalStrength)
    readonly property var current: networks.find(n => n.connected) ?? null
    property var asking: null

    Component.onCompleted: if (dev) dev.scannerEnabled = true
    Component.onDestruction: if (dev) dev.scannerEnabled = false

    function bars(s) { return s > 0.75 ? "excellent" : s > 0.5 ? "good" : s > 0.25 ? "ok" : "weak" }

    Caption { visible: page.dev === null; text: I18n.tr("No Wi-Fi hardware found. Wired connections work automatically.") }

    Group {
        visible: page.dev !== null
        SRow {
            label: I18n.tr("Wi-Fi")
            icon: "network-wireless-symbolic"
            detail: !Networking.wifiEnabled ? "Off" : page.current ? "Connected to " + page.current.name : "Not connected"
            Toggle { checked: Networking.wifiEnabled; onToggled: on => Networking.wifiEnabled = on }
        }
    }

    Header { visible: Networking.wifiEnabled && page.dev !== null; text: I18n.tr("Networks") }
    Group {
        visible: Networking.wifiEnabled && page.dev !== null
        Repeater {
            model: page.networks
            delegate: ColumnLayout {
                id: net
                required property var modelData
                Layout.fillWidth: true
                spacing: 0
                SRow {
                    label: net.modelData.name
                    detail: net.modelData.connected ? "Connected" : net.modelData.known ? "Saved" : ""
                    icon: "network-wireless-signal-" + page.bars(net.modelData.signalStrength) + "-symbolic"
                    Text {
                        visible: net.modelData.security !== WifiSecurityType.Open
                        anchors.verticalCenter: parent.verticalCenter
                        text: "🔒"; font.pixelSize: Theme.t(11)
                    }
                    Button {
                        visible: net.modelData.known && !net.modelData.connected
                        text: I18n.tr("Forget")
                        onClicked: net.modelData.forget()
                    }
                    Button {
                        text: net.modelData.connected ? "Disconnect" : "Connect"
                        onClicked: {
                            const n = net.modelData
                            if (n.connected) n.disconnect()
                            else if (n.known || n.security === WifiSecurityType.Open) n.connect()
                            else page.asking = n
                        }
                    }
                }
                RowLayout {
                    visible: page.asking === net.modelData
                    Layout.fillWidth: true
                    Layout.margins: 10
                    Layout.leftMargin: 42
                    spacing: 8
                    Field {
                        id: psk
                        Layout.fillWidth: true
                        placeholder: I18n.tr("Password for ") + net.modelData.name
                        echoMode: TextInput.Password
                        onAccepted: t => { net.modelData.connectWithPsk(t); text = ""; page.asking = null }
                    }
                    Button { text: I18n.tr("Cancel"); onClicked: page.asking = null }
                    Button { text: I18n.tr("Join"); primary: true; onClicked: psk.accepted(psk.text) }
                }
            }
        }
        SRow { visible: page.networks.length === 0; label: I18n.tr("Looking for networks…") }
    }
}
