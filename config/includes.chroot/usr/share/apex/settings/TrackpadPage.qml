import QtQuick
import QtQuick.Layouts
import Quickshell
import "ui"

Page {
    title: "Trackpad & Mouse"

    Group {
        SRow {
            label: "Natural scrolling"
            detail: "Content moves with your fingers."
            Toggle { checked: Theme.prefs.naturalScroll; onToggled: on => Theme.set("naturalScroll", on) }
        }
        SRow {
            label: "Tap to click"
            Toggle { checked: Theme.prefs.tapToClick; onToggled: on => Theme.set("tapToClick", on) }
        }
        SRow {
            label: "Tracking speed"
            Text { anchors.verticalCenter: parent.verticalCenter; text: "Slow"; color: Theme.textDim; font { family: Theme.font; pixelSize: 11 } }
            SliderControl {
                from: -1; to: 1; stepSize: 0.1
                value: Theme.prefs.pointerSpeed
                onReleased: v => Theme.set("pointerSpeed", Math.round(v * 10) / 10)
            }
            Text { anchors.verticalCenter: parent.verticalCenter; text: "Fast"; color: Theme.textDim; font { family: Theme.font; pixelSize: 11 } }
        }
    }

    Header { text: "Gestures" }
    Group {
        SRow { label: "Switch desktops"; detail: "Swipe left or right with three fingers." }
        SRow { label: "Mission Control"; detail: "Swipe up with three fingers." }
        SRow { label: "Secondary click"; detail: "Click or tap with two fingers." }
    }
}
