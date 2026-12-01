pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Talks to /usr/lib/osprey/install-engine (as root via the live user's sudo).
Singleton {
    id: root

    property var disks: []
    property bool uefi: true
    property bool probing: false
    property string probeError: ""

    property bool running: false
    property real progress: 0
    property string message: ""
    property string error: ""
    property string warning: ""       // something optional didn't work (the TPM PIN); the install went on
    property bool done: false

    readonly property var engine: ["sudo", "-n", "/usr/lib/osprey/install-engine"]

    function probe() {
        probing = true
        probeError = ""
        prober.running = true
    }

    function install(plan) {
        error = ""
        warning = ""
        done = false
        progress = 0
        message = "Starting…"
        running = true
        pendingPlan = JSON.stringify(plan) + "\n"
        installer.running = true
    }
    property string pendingPlan: ""

    Process {
        id: prober
        command: root.engine.concat(["probe"])
        stdout: StdioCollector {
            onStreamFinished: {
                root.probing = false
                try {
                    const r = JSON.parse(text)
                    root.disks = r.disks
                    root.uefi = r.uefi
                } catch (e) {
                    root.probeError = "Couldn't read the disks in this computer."
                }
            }
        }
    }

    Process {
        id: installer
        command: root.engine.concat(["install"])
        stdinEnabled: true
        // Send the plan (it may contain passwords) only once the engine is running; never logged.
        onStarted: { write(root.pendingPlan); root.pendingPlan = "" }
        stdout: SplitParser {
            onRead: line => {
                let r
                try { r = JSON.parse(line) } catch (e) { return }
                if (r.progress !== undefined) root.progress = r.progress
                if (r.message) root.message = r.message
                if (r.error) root.error = r.error
                if (r.warning) root.warning = r.warning
                if (r.done) root.done = true
            }
        }
        onExited: code => {
            root.running = false
            if (code !== 0 && !root.error) root.error = "The installation stopped unexpectedly (code " + code + ")."
        }
    }
}
