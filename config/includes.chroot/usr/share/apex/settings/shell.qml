//@ pragma UseQApplication
//@ pragma IconTheme Papirus-Dark
//@ pragma AppId apex-settings
// Apex System Settings. Started by `apex-settings [PAGE]` (one window; a second call switches page).
// Quits when the window closes, so it costs nothing while you're not using it.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "ui"

ShellRoot {
    id: root

    readonly property var pages: [
        { id: "wifi", title: "Wi-Fi", icon: "network-wireless-symbolic", color: "#0a84ff" },
        { id: "bluetooth", title: "Bluetooth", icon: "bluetooth-active-symbolic", color: "#0a84ff" },
        { id: "network", title: "Network", icon: "network-wired-symbolic", color: "#0a84ff" },
        { id: "phone", title: "Phone", icon: "phone-symbolic", color: "#30d158" },
        { sep: true },
        { id: "appearance", title: "Appearance", icon: "applications-graphics-symbolic", color: "#5e5ce6" },
        { id: "accessibility", title: "Accessibility", icon: "preferences-desktop-accessibility-symbolic", color: "#0a84ff" },
        { id: "desktop", title: "Desktop & Dock", icon: "user-desktop-symbolic", color: "#48484a" },
        { id: "displays", title: "Displays", icon: "video-display-symbolic", color: "#0a84ff" },
        { id: "battery", title: "Battery", icon: "battery-full-symbolic", color: "#30d158" },
        { id: "sound", title: "Sound", icon: "audio-volume-high-symbolic", color: "#ff375f" },
        { sep: true },
        { id: "notifications", title: "Notifications", icon: "preferences-system-notifications-symbolic", color: "#ff453a" },
        { id: "focus", title: "Focus", icon: "weather-clear-night-symbolic", color: "#5e5ce6" },
        { sep: true },
        { id: "keyboard", title: "Keyboard", icon: "input-keyboard-symbolic", color: "#8e8e93" },
        { id: "trackpad", title: "Trackpad & Mouse", icon: "input-touchpad-symbolic", color: "#8e8e93" },
        { id: "printers", title: "Printers & Scanners", icon: "printer-symbolic", color: "#8e8e93" },
        { sep: true },
        { id: "users", title: "Users", icon: "system-users-symbolic", color: "#0a84ff" },
        { id: "password", title: "Fingerprint & Password", icon: "dialog-password-symbolic", color: "#ff453a" },
        { id: "firewall", title: "Firewall", icon: "security-high-symbolic", color: "#0a84ff" },
        { sep: true },
        { id: "datetime", title: "Date & Time", icon: "preferences-system-time-symbolic", color: "#8e8e93" },
        { id: "language", title: "Language & Region", icon: "preferences-desktop-locale-symbolic", color: "#0a84ff" },
        { id: "defaults", title: "Default Apps", icon: "applications-system-symbolic", color: "#8e8e93" },
        { id: "login", title: "Login Items", icon: "system-run-symbolic", color: "#8e8e93" },
        { sep: true },
        { id: "ai", title: "AI", icon: "starred-symbolic", color: "#bf5af2" },
        { id: "backup", title: "Time Machine", icon: "document-open-recent-symbolic", color: "#30b0c7" },
        { id: "snapshots", title: "Snapshots", icon: "drive-harddisk-symbolic", color: "#ff9f0a" },
        { id: "update", title: "Software Update", icon: "system-software-update-symbolic", color: "#8e8e93" },
        { id: "about", title: "About", icon: "help-about-symbolic", color: "#8e8e93" },
    ]
    readonly property var pageIds: pages.filter(p => !p.sep).map(p => p.id)
    property string page: pageIds.includes(Quickshell.env("APEX_SETTINGS_PAGE")) ? Quickshell.env("APEX_SETTINGS_PAGE") : "wifi"
    property string filter: ""

    function fileFor(id) { return id.charAt(0).toUpperCase() + id.slice(1) + "Page.qml" }

    IpcHandler {
        target: "settings"
        function open(page: string): void { if (root.pageIds.includes(page)) root.page = page }
    }

    FloatingWindow {
        id: win
        visible: true
        title: "System Settings"
        implicitWidth: 960
        implicitHeight: 660
        minimumSize: Qt.size(780, 480)
        color: Theme.window
        onVisibleChanged: if (!visible) Qt.quit()

        TitleDrag {}                                 // sidebar top: under the window buttons and search
        TitleDrag { z: 1; anchors.leftMargin: 236 }  // page header: over the scrolling page, which takes clicks

        RowLayout {
            anchors.fill: parent
            spacing: 0

            // ------------------------------------------------------------ sidebar
            Rectangle {
                Layout.fillHeight: true
                Layout.preferredWidth: 236
                color: Theme.sidebar
                Rectangle { anchors { right: parent.right; top: parent.top; bottom: parent.bottom } width: 1; color: Theme.stroke }

                ColumnLayout {
                    anchors { fill: parent; margins: 10; topMargin: 14 }
                    spacing: 6
                    WindowDots { window: win; Layout.leftMargin: 4; Layout.bottomMargin: 6 }
                    Field {
                        Layout.fillWidth: true
                        placeholder: "Search"
                        onTextChanged: root.filter = text.trim().toLowerCase()
                        onAccepted: {
                            const hit = root.pages.find(p => !p.sep && p.title.toLowerCase().includes(root.filter))
                            if (hit) root.page = hit.id
                        }
                    }
                    ListView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 1
                        model: root.filter ? root.pages.filter(p => !p.sep && p.title.toLowerCase().includes(root.filter)) : root.pages
                        delegate: Item {
                            required property var modelData
                            width: ListView.view.width
                            height: modelData.sep ? 12 : 30
                            Rectangle {
                                visible: !modelData.sep
                                anchors.fill: parent
                                radius: 6
                                color: root.page === modelData.id ? Theme.accent : (rowMouse.containsMouse ? Theme.hover : "transparent")
                            }
                            RowLayout {
                                visible: !modelData.sep
                                anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                                spacing: 9
                                AppIcon { name: modelData.icon ?? ""; color: modelData.color ?? "gray"; size: 20 }
                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.title ?? ""
                                    color: root.page === modelData.id ? Theme.onAccent : Theme.text
                                    elide: Text.ElideRight
                                    font { family: Theme.font; pixelSize: 13 }
                                }
                            }
                            MouseArea {
                                id: rowMouse
                                anchors.fill: parent
                                enabled: !modelData.sep
                                hoverEnabled: true
                                onClicked: root.page = modelData.id
                            }
                        }
                    }
                }
            }

            // ------------------------------------------------------------ page
            Loader {
                Layout.fillWidth: true
                Layout.fillHeight: true
                source: root.fileFor(root.page)
            }
        }
    }
}
