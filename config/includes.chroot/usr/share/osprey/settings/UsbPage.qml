import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "ui"

// USB Devices (USBGuard: Secure edition, or policy "usb": "block-new"). Devices plugged in at the first start
// are allowed; anything new is blocked until an administrator allows it here (permanently: settings-root
// usb-allow). Listing needs no password: administrators may read USBGuard's device list (osprey-policy apply).
Page {
    id: page
    title: I18n.tr("USB Devices")

    property var devices: []       // [{ id, allowed, usbId, name }]
    Process {
        id: probe
        running: true
        command: ["usbguard", "list-devices"]
        stdout: StdioCollector {
            onStreamFinished: page.devices = text.split("\n").map(l => /^(\d+): (allow|block|reject) id (\S+).*? name "([^"]*)"/.exec(l))
                .filter(m => m).map(m => ({ id: m[1], allowed: m[2] === "allow", usbId: m[3], name: m[4] || m[3] }))
                .sort((a, b) => a.allowed - b.allowed)
        }
    }
    Timer { interval: 3000; running: true; repeat: true; onTriggered: probe.running = true }
    Command { id: helper; onDone: probe.running = true }

    Caption { text: I18n.tr("Only USB devices allowed here work on this computer: a stick or a gadget someone plugs in stays blocked until an administrator allows it. Devices plugged in when Osprey was first started are allowed.") }
    Group {
        Repeater {
            model: page.devices
            delegate: SRow {
                required property var modelData
                label: modelData.name
                icon: modelData.allowed ? "emblem-ok-symbolic" : "action-unavailable-symbolic"
                detail: (modelData.allowed ? I18n.tr("Allowed") : I18n.tr("Blocked")) + " · " + modelData.usbId
                Button {
                    text: modelData.allowed ? I18n.tr("Block") : I18n.tr("Allow…")
                    primary: !modelData.allowed
                    destructive: modelData.allowed
                    enabled: !helper.running
                    onClicked: helper.root([modelData.allowed ? "usb-block" : "usb-allow", modelData.id])
                }
            }
        }
    }
    Caption { visible: page.devices.length === 0; text: I18n.tr("USB device control is off on this computer.") }
    Caption { visible: helper.error !== ""; text: helper.error; color: Theme.red }
}
