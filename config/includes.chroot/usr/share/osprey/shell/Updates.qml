pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Software updates waiting (apt lists are refreshed daily by osprey-update-check.timer), shown in the
// Osprey menu; one notification when updates appear. Also says so when Osprey was started from a snapshot.
Singleton {
    id: root
    property int count: 0
    property bool staged: false
    property bool told: false

    Timer { interval: 3 * 3600 * 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: probe.running = true }
    Process {
        id: probe
        command: ["sh", "-c", "apt list --upgradable 2>/dev/null | grep -c /; test -f /var/lib/osprey/atomic-staged && echo staged"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n")
                root.count = parseInt(lines[0]) || 0
                root.staged = lines.includes("staged")
                if (root.count > 0 && !root.told) {
                    root.told = true
                    Quickshell.execDetached(["sh", "-c", 'a=$(notify-send -a "Software Update" -i system-software-update -A open="Show" "Updates available" "' + root.count + ' updates are ready to install.") && [ "$a" = open ] && osprey-settings update'])
                }
            }
        }
    }

    // Booted a snapshot from the GRUB menu (see /etc/initramfs-tools/scripts/local-bottom/osprey-overlay).
    Process {
        running: true
        command: ["sh", "-c", "cat /run/osprey-snapshot-boot 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: if (text.trim()) Quickshell.execDetached(["sh", "-c",
                'a=$(notify-send -u critical -a Snapshots -i drive-harddisk -A open="Open Snapshots" "Running from snapshot ' + text.trim() +
                '" "System changes are lost when you restart. If this snapshot works, restore it in System Settings.") && [ "$a" = open ] && osprey-settings snapshots'])
        }
    }
}
