import QtQuick
import QtQuick.Layouts

// Setup Assistant: light/dark, accent colour, wallpaper.
ColumnLayout {
    readonly property string title: "Choose Your Look"
    readonly property string subtitle: "You can change these later."
    readonly property bool ready: true

    spacing: 14

    // Appearance: three preview tiles.
    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: 18
        Repeater {
            model: [["light", "Light"], ["dark", "Dark"], ["auto", "Auto"]]
            delegate: ColumnLayout {
                required property var modelData
                spacing: 6
                Rectangle {
                    implicitWidth: 150; implicitHeight: 96; radius: 12
                    border { width: SetupState.appearance === modelData[0] ? 3 : 1; color: SetupState.appearance === modelData[0] ? SetupState.accent : Style.stroke }
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: modelData[0] === "dark" ? "#1c1c1e" : "#f2f2f7" }
                        GradientStop { position: modelData[0] === "auto" ? 0.5 : 1.0; color: modelData[0] === "dark" ? "#1c1c1e" : "#f2f2f7" }
                        GradientStop { position: modelData[0] === "auto" ? 0.501 : 1.0; color: modelData[0] === "light" ? "#f2f2f7" : "#1c1c1e" }
                    }
                    // Mini window + dock.
                    Rectangle { x: 18; y: 18; width: 70; height: 44; radius: 6; color: modelData[0] === "dark" ? "#2c2c2e" : "#ffffff"; border.color: Qt.rgba(0, 0, 0, 0.15) }
                    Rectangle { x: 26; y: 26; width: 30; height: 6; radius: 3; color: SetupState.accent }
                    Rectangle { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 8 } width: 64; height: 10; radius: 5; color: Qt.rgba(0.5, 0.5, 0.5, 0.4) }
                    MouseArea { anchors.fill: parent; onClicked: SetupState.appearance = modelData[0] }
                }
                Text { Layout.alignment: Qt.AlignHCenter; text: modelData[1]; color: Style.text; font { family: Style.font; pixelSize: 13 } }
            }
        }
    }

    Text { Layout.topMargin: 6; text: "Accent colour"; color: Style.text; font { family: Style.font; pixelSize: 13; weight: Font.DemiBold } }
    Row {
        spacing: 12
        Repeater {
            model: ["#0a84ff", "#bf5af2", "#ff375f", "#ff453a", "#ff9f0a", "#ffd60a", "#32d74b", "#8e8e93"]
            delegate: Rectangle {
                required property string modelData
                width: 28; height: 28; radius: 14
                color: modelData
                border { width: SetupState.accent === modelData ? 3 : 0; color: Style.text }
                MouseArea { anchors.fill: parent; onClicked: SetupState.accent = parent.modelData }
            }
        }
    }

    Text { Layout.topMargin: 6; text: "Wallpaper"; color: Style.text; font { family: Style.font; pixelSize: 13; weight: Font.DemiBold } }
    Row {
        spacing: 14
        Repeater {
            model: [["default", "Apex"], ["dawn", "Dawn"], ["graphite", "Graphite"]]
            delegate: Column {
                required property var modelData
                spacing: 4
                Rectangle {
                    width: 160; height: 90; radius: 10; clip: true
                    color: "black"
                    border { width: SetupState.wallpaper === modelData[0] ? 3 : 0; color: SetupState.accent }
                    Image {
                        anchors { fill: parent; margins: parent.border.width }
                        source: Style.share + "/wallpapers/" + modelData[0] + ".jpg"
                        sourceSize: Qt.size(320, 180)
                        fillMode: Image.PreserveAspectCrop
                    }
                    MouseArea { anchors.fill: parent; onClicked: SetupState.wallpaper = modelData[0] }
                }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[1]; color: Style.dim; font { family: Style.font; pixelSize: 12 } }
            }
        }
    }
    Item { Layout.fillHeight: true }
}
