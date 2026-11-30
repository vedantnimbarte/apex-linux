import QtQuick
import QtQuick.Layouts
import Quickshell
import "ui"

Page {
    title: I18n.tr("Trackpad & Mouse")

    Group {
        SRow {
            label: I18n.tr("Natural scrolling")
            detail: I18n.tr("Content moves with your fingers.")
            Toggle { checked: Theme.prefs.naturalScroll; onToggled: on => Theme.set("naturalScroll", on) }
        }
        SRow {
            label: I18n.tr("Tap to click")
            Toggle { checked: Theme.prefs.tapToClick; onToggled: on => Theme.set("tapToClick", on) }
        }
        SRow {
            label: I18n.tr("Tracking speed")
            Text { anchors.verticalCenter: parent.verticalCenter; text: I18n.tr("Slow"); color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.t(11) } }
            SliderControl {
                from: -1; to: 1; stepSize: 0.1
                value: Theme.prefs.pointerSpeed
                onReleased: v => Theme.set("pointerSpeed", Math.round(v * 10) / 10)
            }
            Text { anchors.verticalCenter: parent.verticalCenter; text: I18n.tr("Fast"); color: Theme.textDim; font { family: Theme.font; pixelSize: Theme.t(11) } }
        }
    }

    Header { text: I18n.tr("Gestures") }
    Group {
        SRow { label: I18n.tr("Switch desktops"); detail: I18n.tr("Swipe left or right with three fingers.") }
        SRow { label: I18n.tr("Overview"); detail: I18n.tr("Swipe up with three fingers.") }
        SRow { label: I18n.tr("Secondary click"); detail: I18n.tr("Click or tap with two fingers.") }
    }
}
