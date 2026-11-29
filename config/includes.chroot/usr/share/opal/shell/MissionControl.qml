import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import "logic.js" as Logic

// Mission Control (Ctrl+Up, F3, three-finger swipe up): every window on this desktop
// spreads out into a grid of live previews; desktops are listed along the top.
// Click a window to focus it, drag it onto a desktop to move it, click a desktop to switch.
PanelWindow {
    id: mc

    visible: false
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "opal-mission"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive   // surface only exists while visible

    property bool shown: false            // drives the spread/unspread animation
    property var pick: null                // window to focus once closed
    readonly property var monitor: Hyprland.focusedMonitor
    readonly property int wsId: Hyprland.focusedWorkspace?.id ?? 1
    readonly property var desktops: Hypr.desktops     // { id, n, cls }: numbered by position, full-screen apps by name
    readonly property var windows: Hypr.toplevels.filter(t => t.workspace?.id === wsId && t.lastIpcObject?.size)
    readonly property int stripHeight: 150
    readonly property var layout: Logic.grid(windows.map(t => t.lastIpcObject.size), width - 120, height - stripHeight - 60, 36)

    function toggle() {
        if (visible) { close(null); return }
        Hyprland.refreshToplevels()
        Hyprland.refreshWorkspaces()
        pick = null
        shown = false
        visible = true
        openLater.restart()
    }
    function close(t) {
        pick = t
        shown = false
        closeLater.restart()
    }
    // Position of a window on screen (overlay coordinates).
    function real(t) {
        const at = t.lastIpcObject?.at ?? [0, 0]
        const size = t.lastIpcObject?.size ?? [100, 100]
        return { x: at[0] - (monitor?.x ?? 0), y: at[1] - (monitor?.y ?? 0), w: size[0], h: size[1] }
    }

    Timer { id: openLater; interval: 16; onTriggered: mc.shown = true }
    Timer {
        id: closeLater
        interval: 240
        onTriggered: {
            mc.visible = false
            if (mc.pick) Hypr.focus(mc.pick)
        }
    }

    IpcHandler {
        target: "mission"
        function toggle(): void { mc.toggle() }
    }

    // Dimmed, blurred backdrop. Clicking empty space goes back to the desktop.
    onVisibleChanged: if (visible) Qt.callLater(() => backdrop.forceActiveFocus())

    Rectangle {
        id: backdrop
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, mc.shown ? 0.42 : 0.0)
        Behavior on color { ColorAnimation { duration: 220 } }
        Keys.onEscapePressed: mc.close(null)
        MouseArea { anchors.fill: parent; onClicked: mc.close(null) }
    }

    // ---------------------------------------------------------------- desktops strip
    Row {
        id: strip
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 20 }
        spacing: 16
        opacity: mc.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200 } }

        Repeater {
            model: mc.desktops
            delegate: Item {
                id: card
                required property var modelData
                readonly property bool current: modelData.id === mc.wsId
                readonly property real k: 180 / Math.max(1, mc.width)
                width: 180
                height: mc.height * k + 22

                Rectangle {
                    id: thumb
                    width: parent.width
                    height: mc.height * card.k
                    radius: Theme.r(8)
                    clip: true
                    color: Qt.rgba(0.1, 0.1, 0.12, 0.9)
                    border { width: card.current || drop.containsDrag ? 2 : 1; color: card.current || drop.containsDrag ? Theme.accent : Theme.stroke }
                    Image {
                        anchors.fill: parent
                        source: Wallpaper.path
                        sourceSize: Qt.size(360, 220)
                        fillMode: Image.PreserveAspectCrop
                        opacity: 0.85
                    }
                    Repeater {
                        model: Hypr.toplevels.filter(t => t.workspace?.id === card.modelData.id && t.lastIpcObject?.size)
                        delegate: ScreencopyView {
                            required property var modelData
                            readonly property var r: mc.real(modelData)
                            x: r.x * card.k; y: r.y * card.k
                            width: r.w * card.k; height: r.h * card.k
                            captureSource: mc.visible ? modelData.wayland : null
                            live: false
                        }
                    }
                    MouseArea {
                        id: cardMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: { Hypr.workspace(card.modelData.id); mc.close(null) }
                    }
                    DropArea { id: drop; anchors.fill: parent; keys: ["opal-window"] }
                }
                // Remove this desktop (as on a Mac: × at its corner while you point at it). Its windows move to
                // the desktop before it; nothing closes. The last desktop has none.
                Rectangle {
                    visible: mc.desktops.length > 1 && (cardMouse.containsMouse || removeMouse.containsMouse)
                    x: -7; y: -7
                    width: 20; height: 20; radius: 10
                    color: removeMouse.containsMouse ? Qt.rgba(0.32, 0.32, 0.34, 1) : Qt.rgba(0.2, 0.2, 0.22, 0.96)
                    border { color: Qt.rgba(1, 1, 1, 0.25); width: 1 }
                    Text { anchors.centerIn: parent; anchors.verticalCenterOffset: -1; text: "×"; color: "white"; font { family: Theme.font; pixelSize: 15; weight: Font.DemiBold } }
                    MouseArea {
                        id: removeMouse
                        anchors { fill: parent; margins: -4 }
                        hoverEnabled: true
                        onClicked: Hypr.removeDesktop(card.modelData.id)
                    }
                }
                Row {
                    anchors { horizontalCenter: parent.horizontalCenter; top: thumb.bottom; topMargin: 4 }
                    spacing: 5
                    IconImage {      // a full-screen app's own desktop: its icon and name
                        visible: card.modelData.cls !== ""
                        anchors.verticalCenter: parent.verticalCenter
                        implicitSize: 14
                        source: visible ? Apps.icon(Apps.forClass(card.modelData.cls), card.modelData.cls) : ""
                    }
                    Text {
                        text: Hypr.desktopName(card.modelData)
                        color: Theme.text
                        font { family: Theme.font; pixelSize: 12; weight: card.current ? Font.DemiBold : Font.Normal }
                    }
                }
                function accept(t) { Hypr.moveTo(t, modelData.id) }
            }
        }

        // New desktop.
        Rectangle {
            width: 60
            height: mc.height * (180 / Math.max(1, mc.width))
            radius: Theme.r(8)
            color: plus.containsMouse ? Theme.hover : Theme.tile
            border.color: Theme.stroke
            Text { anchors.centerIn: parent; text: "+"; color: Theme.text; font.pixelSize: 26 }
            MouseArea {
                id: plus
                anchors.fill: parent
                hoverEnabled: true
                onClicked: Hypr.newDesktop()       // after the last desktop, as on a Mac
            }
        }
    }

    // ---------------------------------------------------------------- windows
    Item {
        id: spread
        anchors { fill: parent; topMargin: mc.stripHeight + 30; leftMargin: 60; rightMargin: 60; bottomMargin: 30 }

        Repeater {
            model: mc.windows
            delegate: Item {
                id: win
                required property var modelData
                required property int index
                readonly property var g: mc.layout[index] ?? { x: 0, y: 0, w: 100, h: 100 }
                readonly property var r: mc.real(modelData)
                readonly property bool hovered: mouse.containsMouse

                // Animate from the window's real place (relative to `spread`) to its grid slot.
                x: mc.shown ? g.x : r.x - spread.anchors.leftMargin
                y: mc.shown ? g.y : r.y - spread.anchors.topMargin
                width: mc.shown ? g.w : r.w
                height: mc.shown ? g.h : r.h
                Behavior on x { enabled: !mouse.drag.active; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                Behavior on y { enabled: !mouse.drag.active; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                Behavior on height { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

                Drag.active: mouse.drag.active
                Drag.keys: ["opal-window"]
                Drag.hotSpot: Qt.point(width / 2, height / 2)

                ClippingRectangle {
                    anchors.fill: parent
                    radius: Theme.r(10)
                    color: "transparent"
                    border { width: win.hovered ? 3 : 0; color: Theme.accent }
                    ScreencopyView {
                        anchors.fill: parent
                        captureSource: mc.visible ? win.modelData.wayland : null
                        live: true
                        constraintSize: Qt.size(win.g.w * 1.5, win.g.h * 1.5)
                    }
                }
                Rectangle {
                    visible: win.hovered && mc.shown
                    anchors { horizontalCenter: parent.horizontalCenter; top: parent.bottom; topMargin: 8 }
                    width: Math.min(title.implicitWidth + 20, 320)
                    height: 24
                    radius: Theme.r(7)
                    color: Theme.panel
                    Text {
                        id: title
                        anchors.centerIn: parent
                        width: parent.width - 20
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: win.modelData.title
                        color: Theme.text
                        font { family: Theme.font; pixelSize: 12 }
                    }
                }
                AppTile {
                    anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.bottom }
                    size: 40
                    opacity: mc.shown ? 1 : 0
                    source: Apps.icon(Apps.forClass(Hypr.cls(win.modelData)), Hypr.cls(win.modelData))
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    drag.target: win
                    onClicked: mc.close(win.modelData)
                    onReleased: {
                        const target = win.Drag.target
                        win.Drag.drop()
                        if (target) {
                            // The DropArea's parent chain leads to the desktop card.
                            let c = target
                            while (c && !c.accept) c = c.parent
                            if (c) c.accept(win.modelData)
                        }
                        // Snap back into the grid (or vanish once Hyprland moves it).
                        win.x = Qt.binding(() => mc.shown ? win.g.x : win.r.x - spread.anchors.leftMargin)
                        win.y = Qt.binding(() => mc.shown ? win.g.y : win.r.y - spread.anchors.topMargin)
                    }
                }
            }
        }

        Text {
            visible: mc.windows.length === 0 && mc.shown
            anchors.centerIn: parent
            text: I18n.tr("No windows on this desktop")
            color: Theme.textDim
            font { family: Theme.font; pixelSize: 15 }
        }
    }
}
