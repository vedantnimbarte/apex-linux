import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import "ui"

Page {
    id: page
    title: I18n.tr("Bluetooth")

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: (adapter?.devices.values ?? []).filter(d => d.name)
    readonly property var mine: devices.filter(d => d.paired || d.connected)
    readonly property var nearby: devices.filter(d => !d.paired && !d.connected)

    // Look for new devices while this page is open, like macOS.
    Component.onCompleted: if (adapter?.enabled) adapter.discovering = true
    Component.onDestruction: if (adapter) adapter.discovering = false

    Caption { visible: page.adapter === null; text: I18n.tr("No Bluetooth hardware found.") }

    Group {
        visible: page.adapter !== null
        SRow {
            label: I18n.tr("Bluetooth")
            icon: "bluetooth-active-symbolic"
            detail: page.adapter?.enabled ? "This computer is visible as “" + (page.adapter?.name ?? "") + "” while this page is open." : "Off"
            Toggle {
                checked: page.adapter?.enabled ?? false
                onToggled: on => { page.adapter.enabled = on; if (on) page.adapter.discovering = true }
            }
        }
    }

    Header { visible: page.mine.length > 0; text: I18n.tr("My Devices") }
    Group {
        visible: page.mine.length > 0
        Repeater {
            model: page.mine
            delegate: SRow {
                required property var modelData
                label: modelData.name
                icon: (modelData.icon || "bluetooth") + "-symbolic"
                detail: (modelData.connected ? "Connected" : "Not connected") + (modelData.batteryAvailable ? " · Battery " + Math.round(modelData.battery * 100) + "%" : "")
                Button { text: I18n.tr("Forget"); destructive: true; onClicked: modelData.forget() }
                Button { text: modelData.connected ? "Disconnect" : "Connect"; onClicked: modelData.connected ? modelData.disconnect() : modelData.connect() }
            }
        }
    }

    Header { visible: page.adapter?.enabled ?? false; text: I18n.tr("Nearby Devices") }
    Group {
        visible: page.adapter?.enabled ?? false
        Repeater {
            model: page.nearby
            delegate: SRow {
                required property var modelData
                label: modelData.name
                icon: (modelData.icon || "bluetooth") + "-symbolic"
                detail: modelData.pairing ? "Pairing… confirm on the device if it asks." : ""
                Button {
                    text: modelData.pairing ? "Cancel" : "Connect"
                    primary: !modelData.pairing
                    onClicked: {
                        if (modelData.pairing) { modelData.cancelPair(); return }
                        modelData.trusted = true
                        modelData.pair()
                    }
                }
            }
        }
        SRow { visible: page.nearby.length === 0; label: I18n.tr("Searching…") }
    }
}
