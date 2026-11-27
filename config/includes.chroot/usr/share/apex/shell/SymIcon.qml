import QtQuick
import QtQuick.Effects
import Quickshell.Widgets

// A monochrome ("symbolic") icon recoloured to `color`, so it reads in both light and dark mode.
// Full-colour icons (anything without "symbolic" in its name) are left as they are.
IconImage {
    id: icon
    property color color: Theme.text
    readonly property bool symbolic: String(source).indexOf("symbolic") >= 0
    layer.enabled: symbolic
    layer.effect: MultiEffect {
        colorization: 1.0
        colorizationColor: icon.color
        brightness: 1.0
    }
}
