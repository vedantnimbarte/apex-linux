import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Services.Polkit

// Administrator password prompt (polkit agent), in the style of the macOS auth sheet.
PanelWindow {
    id: dlg
    readonly property var flow: agent.flow

    visible: agent.isActive && flow !== null
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: Qt.rgba(0, 0, 0, 0.3)
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "opal-polkit"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive   // surface only exists while visible

    PolkitAgent { id: agent }

    property bool wrong: false
    onVisibleChanged: if (visible) { pw.text = ""; wrong = false; Qt.callLater(() => pw.forceActiveFocus()) }

    Connections {
        target: dlg.flow
        function onAuthenticationFailed() { pw.text = ""; dlg.wrong = true; shake.restart() }
    }

    Rectangle {
        id: box
        anchors.centerIn: parent
        width: 320
        height: col.implicitHeight + 40
        radius: Theme.r(14)
        color: Theme.panel
        border.color: Theme.stroke

        SequentialAnimation {
            id: shake
            loops: 3
            NumberAnimation { target: box; property: "anchors.horizontalCenterOffset"; to: 10; duration: 40 }
            NumberAnimation { target: box; property: "anchors.horizontalCenterOffset"; to: -10; duration: 80 }
            NumberAnimation { target: box; property: "anchors.horizontalCenterOffset"; to: 0; duration: 40 }
        }

        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
            spacing: 10
            IconImage {
                Layout.alignment: Qt.AlignHCenter
                implicitSize: 48
                source: Quickshell.iconPath("dialog-password", "system-lock-screen")
            }
            Text {
                Layout.fillWidth: true
                text: dlg.flow?.message ?? ""
                color: Theme.text
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
                font { family: Theme.font; pixelSize: Theme.t(13); weight: Font.DemiBold }
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: dlg.flow?.supplementaryMessage || (dlg.wrong ? "Incorrect password. Try again." : "")
                color: dlg.wrong || dlg.flow?.supplementaryIsError ? Theme.red : Theme.textDim
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
                font { family: Theme.font; pixelSize: Theme.t(11) }
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 30
                radius: Theme.r(7)
                color: Qt.rgba(0, 0, 0, 0.3)
                border.color: pw.activeFocus ? Theme.accent : Theme.stroke
                TextInput {
                    id: pw
                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                    verticalAlignment: TextInput.AlignVCenter
                    echoMode: dlg.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                    color: Theme.text
                    font { family: Theme.font; pixelSize: Theme.t(13) }
                    onAccepted: dlg.flow.submit(text)
                    Keys.onEscapePressed: dlg.flow.cancelAuthenticationRequest()
                    Text {
                        visible: !pw.text
                        anchors.verticalCenter: parent.verticalCenter
                        text: (dlg.flow?.inputPrompt || "Password").replace(/:\s*$/, "")
                        color: Theme.textDim
                        font: pw.font
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                PushButton { Layout.fillWidth: true; text: I18n.tr("Cancel"); onClicked: dlg.flow.cancelAuthenticationRequest() }
                PushButton { Layout.fillWidth: true; text: I18n.tr("OK"); primary: true; onClicked: dlg.flow.submit(pw.text) }
            }
        }
    }
}
