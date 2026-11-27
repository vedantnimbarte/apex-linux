pragma Singleton
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Notifications

// Notification daemon: banners in the top-right corner, history for the Notification Center.
Singleton {
    id: root

    property bool dnd: false
    property var banners: []
    readonly property var history: server.trackedNotifications.values

    function dismissBanner(n) { banners = banners.filter(b => b !== n) }
    function clearAll() { history.slice().forEach(n => n.dismiss()) }
    function activate(n) {
        const def = n.actions.find(a => a.identifier === "default")
        if (def) def.invoke()
        else n.dismiss()
    }

    NotificationServer {
        id: server
        bodySupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: n => {
            n.tracked = true
            if (!root.dnd || n.urgency === NotificationUrgency.Critical)
                root.banners = [n].concat(root.banners).slice(0, 4)
        }
    }

    PanelWindow {
        id: win
        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
        visible: root.banners.length > 0
        anchors { top: true; right: true }
        margins { top: 8; right: 8 }
        implicitWidth: 360
        implicitHeight: col.implicitHeight
        color: "transparent"
        exclusionMode: ExclusionMode.Normal
        WlrLayershell.namespace: "apex-notify"
        WlrLayershell.layer: WlrLayer.Overlay

        ColumnLayout {
            id: col
            width: parent.width
            spacing: 8
            Repeater {
                model: root.banners
                delegate: NotificationCard {
                    id: banner
                    required property var modelData
                    notification: modelData
                    Layout.fillWidth: true
                    Timer {
                        running: banner.notification.urgency !== NotificationUrgency.Critical
                        interval: 5000
                        onTriggered: root.dismissBanner(banner.notification)
                    }
                    Connections {
                        target: banner.notification
                        function onClosed() { root.dismissBanner(banner.notification) }
                    }
                }
            }
        }
    }
}
