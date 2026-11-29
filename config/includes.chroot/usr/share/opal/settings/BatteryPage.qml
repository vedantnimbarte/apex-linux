import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "ui"

// Battery: charge and health (UPower), energy mode (power-profiles-daemon) and the charge limit
// (charge_control_end_threshold, set by settings-root and re-applied at boot by opal-charge-limit.service).
Page {
    id: page
    title: I18n.tr("Battery")

    readonly property var bat: UPower.displayDevice
    readonly property var cell: UPower.devices.values.find(d => d.isLaptopBattery) ?? null   // a real battery, for health
    readonly property bool has: (bat?.isLaptopBattery ?? false) || cell !== null
    property string limit: ""        // current end threshold; "" when the battery has none

    Process {
        id: limitProbe
        running: true
        command: ["sh", "-c", "cat /sys/class/power_supply/BAT*/charge_control_end_threshold 2>/dev/null | head -1"]
        stdout: StdioCollector { onStreamFinished: page.limit = text.trim() }
    }
    Command { id: helper; onDone: limitProbe.running = true }

    function duration(s) {
        const m = Math.round(s / 60), h = Math.floor(m / 60)
        return h > 0 ? h + " h " + (m % 60) + " min" : m + " min"
    }
    readonly property string status: {
        if (!bat) return ""
        switch (bat.state) {
        case UPowerDeviceState.Charging: return "Charging" + (bat.timeToFull > 0 ? " · full in " + duration(bat.timeToFull) : "")
        case UPowerDeviceState.Discharging: return bat.timeToEmpty > 0 ? duration(bat.timeToEmpty) + " remaining" : "On battery"
        case UPowerDeviceState.FullyCharged: return "Fully charged"
        case UPowerDeviceState.PendingCharge: return "Plugged in, not charging"
        default: return ""
        }
    }
    readonly property real health: {
        const h = cell?.healthPercentage ?? 0
        return (cell?.healthSupported ?? false) && h > 0 ? (h > 1 ? h : h * 100) : 0
    }

    Caption { visible: !page.has; text: I18n.tr("This computer has no battery.") }

    Group {
        visible: page.has
        SRow {
            label: I18n.tr("Battery level ") + Math.round((page.bat?.percentage ?? 0) * 100) + "%"
            icon: page.bat?.iconName || "battery-good-symbolic"
            detail: page.status
        }
        SRow {
            visible: page.health > 0
            label: I18n.tr("Battery health")
            detail: page.health >= 80 ? "Normal · " + Math.round(page.health) + "% of its original capacity"
                                      : "Reduced · " + Math.round(page.health) + "% of its original capacity. It holds less charge than when new."
        }
        SRow {
            visible: page.limit !== ""
            label: I18n.tr("Limit charging to 80%")
            detail: I18n.tr("Keeping the battery from charging fully helps it last longer, if the computer is mostly plugged in.")
            Toggle { checked: Number(page.limit) < 100; enabled: !helper.running; onToggled: on => helper.root(["charge-limit", on ? "80" : "100"]) }
        }
    }
    Caption { visible: helper.error !== ""; text: helper.error; color: Theme.red }

    Header { text: I18n.tr("Energy Mode") }
    Group {
        SRow {
            label: I18n.tr("Energy mode")
            detail: PowerProfiles.profile === PowerProfile.PowerSaver ? "Saves energy: slower, quieter and longer on battery."
                  : PowerProfiles.profile === PowerProfile.Performance ? "Fastest, uses more energy." : "Balances speed and energy use."
            Segmented {
                options: [[PowerProfile.PowerSaver, "Low Power"], [PowerProfile.Balanced, "Automatic"]]
                         .concat(PowerProfiles.hasPerformanceProfile ? [[PowerProfile.Performance, "High Power"]] : [])
                value: PowerProfiles.profile
                onPicked: v => PowerProfiles.profile = v
            }
        }
    }
    Caption {
        visible: page.has
        text: "Plugged in, Opal switches Automatic to High Power by itself and back on battery (touch /etc/opal/no-performance-on-ac to stop this)."
    }
}
