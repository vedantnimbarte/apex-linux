pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Desktop picture on every screen: the one chosen in setup (settings.json "wallpaper"), or your
// own at ~/.config/apex/wallpaper.jpg, which wins.
Singleton {
    id: root
    readonly property string custom: Quickshell.env("HOME") + "/.config/apex/wallpaper.jpg"
    property bool hasCustom: false
    // settings.json "wallpaper": a built-in name, or a picture's full path (System Settings > Appearance).
    readonly property string path: Theme.wallpaper.startsWith("/") ? "file://" + Theme.wallpaper
                                 : hasCustom ? "file://" + custom : Theme.shareUrl + "/wallpapers/" + Theme.wallpaper + ".jpg"

    Process {
        running: true
        command: ["test", "-f", root.custom]
        onExited: code => root.hasCustom = code === 0
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property ShellScreen modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "black"
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.namespace: "apex-wallpaper"
            Image {
                anchors.fill: parent
                source: root.path
                fillMode: Image.PreserveAspectCrop
                // Decode at screen size only: a 4K JPEG at full size costs ~33 MB of RAM.
                sourceSize: Qt.size(parent.width * (modelData.devicePixelRatio || 1), parent.height * (modelData.devicePixelRatio || 1))
                asynchronous: true
                cache: false
            }
        }
    }
}
