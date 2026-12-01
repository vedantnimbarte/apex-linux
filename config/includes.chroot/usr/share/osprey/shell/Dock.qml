import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import "logic.js" as Logic

// macOS Dock: pinned + running apps (dot under running ones), minimized windows, Trash.
// Icons magnify under the pointer. Right-click for windows / Keep in Dock / Quit.
PanelWindow {
    id: dock

    anchors { bottom: true; left: true; right: true }
    implicitHeight: 140                       // room for magnified icons and the name label
    exclusiveZone: Theme.dockReserve
    color: "transparent"
    WlrLayershell.namespace: "osprey-dock"
    mask: Region { item: hit }

    readonly property int base: Theme.dockIcon
    readonly property int gap: 6
    // Pointer x relative to where the un-magnified row would start (stable while icons grow).
    // Window coordinates, never row.x: the row re-centres as icons grow, and reading its x here
    // made sizes -> row.x -> mouseX -> sizes loop forever in layout, freezing the whole shell.
    readonly property real mouseX: hover.hovered ? hover.point.scenePosition.x - (width - plainWidth) / 2 : -1

    // One entry per app: pinned first (in order), then running apps that aren't pinned.
    readonly property var apps: {
        const list = []
        const byKey = {}
        for (const id of Apps.pinned) {
            const e = Apps.byId(id)
            if (!e) continue
            byKey[id] = { key: id, entry: e, cls: "", windows: [] }
            list.push(byKey[id])
        }
        for (const t of Hypr.toplevels) {
            if (!t.workspace) continue
            const c = Hypr.cls(t)
            const e = Apps.forClass(c)
            const k = e?.id ?? c
            if (!byKey[k]) {
                byKey[k] = { key: k, entry: e, cls: c, windows: [] }
                list.push(byKey[k])
            }
            byKey[k].windows.push(t)
        }
        return list
    }
    readonly property var minimized: Hypr.toplevels.filter(t => Hypr.isMinimized(t))
    readonly property int count: apps.length + minimized.length + 1
    readonly property real plainWidth: count * (base + gap) + 1   // icons + gaps + 1px divider

    function iconSize(i) { return Logic.magnify(i, base, gap, mouseX, 0.55) }

    function activate(app, item) {
        const wins = app.windows.filter(t => Hypr.isNormal(t) || Hypr.isMinimized(t))
        if (wins.length === 0) {
            item.bounce()
            Apps.launch(app.entry)
            return
        }
        const active = Hyprland.activeToplevel
        const mine = wins.indexOf(active)
        // Already focused: cycle its windows. Otherwise bring up the most recent one.
        const next = mine >= 0 ? wins[(mine + 1) % wins.length]
            : wins.slice().sort((a, b) => (a.lastIpcObject?.focusHistoryID ?? 99) - (b.lastIpcObject?.focusHistoryID ?? 99))[0]
        Hypr.focus(next)
    }

    function contextMenu(app, item) {
        const items = []
        for (const t of app.windows)
            items.push({ text: t.title || Apps.name(app.cls), action: () => Hypr.focus(t) })
        if (items.length) items.push({ sep: true })
        if (app.entry) {
            items.push({ text: app.windows.length ? "New Window" : "Open", action: () => Apps.launch(app.entry) })
            if (Apps.hybrid) items.push({ text: I18n.tr("Open on Dedicated GPU"), action: () => Apps.launch(app.entry, true) })
            const pinned = Apps.isPinned(app.key)
            items.push({ text: I18n.tr("Keep in Dock"), checked: pinned, action: () => Apps.setPinned(app.key, !pinned) })
        }
        if (app.windows.length) {
            items.push({ sep: true })
            items.push({ text: I18n.tr("Quit"), action: () => app.windows.forEach(t => Hypr.close(t)) })
        }
        menu.open(item, items)
    }

    Menu { id: menu; screen: dock.screen; upward: true; ownerOffsetY: height - dock.height }

    // Input region = the dock background only. Magnified icons draw above it but the region
    // stays put: growing it on hover makes the compositor re-send enter/leave in a loop.
    Item {
        id: hit
        x: bg.x - 40
        width: bg.width + 80
        y: bg.y
        height: dock.height - y
    }


    Rectangle {
        id: bg
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 6 }
        width: row.width + 16
        height: dock.base + 14
        radius: Theme.r(20)
        color: Theme.dock
        border.color: Theme.stroke
        GlassEdge {}
    }

    Row {
        id: row
        anchors { horizontalCenter: bg.horizontalCenter; bottom: bg.bottom; bottomMargin: 7 }
        spacing: dock.gap

        // Passive: sees the pointer even while an icon's MouseArea has the hover.
        HoverHandler { id: hover }

        Repeater {
            model: dock.apps
            delegate: DockIcon {
                id: icon
                required property var modelData
                required property int index
                size: dock.iconSize(index)
                source: Apps.icon(modelData.entry, modelData.cls)
                label: modelData.entry?.name ?? Apps.name(modelData.cls)
                running: modelData.windows.length > 0
                onClicked: dock.activate(modelData, icon)
                onRightClicked: dock.contextMenu(modelData, icon)
            }
        }

        // Divider before minimized windows and Trash.
        Item {
            width: 1; height: dock.base * 1.6
            Rectangle { anchors.bottom: parent.bottom; anchors.bottomMargin: dock.base * 0.1; width: 1; height: dock.base * 0.8; color: Theme.stroke }
        }

        Repeater {
            model: dock.minimized
            delegate: DockIcon {
                id: mini
                required property var modelData
                required property int index
                size: dock.iconSize(dock.apps.length + index)
                label: modelData.title
                source: ""
                onClicked: Hypr.focus(modelData)
                onRightClicked: menu.open(mini, [{ text: I18n.tr("Close"), action: () => Hypr.close(modelData) }])
                ScreencopyView {
                    anchors.fill: parent
                    captureSource: mini.modelData.wayland
                    live: false
                    constraintSize: Qt.size(parent.width, parent.height)
                }
                IconImage {
                    anchors { right: parent.right; bottom: parent.bottom }
                    implicitSize: parent.width * 0.4
                    source: Apps.icon(Apps.forClass(Hypr.cls(mini.modelData)), Hypr.cls(mini.modelData))
                }
            }
        }

        DockIcon {
            id: trash
            size: dock.iconSize(dock.count - 1)
            source: Quickshell.iconPath("user-trash", "user-trash-full")
            label: I18n.tr("Trash")
            onClicked: Quickshell.execDetached(["osprey-files", "trash:///"])
        }
    }
}
