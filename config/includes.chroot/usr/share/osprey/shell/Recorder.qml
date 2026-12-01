pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Screen recording state, reported by osprey-record over IPC: the menu bar shows a stop button,
// and Focus can silence banners while recording.
Singleton {
    id: root
    property bool active: false
    function stop() { Quickshell.execDetached(["osprey-record", "stop"]) }

    IpcHandler {
        target: "recorder"
        function started(): void { root.active = true }
        function stopped(): void { root.active = false }
    }
    // Recording that outlived a shell restart.
    Process {
        running: true
        command: ["sh", "-c", "p=$(cat \"${XDG_RUNTIME_DIR:-/tmp}/osprey-record.pid\" 2>/dev/null) && kill -0 \"$p\" 2>/dev/null && echo yes"]
        stdout: StdioCollector { onStreamFinished: root.active = text.trim() === "yes" }
    }
}
