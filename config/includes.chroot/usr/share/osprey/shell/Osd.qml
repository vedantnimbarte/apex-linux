import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Services.Pipewire

// Volume / brightness / tiling HUD (top right, under the menu bar).
PanelWindow {
    id: osd

    visible: false
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    anchors { top: true; right: true }
    margins { top: 8; right: 8 }
    implicitWidth: 260
    implicitHeight: 54
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "osprey-osd"
    mask: Region {}           // never takes clicks

    property string icon
    property string label
    property real value: -1   // -1 = no bar

    function show(i, l, v) { icon = i; label = l; value = v; visible = true; hide.interval = 1500; hide.restart() }

    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [osd.sink] }

    // Ignore the burst of changes while PipeWire starts up.
    Timer { id: settle; interval: 3000; running: true }
    Timer { id: hide; interval: 1500; onTriggered: osd.visible = false }

    Connections {
        target: osd.sink?.audio ?? null
        function onVolumeChanged() { osd.showVolume() }
        function onMutedChanged() { osd.showVolume() }
    }
    function showVolume() {
        if (settle.running || !sink?.audio) return
        const v = sink.audio.muted ? 0 : sink.audio.volume
        show(v === 0 ? "audio-volume-muted-symbolic" : v < 0.5 ? "audio-volume-low-symbolic" : "audio-volume-high-symbolic", "Sound", v)
    }

    Process {
        id: bright
        command: ["brightnessctl", "-m"]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split(",")
                if (f.length >= 4) osd.show("display-brightness-symbolic", "Display", parseInt(f[3]) / 100)
            }
        }
    }

    IpcHandler {
        target: "osd"
        function brightness(): void { bright.running = true }
        function tiling(state: string): void {
            Hypr.setTiled(state === "on")
            osd.show("view-grid-symbolic", state === "on" ? "Tiling" : "Floating Windows", -1)
        }
        // A status line (dictation, installs). seconds = 0: stays until the next message.
        function message(icon: string, label: string, seconds: int): void {
            osd.show(icon, label, -1)
            if (seconds === 0) hide.stop()
            else { hide.interval = seconds * 1000; hide.restart() }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.r(14)
        color: Theme.panel
        border.color: Theme.stroke
        GlassEdge {}
        RowLayout {
            anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
            spacing: 10
            SymIcon { implicitSize: 20; source: Quickshell.iconPath(osd.icon, true) }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 5
                Text { text: osd.label; color: Theme.text; font { family: Theme.font; pixelSize: Theme.t(12); weight: Font.DemiBold } }
                Rectangle {
                    visible: osd.value >= 0
                    Layout.fillWidth: true
                    implicitHeight: 5
                    radius: 3
                    color: Theme.hover
                    Rectangle { width: parent.width * Math.min(1, Math.max(0, osd.value)); height: parent.height; radius: 3; color: Theme.text }
                }
            }
        }
    }
}
