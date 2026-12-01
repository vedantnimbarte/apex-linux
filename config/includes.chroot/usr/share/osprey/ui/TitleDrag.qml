import QtQuick
import Quickshell

// Title bar behaviour for Osprey's own windows, which draw no title bar: dragging the top strip
// moves the window and double-clicking it maximizes, as on macOS. Under controls (window buttons,
// search field) put it first so they keep their clicks; over a scrolling Page, which would take
// every click, put it on top (z: 1) and keep it to that pane.
MouseArea {
    id: strip
    anchors { left: parent.left; right: parent.right; top: parent.top }
    height: 52

    // Two presses within 400 ms, timed here: Qt didn't report doubleClicked for these clicks
    // in the Hyper-V-like test VM, while single clicks and drags arrived fine.
    property real lastPress: 0
    onPressed: {
        const now = Date.now()
        if (now - lastPress < 400) {
            lastPress = 0
            Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })'])
        } else {
            lastPress = now
        }
    }

    DragHandler {
        target: null
        onActiveChanged: if (active) strip.Window.window.startSystemMove()
    }
}
