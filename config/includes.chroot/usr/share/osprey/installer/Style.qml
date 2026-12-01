pragma Singleton
import QtQuick
import Quickshell

// Installer look (matches the Osprey shell's Theme).
Singleton {
    readonly property color text: "#f5f5f7"
    readonly property color dim: Qt.rgba(0.96, 0.96, 0.97, 0.6)
    property color accent: "#0a84ff"   // the Setup Assistant binds this to the chosen accent
    readonly property color red: "#ff453a"
    readonly property color panel: Qt.rgba(0.13, 0.13, 0.15, 0.78)
    readonly property color row: Qt.rgba(1, 1, 1, 0.06)
    readonly property color rowHover: Qt.rgba(1, 1, 1, 0.10)
    readonly property color stroke: Qt.rgba(1, 1, 1, 0.12)
    readonly property string font: "Inter"
    readonly property string share: "file:///usr/share/osprey"

    function size(bytes) {
        const gb = bytes / 1e9
        return gb >= 1000 ? (gb / 1000).toFixed(1) + " TB" : gb >= 10 ? Math.round(gb) + " GB" : gb.toFixed(1) + " GB"
    }
}
