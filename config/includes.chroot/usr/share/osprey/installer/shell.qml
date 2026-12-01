//@ pragma IconTheme Papirus-Dark
// Osprey installer (Quickshell). Full-screen at boot (osprey-live-session), or from the live desktop's
// "Install Osprey". OSPREY_INSTALLER_SESSION=1 means we own the session: "Try Osprey" then continues to the desktop.
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root

    property int step: 0
    readonly property var steps: ["Language", "Keyboard", "Network", "Disk", "Review", "Install"]
    readonly property bool ownSession: Quickshell.env("OSPREY_INSTALLER_SESSION") === "1"
    property var page: null          // current page item (published by the window on the primary screen)

    function next() {
        if (step === 4) { step = 5; Engine.install(Plan.toEngine()); return }
        if (step === 5) { Quickshell.execDetached(["systemctl", "reboot"]); return }
        step++
        if (page.enter) page.enter()
    }
    function back() {
        if (step === 5 && Engine.error) { step = 3; Engine.error = ""; Engine.disks = []; page.enter(); return }
        if (step > 0) step--
    }
    // Leave the installer: to the live desktop (boot session) or just close (opened from the desktop).
    function tryOsprey() {
        if (ownSession) Quickshell.execDetached(["sh", "-c", "touch \"$XDG_RUNTIME_DIR/osprey-try\"; hyprctl dispatch 'hl.dsp.exit()'"])
        else Qt.quit()
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property ShellScreen modelData
            readonly property bool primary: modelData === Quickshell.screens[0]
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "black"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "osprey-installer"
            WlrLayershell.keyboardFocus: primary ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

            Image {
                id: wall
                anchors.fill: parent
                source: Style.share + "/wallpapers/default.jpg"
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(win.width, win.height)
                visible: false
            }
            MultiEffect { anchors.fill: parent; source: wall; blurEnabled: true; blur: 1.0; blurMax: 48; brightness: -0.1 }

            // The installer window (primary screen only).
            Loader {
                active: win.primary
                anchors.centerIn: parent
                width: Math.min(860, parent.width - 40)
                height: Math.min(640, parent.height - 40)
                sourceComponent: card
            }
            Component {
              id: card
              Rectangle {
                radius: 18
                color: Style.panel
                border.color: Style.stroke
                Binding { target: root; property: "page"; value: pages.children[root.step] }

                ColumnLayout {
                    anchors { fill: parent; margins: 28 }
                    spacing: 14

                    // Progress dots.
                    Row {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 8
                        Repeater {
                            model: root.steps
                            delegate: Rectangle {
                                required property int index
                                width: index === root.step ? 22 : 8
                                height: 8
                                radius: 4
                                color: index <= root.step ? Style.accent : Qt.rgba(1, 1, 1, 0.2)
                                Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.topMargin: 6
                        text: root.page?.title ?? ""
                        color: Style.text
                        horizontalAlignment: Text.AlignHCenter
                        font { family: Style.font; pixelSize: 26; weight: Font.Bold }
                    }
                    Text {
                        Layout.fillWidth: true
                        text: root.page?.subtitle ?? ""
                        color: Style.dim
                        wrapMode: Text.Wrap
                        horizontalAlignment: Text.AlignHCenter
                        font { family: Style.font; pixelSize: 14 }
                    }

                    // Plain Item around the pages so no page's minimum height can push the footer out.
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.topMargin: 6
                        clip: true
                        StackLayout {
                            id: pages
                            anchors.fill: parent
                            currentIndex: root.step
                            WelcomePage {}
                            KeyboardPage {}
                            WifiPage {}
                            DiskPage {}
                            ReviewPage {}
                            InstallPage {}
                        }
                    }

                    // Footer buttons.
                    RowLayout {
                        Layout.fillWidth: true
                        Btn {
                            visible: root.step === 0
                            text: root.ownSession ? "Try Osprey" : "Close"
                            onClicked: root.tryOsprey()
                        }
                        Btn {
                            visible: root.step > 0 && (root.step < 5 || Engine.error !== "")
                            text: I18n.tr("Back")
                            onClicked: root.back()
                        }
                        Item { Layout.fillWidth: true }
                        Btn {
                            visible: root.step < 5 || Engine.done
                            enabled: root.page?.ready ?? false
                            kind: root.step === 4 && Plan.mode !== "alongside" ? "danger" : "primary"
                            text: root.step === 0 ? "Install Osprey" : root.step === 4 ? "Install" : root.step === 5 ? "Restart" : "Continue"
                            onClicked: root.next()
                        }
                    }
                }
              }
            }
        }
    }
}
