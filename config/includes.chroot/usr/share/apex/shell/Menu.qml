import QtQuick
import Quickshell
import Quickshell.Wayland

// macOS-style dropdown menu (menu bar titles, dock icons).
// Items: { text, hint, action, enabled, checked } or { sep: true }.
//
// Drawn inside a transparent full-screen layer rather than an xdg popup: a popup opened by a
// click takes an implicit grab, and Hyprland then stops sending pointer motion to the bar, which
// breaks hover-switching between menu titles. The layer starts `passTop` px down so the bar stays
// live; a click anywhere else closes the menu (like macOS), and Escape closes it.
PanelWindow {
    id: menu

    property var items: []
    property Item source: null
    property bool upward: false        // open above the source (dock)
    property int passTop: 0            // leave this strip at the top (the menu bar) uncovered
    property real ownerOffsetY: 0      // y of the owner window (bar/dock) on screen
    property var pending: null

    signal dismissed()

    function open(src, list) {
        items = list
        source = src
        const p = src.mapToItem(null, 0, 0)
        srcX = p.x; srcY = p.y; srcH = src.height
        visible = true
    }
    function close() { visible = false }

    // Bindings, not values set in open(): the new items (box size) and this layer's height
    // (ownerOffsetY) are only known after open() returns.
    property real srcX: 0
    property real srcY: 0
    property real srcH: 0
    readonly property real boxX: Math.max(4, Math.min(srcX, (screen?.width ?? 1920) - box.width - 4))
    readonly property real boxY: upward ? srcY + ownerOffsetY - passTop - box.height - 8
                                        : srcY + ownerOffsetY + srcH - passTop + 2

    visible: false
    anchors { top: true; bottom: true; left: true; right: true }
    margins.top: passTop
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "apex-panel"
    // OnDemand, not Exclusive: Hyprland sends *all* pointer input to an exclusive-keyboard layer,
    // even over the bar, which would stop hover-switching between menu titles.
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    onVisibleChanged: {
        if (visible) Qt.callLater(() => box.forceActiveFocus())
        else dismissed()
    }

    // Run the action after the menu is gone, so app shortcuts reach the focused window.
    Timer {
        id: runLater
        interval: 90
        onTriggered: { const f = menu.pending; menu.pending = null; if (f) f() }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: menu.visible = false
    }

    Rectangle {
        id: box
        x: menu.boxX
        y: menu.boxY
        width: Math.max(230, list.implicitWidth + 10)
        height: list.implicitHeight + 10
        radius: Theme.r(10)
        color: Theme.panel
        border.color: Theme.stroke
        GlassEdge {}
        Keys.onEscapePressed: menu.visible = false

        MouseArea { anchors.fill: parent }    // clicks between rows don't close the menu

        Column {
            id: list
            x: 5; y: 5
            width: box.width - 10

            Repeater {
                model: menu.items
                delegate: Item {
                    id: row
                    required property var modelData
                    readonly property bool sep: modelData.sep === true
                    readonly property bool on: !sep && modelData.enabled !== false
                    width: list.width
                    implicitWidth: label.implicitWidth + hint.implicitWidth + 64
                    height: sep ? 11 : 24

                    Rectangle {
                        visible: row.sep
                        anchors.centerIn: parent
                        width: parent.width - 18
                        height: 1
                        color: Theme.stroke
                    }
                    Rectangle {
                        anchors.fill: parent
                        visible: !row.sep
                        radius: Theme.r(5)
                        color: mouse.containsMouse && row.on ? Theme.accent : "transparent"
                    }
                    Text {
                        visible: row.modelData.checked === true
                        x: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: "✓"
                        color: Theme.text
                        font { family: Theme.font; pixelSize: 12 }
                    }
                    Text {
                        id: label
                        visible: !row.sep
                        x: 22
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.text ?? ""
                        color: Theme.text
                        opacity: row.on ? 1 : 0.35
                        font { family: Theme.font; pixelSize: Theme.fontSize }
                    }
                    Text {
                        id: hint
                        visible: !row.sep
                        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        text: row.modelData.hint ?? ""
                        color: mouse.containsMouse && row.on ? Theme.text : Theme.textDim
                        font { family: Theme.font; pixelSize: Theme.fontSize }
                    }
                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: row.on
                        onClicked: {
                            menu.pending = row.modelData.action
                            menu.visible = false
                            runLater.restart()
                        }
                    }
                }
            }
        }
    }
}
