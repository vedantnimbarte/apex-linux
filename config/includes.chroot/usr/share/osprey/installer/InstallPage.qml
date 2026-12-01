import QtQuick
import QtQuick.Layouts

// Step 6: progress (or the error, if something goes wrong).
Item {
    id: page
    readonly property string title: Engine.error ? "Osprey couldn't be installed" : Engine.done ? "Osprey is installed" : "Installing Osprey…"
    readonly property string subtitle: Engine.error ? "Only the disk space you chose was changed; your other disks and partitions weren't touched."
        : Engine.done ? "Restart to finish setting up. You can remove the USB drive once the screen goes dark."
        : "This takes a few minutes. Keep the computer plugged in."
    readonly property bool ready: Engine.done

    property int tip: 0
    readonly property var tips: [
        "Press ⌘ Space to search: apps, files, calculations.",
        "Swipe up with three fingers (or press F3) for the Overview of your windows.",
        "Windows float where you put them. ⌃⌘T tiles the current desktop.",
        "Every update is snapshotted first. Press Esc at startup to roll back.",
        "⌘C, ⌘V and ⌘Z work in every app, terminals included.",
    ]
    Timer { running: Engine.running; interval: 7000; repeat: true; onTriggered: page.tip = (page.tip + 1) % page.tips.length }

    ColumnLayout {
        anchors.centerIn: parent
        width: Math.min(parent.width, 560)
        spacing: 18

        Image {
            Layout.alignment: Qt.AlignHCenter
            source: Style.share + "/branding/logo.svg"
            sourceSize: Qt.size(96, 96)
        }
        Rectangle {
            visible: !Engine.error
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 420
            implicitHeight: 6
            radius: 3
            color: Qt.rgba(1, 1, 1, 0.15)
            Rectangle {
                width: parent.width * Engine.progress / 100
                height: parent.height
                radius: 3
                color: Engine.done ? "#32d74b" : Style.accent
                Behavior on width { NumberAnimation { duration: 300 } }
            }
        }
        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            visible: !Engine.error
            text: Engine.message
            color: Style.dim
            font { family: Style.font; pixelSize: 13 }
        }
        Text {
            Layout.fillWidth: true
            visible: Engine.error !== ""
            text: Engine.error
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
            color: Style.red
            font { family: Style.font; pixelSize: 13 }
        }
        Text {
            Layout.fillWidth: true
            visible: Engine.warning !== "" && !Engine.error
            text: Engine.warning
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
            color: Style.text
            font { family: Style.font; pixelSize: 13 }
        }
        Text {
            Layout.fillWidth: true
            Layout.topMargin: 24
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            visible: Engine.running
            text: page.tips[page.tip]
            color: Style.text
            font { family: Style.font; pixelSize: 14 }
        }
    }
}
