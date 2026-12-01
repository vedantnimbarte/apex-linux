import QtQuick
import QtQuick.Layouts

// Setup Assistant: pick a theme (colours, window style and wallpaper).
ColumnLayout {
    readonly property string title: I18n.tr("Choose Your Look")
    readonly property string subtitle: I18n.tr("Themes colour the desktop, windows, terminal and editors. You can change this later.")
    readonly property bool ready: true

    spacing: 14

    Item {
        Layout.fillWidth: true
        implicitHeight: grid.implicitHeight
        Grid {
            id: grid
            anchors.horizontalCenter: parent.horizontalCenter
            columns: 3
            columnSpacing: 16
            rowSpacing: 10
            Repeater {
                // Auto first, then every installed theme.
                model: [{ id: "auto", name: "Auto (light by day)" }].concat(SetupState.themes)
                delegate: ColumnLayout {
                    id: cell
                    required property var modelData
                    readonly property var t: modelData.id === "auto" ? SetupState.themes.find(x => x.id === "osprey-light") : modelData
                    readonly property bool on: SetupState.theme === modelData.id
                    spacing: 5
                    Rectangle {
                        implicitWidth: 168; implicitHeight: 94; radius: 10; clip: true
                        color: cell.t?.colors.background ?? "black"
                        border { width: cell.on ? 3 : 1; color: cell.on ? SetupState.accent : Style.stroke }
                        Image {
                            anchors { fill: parent; margins: parent.border.width }
                            source: cell.t?.wallpapers[0] ? "file://" + cell.t.wallpapers[0] : ""
                            sourceSize: Qt.size(336, 188)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                        Rectangle {      // mini window in the theme's colours
                            x: 20; y: 18; width: 84; height: 50; radius: 6
                            color: cell.t?.colors.surface ?? "#2c2c2e"
                            Rectangle { x: 8; y: 9; width: 36; height: 6; radius: 3; color: cell.t?.colors.accent ?? "#0a84ff" }
                            Rectangle { x: 8; y: 21; width: 60; height: 4; radius: 2; opacity: 0.6; color: cell.t?.colors.foreground ?? "white" }
                        }
                        MouseArea { anchors.fill: parent; onClicked: SetupState.theme = cell.modelData.id }
                    }
                    Text { Layout.alignment: Qt.AlignHCenter; text: cell.modelData.name; color: Style.text; font { family: Style.font; pixelSize: 12 } }
                }
            }
        }
    }
    Item { Layout.fillHeight: true }
}
