//@ pragma IconTheme Papirus-Dark
// Apex Setup Assistant: first boot after installing, run by greetd (as _greetd) instead of the
// login screen while /var/lib/apex/setup-pending exists. Shares its controls with the installer.
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

ShellRoot {
    id: root

    property int step: 0
    readonly property int count: 9
    property var page: null

    function next() {
        step++
        if (page && page.enter) page.enter()
    }

    Binding { target: Style; property: "accent"; value: SetupState.accent }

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
            WlrLayershell.namespace: "apex-setup"
            WlrLayershell.keyboardFocus: primary ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

            Image {
                id: wall
                anchors.fill: parent
                source: Style.share + "/wallpapers/" + SetupState.wallpaper + ".jpg"
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(win.width, win.height)
                visible: false
            }
            MultiEffect { anchors.fill: parent; source: wall; blurEnabled: true; blur: 1.0; blurMax: 48; brightness: -0.1 }

            Loader {
                active: win.primary
                anchors.centerIn: parent
                width: Math.min(860, parent.width - 40)
                height: Math.min(660, parent.height - 40)
                sourceComponent: Rectangle {
                    radius: 18
                    color: Style.panel
                    border.color: Style.stroke
                    Binding { target: root; property: "page"; value: pages.children[root.step] }

                    ColumnLayout {
                        anchors { fill: parent; margins: 28 }
                        spacing: 14

                        Row {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 8
                            Repeater {
                                model: root.count
                                delegate: Rectangle {
                                    required property int index
                                    width: index === root.step ? 22 : 8
                                    height: 8
                                    radius: 4
                                    color: index <= root.step ? SetupState.accent : Qt.rgba(1, 1, 1, 0.2)
                                    Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                                }
                            }
                        }
                        Text {
                            Layout.fillWidth: true
                            visible: text !== ""
                            text: root.page?.title ?? ""
                            color: Style.text
                            horizontalAlignment: Text.AlignHCenter
                            font { family: Style.font; pixelSize: 26; weight: Font.Bold }
                        }
                        Text {
                            Layout.fillWidth: true
                            visible: text !== ""
                            text: root.page?.subtitle ?? ""
                            color: SetupState.error && root.step === root.count - 1 ? Style.red : Style.dim
                            wrapMode: Text.Wrap
                            horizontalAlignment: Text.AlignHCenter
                            font { family: Style.font; pixelSize: 14 }
                        }

                        // Plain Item around the pages: a page's minimum height must not push the
                        // footer out of the window; each page gets exactly the space left.
                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            StackLayout {
                                id: pages
                                anchors.fill: parent
                                currentIndex: root.step
                                HelloPage {}
                                RegionPage {}
                                WifiPage {}
                                AccountPage {}
                                AppearancePage {}
                                KeysPage {}
                                AppsPage {}
                                DevPage {}
                                FinishPage {}
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Btn {
                                visible: root.step > 0 && (root.step < root.count - 1 || SetupState.error !== "")
                                text: "Back"
                                onClicked: { root.step--; SetupState.error = "" }
                            }
                            Item { Layout.fillWidth: true }
                            Btn {
                                visible: root.step < root.count - 1
                                enabled: root.page?.ready ?? false
                                kind: "primary"
                                text: root.step === root.count - 2 ? "Finish Setup" : "Continue"
                                onClicked: root.next()
                            }
                        }
                    }
                }
            }
        }
    }
}
