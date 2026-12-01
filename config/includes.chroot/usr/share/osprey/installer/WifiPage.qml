import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking

// Step 3: network (optional). Wired connections are used automatically.
ColumnLayout {
    id: page
    readonly property string title: I18n.tr("Connect to the internet")
    readonly property string subtitle: online
        ? "You're connected. Osprey will be ready to update right after installing."
        : "Optional. Connecting lets Osprey set up drivers and updates on first start."
    readonly property bool ready: true

    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wired: Networking.devices.values.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property bool online: wired !== null || (wifi?.networks.values.some(n => n.connected) ?? false)
    property var askPsk: null

    spacing: 8
    Component.onCompleted: if (wifi) wifi.scannerEnabled = true

    Choice {
        Layout.fillWidth: true
        visible: page.wired !== null
        icon: "network-wired"
        title: I18n.tr("Wired connection")
        detail: I18n.tr("Connected")
        selected: true
    }

    Text {
        visible: page.wifi === null && page.wired === null
        text: I18n.tr("No network hardware found. You can continue without a connection.")
        color: Style.dim
        font { family: Style.font; pixelSize: 13 }
    }

    ListView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: page.wifi !== null
        clip: true
        spacing: 4
        model: (page.wifi?.networks.values ?? []).slice().sort((a, b) => b.signalStrength - a.signalStrength)
        delegate: ColumnLayout {
            id: row
            required property var modelData
            width: ListView.view.width
            spacing: 4
            Choice {
                Layout.fillWidth: true
                implicitHeight: 44
                icon: "network-wireless-signal-" + (row.modelData.signalStrength > 0.66 ? "excellent" : row.modelData.signalStrength > 0.33 ? "good" : "weak")
                title: row.modelData.name
                detail: row.modelData.connected ? "Connected" : row.modelData.stateChanging ? "Connecting…" : ""
                note: row.modelData.security === WifiSecurityType.Open ? "Open" : "Secured"
                selected: row.modelData.connected
                onClicked: {
                    const n = row.modelData
                    if (n.connected) return
                    if (n.known || n.security === WifiSecurityType.Open) n.connect()
                    else { page.askPsk = n; psk.focusField() }
                }
            }
            RowLayout {
                visible: page.askPsk === row.modelData
                Layout.fillWidth: true
                Field {
                    id: psk
                    Layout.fillWidth: true
                    password: true
                    placeholder: I18n.tr("Wi-Fi password")
                    onAccepted: join.clicked()
                }
                Btn {
                    id: join
                    text: I18n.tr("Join")
                    kind: "primary"
                    onClicked: { row.modelData.connectWithPsk(psk.text); psk.text = ""; page.askPsk = null }
                }
            }
        }
    }
}
