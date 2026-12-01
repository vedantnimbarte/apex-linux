import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets

// An icon by theme name. Symbolic icons are recoloured to `color` so they read in light and dark.
IconImage {
    id: icon
    property string name
    property color color: Theme.text
    readonly property bool symbolic: name.indexOf("symbolic") >= 0
    implicitSize: 16
    source: name.startsWith("/") ? "file://" + name : Quickshell.iconPath(name, "application-x-executable")
    layer.enabled: symbolic
    layer.effect: MultiEffect { colorization: 1.0; colorizationColor: icon.color; brightness: 1.0 }
}
