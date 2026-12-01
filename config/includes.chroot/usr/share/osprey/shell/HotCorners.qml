import QtQuick
import Quickshell
import Quickshell.Wayland

// Hot corners (System Settings > Desktop & Dock): a 2×2 px trigger in each corner that has an action.
Scope {
    id: hc
    required property ShellScreen screen

    readonly property var corners: [["tl", true, false, true, false], ["tr", true, false, false, true],
                                    ["bl", false, true, true, false], ["br", false, true, false, true]]
        .filter(c => (Theme.hotCorners[c[0]] ?? "") !== "")

    function run(action) {
        switch (action) {
        case "mission": Hypr.sh(Theme.ipc + "mission toggle"); break
        case "spotlight": Hypr.sh(Theme.ipc + "spotlight toggle"); break
        case "notifications": Notifs.toggleCenter(); break
        case "store": Quickshell.execDetached(["osprey-store"]); break
        case "lock": Session.lock(); break
        case "desktop": Hypr.lua("osprey.show_desktop()"); break
        }
    }

    Variants {
        model: hc.corners
        PanelWindow {
            id: corner
            required property var modelData
            screen: hc.screen
            anchors { top: modelData[1]; bottom: modelData[2]; left: modelData[3]; right: modelData[4] }
            implicitWidth: 2
            implicitHeight: 2
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "osprey-corner"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            // A short dwell, so flicking past a corner doesn't trigger it.
            Timer { id: dwell; interval: 120; onTriggered: hc.run(Theme.hotCorners[corner.modelData[0]] ?? "") }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onEntered: dwell.restart()
                onExited: dwell.stop()
            }
        }
    }
}
