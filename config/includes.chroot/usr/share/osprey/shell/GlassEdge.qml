import QtQuick

// Osprey signature: a hairline of light along the top of a glass panel, fading out toward the corners.
// Put it inside the panel's background Rectangle.
Rectangle {
    readonly property real inset: (parent.radius ?? 12) + 2
    anchors { top: parent.top; topMargin: 1; left: parent.left; right: parent.right; leftMargin: inset; rightMargin: inset }
    height: 1
    gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0; color: "transparent" }
        GradientStop { position: 0.5; color: Theme.edge }
        GradientStop { position: 1; color: "transparent" }
    }
}
