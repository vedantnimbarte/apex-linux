pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "logic.js" as Logic

// Night Shift: warmer screen colours on a schedule (settings.json "nightShift"), via hyprsunset.
// Stopping hyprsunset hands the screen's normal colours back to Hyprland.
Singleton {
    id: root

    readonly property var cfg: Theme.nightShift
    readonly property int temp: Math.max(1500, Math.min(6500, cfg.temp ?? 4000))
    readonly property bool active: cfg.enabled === true &&
        ((cfg.mode ?? "schedule") === "always" || Logic.inSchedule(clock.hours * 60 + clock.minutes, cfg.from ?? "21:00", cfg.to ?? "07:00"))

    function toggle() { Theme.setIn("nightShift", "enabled", !(cfg.enabled === true)) }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Process {
        id: sunset
        command: ["hyprsunset", "-t", String(root.temp)]
        running: root.active
    }
    // A new temperature needs a restart of hyprsunset.
    onTempChanged: if (sunset.running) { sunset.running = false; Qt.callLater(() => sunset.running = root.active) }
}
