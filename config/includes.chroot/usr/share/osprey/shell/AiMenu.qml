import QtQuick
import QtQuick.Layouts
import Quickshell

// AI menu (menu bar): which AI answers, GPU memory, loaded local models, quick actions,
// and recent coding-agent sessions with Undo (Btrfs snapshots taken by osprey-agent).
Popover {
    id: pop
    panelWidth: 340

    onVisibleChanged: { if (visible) { Ai.refresh(); poll.start() } else { poll.stop(); confirmPre = -1 } }
    Timer { id: poll; interval: 3000; repeat: true; onTriggered: Ai.refresh() }

    property int confirmPre: -1       // session whose Undo was clicked once (click again to confirm)

    function run(cmd) { pop.visible = false; Quickshell.execDetached(cmd) }
    function ago(t) {
        const s = Date.now() / 1000 - t
        return s < 3600 ? Math.max(1, Math.round(s / 60)) + " min ago" : s < 86400 ? Math.round(s / 3600) + " h ago" : Math.round(s / 86400) + " d ago"
    }
    function mb(n) { return n >= 1024 ? (n / 1024).toFixed(1) + " GB" : n + " MB" }

    ColumnLayout {
        width: parent.width
        spacing: 10

        // Which AI answers in Spotlight.
        ColumnLayout {
            spacing: 2
            Text {
                text: I18n.tr("AI")
                color: Theme.text
                font { family: Theme.font; pixelSize: Theme.t(15); weight: Font.Bold }
            }
            Text {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                color: Theme.textDim
                font { family: Theme.font; pixelSize: Theme.t(12) }
                text: Ai.status.backend === "claude" ? "Ask uses Claude (" + Ai.status.model + ")"
                    : Ai.status.backend === "ollama" ? "Ask uses " + Ai.status.model + " on this computer"
                    : "Not set up: add an API key or install local AI"
            }
        }

        // GPU and VRAM.
        Rectangle {
            Layout.fillWidth: true
            visible: Ai.gpu.name !== ""
            implicitHeight: gpuCol.implicitHeight + 20
            radius: Theme.r(10)
            color: Theme.tile
            ColumnLayout {
                id: gpuCol
                anchors { fill: parent; margins: 10 }
                spacing: 6
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: Ai.gpu.name
                        elide: Text.ElideRight
                        color: Theme.text
                        font { family: Theme.font; pixelSize: Theme.t(12); weight: Font.DemiBold }
                    }
                    Text {
                        visible: Ai.gpu.total > 0
                        text: pop.mb(Ai.gpu.used) + " / " + pop.mb(Ai.gpu.total)
                        color: Theme.textDim
                        font { family: Theme.font; pixelSize: Theme.t(11) }
                    }
                }
                Rectangle {
                    visible: Ai.gpu.total > 0
                    Layout.fillWidth: true
                    implicitHeight: 5
                    radius: 3
                    color: Theme.hover
                    Rectangle { width: parent.width * Math.min(1, Ai.gpu.used / Math.max(1, Ai.gpu.total)); height: parent.height; radius: 3; color: Theme.accent }
                }
                Repeater {
                    model: Ai.status.loaded
                    delegate: Text {
                        required property var modelData
                        text: "● " + modelData.name + "  " + (modelData.vram > 0 ? "on GPU" : "on CPU") + " · " + pop.mb(Math.round(modelData.size / 1048576))
                        color: Theme.textDim
                        font { family: Theme.font; pixelSize: Theme.t(11) }
                    }
                }
            }
        }

        // Actions.
        GridLayout {
            Layout.fillWidth: true
            columns: 2
            rowSpacing: 6
            columnSpacing: 6
            PushButton { Layout.fillWidth: true; text: I18n.tr("Ask…"); primary: true; onClicked: { pop.visible = false; Quickshell.execDetached(["qs", "ipc", "-p", "/usr/share/osprey/shell", "call", "spotlight", "ask"]) } }
            PushButton { Layout.fillWidth: true; text: I18n.tr("New Agent Session"); onClicked: pop.run(["osprey-agent", "--here"]) }
            PushButton { Layout.fillWidth: true; text: I18n.tr("API Keys"); onClicked: pop.run(["osprey-terminal", "--title", "API Keys", "--", "osprey-agent", "keys"]) }
            PushButton { Layout.fillWidth: true; text: I18n.tr("AI Doctor"); onClicked: pop.run(["osprey-terminal", "--hold", "--title", "AI Doctor", "--", "osprey-doctor"]) }
            PushButton { Layout.fillWidth: true; visible: !Ai.status.ollama; text: I18n.tr("Install Local AI"); onClicked: pop.run(["osprey-get", "install", "ollama"]) }
            PushButton { Layout.fillWidth: true; text: I18n.tr("Dictation"); onClicked: pop.run(["osprey-dictate"]) }
        }

        // Agent sessions running now, with their memory use; Stop ends the agent and all it started.
        Repeater {
            model: Ai.running
            delegate: RowLayout {
                required property var modelData
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: "● " + modelData.agent + " running · " + pop.mb(Math.round(modelData.memory / 1048576))
                    color: Theme.text
                    font { family: Theme.font; pixelSize: Theme.t(12) }
                }
                PushButton { text: I18n.tr("Stop"); onClicked: Quickshell.execDetached(["systemctl", "--user", "stop", modelData.unit]) }
            }
        }

        // Recent agent sessions.
        Text {
            visible: Ai.sessions.length > 0
            text: I18n.tr("Agent Sessions")
            color: Theme.textDim
            font { family: Theme.font; pixelSize: Theme.t(11); weight: Font.DemiBold }
        }
        Repeater {
            model: Ai.sessions
            delegate: RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 8
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text {
                        Layout.fillWidth: true
                        text: modelData.agent + " · " + modelData.dir.replace(Quickshell.env("HOME"), "~")
                        elide: Text.ElideMiddle
                        color: Theme.text
                        font { family: Theme.font; pixelSize: Theme.t(12) }
                    }
                    Text {
                        text: pop.ago(modelData.ended) + " · " + modelData.changes + (modelData.changes === 1 ? " file changed" : " files changed")
                        color: Theme.textDim
                        font { family: Theme.font; pixelSize: Theme.t(11) }
                    }
                }
                Text {
                    visible: !!modelData.undone
                    text: I18n.tr("Undone")
                    color: Theme.textDim
                    font { family: Theme.font; pixelSize: Theme.t(11) }
                }
                PushButton {
                    visible: modelData.changes > 0 && !modelData.undone
                    text: pop.confirmPre === modelData.pre ? "Confirm Undo" : "Undo"
                    primary: pop.confirmPre === modelData.pre
                    onClicked: {
                        if (pop.confirmPre !== modelData.pre) { pop.confirmPre = modelData.pre; return }
                        pop.confirmPre = -1
                        Ai.undo(modelData.pre)
                    }
                }
            }
        }
    }
}
