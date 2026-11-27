import QtQuick
import QtQuick.Layouts

// Setup Assistant: window behaviour and the Command key.
ColumnLayout {
    readonly property string title: "Windows & Keyboard"
    readonly property string subtitle: "Pick how windows behave and which key works like ⌘ Command."
    readonly property bool ready: true

    spacing: 8

    Text { text: "Windows"; color: Style.text; font { family: Style.font; pixelSize: 13; weight: Font.DemiBold } }
    Choice {
        Layout.fillWidth: true
        icon: "preferences-system-windows"
        title: "Floating, like a Mac"
        detail: "Windows overlap and keep their size. Tile any desktop later with ⌃⌘T."
        selected: SetupState.windows === "floating"
        onClicked: SetupState.windows = "floating"
    }
    Choice {
        Layout.fillWidth: true
        icon: "view-grid"
        title: "Tiling"
        detail: "Windows arrange themselves side by side to fill the screen. Keyboard-friendly."
        selected: SetupState.windows === "tiling"
        onClicked: SetupState.windows = "tiling"
    }

    Text { Layout.topMargin: 10; text: "⌘ Command key"; color: Style.text; font { family: Style.font; pixelSize: 13; weight: Font.DemiBold } }
    Choice {
        Layout.fillWidth: true
        icon: "input-keyboard"
        title: "Windows key (⊞)"
        detail: "Ctrl, Alt and Windows stay where they are printed on your keyboard."
        selected: SetupState.cmdKey === "super"
        onClicked: SetupState.cmdKey = "super"
    }
    Choice {
        Layout.fillWidth: true
        icon: "input-keyboard"
        title: "Alt key — where ⌘ is on a Mac"
        detail: "Swaps Alt and Windows, so ⌘C, ⌘V are next to the space bar like on a Mac keyboard."
        selected: SetupState.cmdKey === "alt"
        onClicked: SetupState.cmdKey = "alt"
    }

    Choice {
        Layout.fillWidth: true
        Layout.topMargin: 10
        icon: "input-touchpad"
        title: "Natural scrolling"
        detail: "Content moves with your fingers, like on a phone or a Mac."
        selected: SetupState.naturalScroll
        onClicked: SetupState.naturalScroll = !SetupState.naturalScroll
    }
    Item { Layout.fillHeight: true }
}
