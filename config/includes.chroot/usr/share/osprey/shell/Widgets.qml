import QtQuick
import Quickshell
import Quickshell.Wayland
import "logic.js" as Logic

// Desktop widgets on each screen: cards above the wallpaper and under windows. Turned on and sized in
// System Settings › Desktop & Dock, or right-click one (Small / Medium, Edit Widgets, Remove). In Edit Widgets
// drag them anywhere; click the desktop or Done to finish. Settings and data: WidgetData.qml.
PanelWindow {
    id: w

    readonly property var cfg: Theme.widgets
    readonly property bool editing: WidgetData.editing
    readonly property var ids: WidgetData.all.filter(id => WidgetData.on(id))
    readonly property int small: 200
    readonly property int gap: 16
    function widthOf(id) { return WidgetData.medium(id) ? small * 2 + gap : small }

    visible: ids.length > 0
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "osprey-widgets"
    // Only the cards take the pointer, except in Edit Widgets, where a click on the desktop finishes.
    mask: editing ? everywhere : onCards
    Region { id: everywhere; item: area }
    Region { id: onCards; regions: Array.from(cardRegions.instances) }
    property var cards: ({})       // id -> card item, for the mask
    Variants {
        id: cardRegions
        model: w.ids
        Region { required property string modelData; item: w.cards[modelData] ?? null }
    }

    // Where widgets without a saved position go: a column from the top right, clear of the bar and dock.
    readonly property var autoPos: Logic.autoPlace(
        ids.filter(id => !(cfg.pos ?? {})[id]).map(id => ({ id: id, w: widthOf(id), h: small })), width, height,
        { top: Theme.barHeight + 18, right: 18 + (Theme.dockEdge === "right" ? Theme.dockReserve : 0),
          bottom: 18 + (Theme.dockEdge === "bottom" ? Theme.dockReserve : 0), gap: gap })
    function place(id, cw) {
        const p = (cfg.pos ?? {})[id] ?? autoPos[id] ?? [0, 0]
        return [Math.max(0, Math.min(p[0], width - cw)), Math.max(Theme.barHeight, Math.min(p[1], height - small))]
    }
    function setSize(id, size) { Theme.setIn("widgets", "size", Object.assign({}, cfg.size ?? {}, { [id]: size })) }

    Menu { id: menu; screen: w.screen }
    function contextMenu(id, card) {
        const m = WidgetData.medium(id)
        menu.open(card, [
            { text: I18n.tr("Small"), checked: !m, action: () => w.setSize(id, "s") },
            { text: I18n.tr("Medium"), checked: m, action: () => w.setSize(id, "m") },
            { sep: true },
            { text: I18n.tr("Edit Widgets"), action: () => WidgetData.editing = true },
            { text: I18n.tr("Remove Widget"), action: () => Theme.setIn("widgets", id, false) },
            { sep: true },
            { text: I18n.tr("Widget Settings…"), action: () => Quickshell.execDetached(["osprey-settings", "desktop"]) }
        ])
    }

    Item {
        id: area
        anchors.fill: parent

        MouseArea {      // Edit Widgets: a click on the desktop is Done
            anchors.fill: parent
            enabled: w.editing
            onClicked: WidgetData.editing = false
        }

        Repeater {
            model: w.ids
            delegate: Item {
                id: card
                required property string modelData
                readonly property bool medium: WidgetData.medium(modelData)
                readonly property var at: w.place(modelData, width)
                // While dragging, and after a drop until settings.json has the new position.
                property bool held: false
                property real hx
                property real hy
                x: held ? hx : at[0]
                y: held ? hy : at[1]
                z: held ? 1 : 0
                width: w.widthOf(modelData)
                height: w.small

                Component.onCompleted: w.cards = Object.assign({}, w.cards, { [modelData]: card })
                Component.onDestruction: { const c = Object.assign({}, w.cards); delete c[modelData]; w.cards = c }
                Connections { target: w; function onCfgChanged() { if (!drag.pressed) card.held = false } }

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.r(22)
                    color: Theme.panel
                    border.color: w.editing ? Theme.accent : Theme.stroke
                    border.width: w.editing ? 2 : 1
                    clip: true
                    GlassEdge {}

                    MouseArea {
                        id: drag
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: w.editing ? (pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor) : Qt.ArrowCursor
                        property point grab
                        property bool moved
                        onPressed: m => {
                            if (!w.editing || m.button !== Qt.LeftButton) return
                            grab = Qt.point(m.x, m.y)
                            moved = false
                            card.hx = card.x; card.hy = card.y; card.held = true
                        }
                        onPositionChanged: m => {
                            if (!w.editing || !pressed) return
                            moved = true
                            card.hx = Math.max(0, Math.min(w.width - card.width, card.hx + m.x - grab.x))
                            card.hy = Math.max(Theme.barHeight, Math.min(w.height - card.height, card.hy + m.y - grab.y))
                        }
                        onReleased: m => {
                            if (!w.editing || m.button !== Qt.LeftButton) return
                            if (!moved) { card.held = false; return }     // a click doesn't pin it where it is
                            card.hx = Math.round(card.hx / 8) * 8     // a light 8 px grid keeps rows tidy
                            card.hy = Math.round(card.hy / 8) * 8
                            Theme.setIn("widgets", "pos", Object.assign({}, w.cfg.pos ?? {}, { [card.modelData]: [card.hx, card.hy] }))
                        }
                        onClicked: m => {
                            if (m.button === Qt.RightButton) w.contextMenu(card.modelData, card)
                            else if (!w.editing && face.item?.action) face.item.action()
                        }
                    }

                    // The widget itself; its own buttons work outside Edit Widgets.
                    Loader {
                        id: face
                        anchors { fill: parent; margins: 14 }
                        enabled: !w.editing
                        sourceComponent: w.faces[card.modelData] ?? null
                        Binding { target: face.item; property: "medium"; value: card.medium; when: face.item !== null }
                    }
                }

                // Edit Widgets: remove
                Rectangle {
                    visible: w.editing
                    x: -8; y: -8
                    width: 22; height: 22; radius: 11
                    color: Theme.panel
                    border.color: Theme.stroke
                    Text { anchors.centerIn: parent; text: "−"; color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.Bold } }
                    MouseArea { anchors { fill: parent; margins: -4 } onClicked: Theme.setIn("widgets", card.modelData, false) }
                }
            }
        }

        // Edit Widgets: what to do, and Done
        Rectangle {
            visible: w.editing
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: Theme.barHeight + 14 }
            width: hint.implicitWidth + done.width + 40
            height: 40
            radius: 20
            color: Theme.panel
            border.color: Theme.stroke
            GlassEdge {}
            Text {
                id: hint
                anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter }
                text: I18n.tr("Drag widgets to arrange them. Right-click one to resize or remove it.")
                color: Theme.text
                font { family: Theme.font; pixelSize: Theme.t(13) }
            }
            PushButton {
                id: done
                anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                primary: true
                text: I18n.tr("Done")
                onClicked: WidgetData.editing = false
            }
        }
    }

    readonly property var faces: ({
        clock: clockFace, calendar: calendarFace, upnext: upnextFace, weather: weatherFace,
        worldclock: worldFace, timers: timersFace, nowplaying: playingFace, battery: batteryFace,
        monitor: monitorFace, notes: notesFace, status: statusFace, ask: askFace
    })
    Component { id: clockFace; WidgetFaces.Clock {} }
    Component { id: calendarFace; WidgetFaces.Calendar {} }
    Component { id: upnextFace; WidgetFaces.UpNext {} }
    Component { id: weatherFace; WidgetFaces.Weather {} }
    Component { id: worldFace; WidgetFaces.WorldClock {} }
    Component { id: timersFace; WidgetFaces.Timers {} }
    Component { id: playingFace; WidgetFaces.NowPlaying {} }
    Component { id: batteryFace; WidgetFaces.Battery {} }
    Component { id: monitorFace; WidgetFaces.Monitor {} }
    Component { id: notesFace; WidgetFaces.Notes {} }
    Component { id: statusFace; WidgetFaces.Status {} }
    Component { id: askFace; WidgetFaces.Ask {} }
}
