pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Desktop picture on every screen: settings.json "wallpaper" (the theme's, or one you chose in
// System Settings > Appearance). ~/.config/osprey/wallpaper.jpg wins over the theme's pictures.
Singleton {
    id: root
    readonly property string home: Quickshell.env("HOME")
    readonly property string custom: home + "/.config/osprey/wallpaper.jpg"
    property bool hasCustom: false
    readonly property string w: Theme.wallpaper
    readonly property bool fromTheme: !w.startsWith("/") || w.startsWith(Theme.share + "/")
                                      || w.startsWith(home + "/.local/share/osprey/themes/")
    readonly property string path: hasCustom && fromTheme ? "file://" + custom
                                 : w.startsWith("/") ? "file://" + w : Theme.shareUrl + "/wallpapers/" + w + ".jpg"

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
            WlrLayershell.namespace: "osprey-wallpaper"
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
